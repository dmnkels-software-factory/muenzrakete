import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/symbol_finder.dart' show symbol;
import '../ui/helpers/spiel_oeffnen.dart'
    show
        appStarten,
        levelFeierOeffnen,
        sparzielFeierOeffnen,
        ziehe;
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart' show InteraktivElement, alsAufloesung, sammleInteraktive;

/// Abnahme „Eigene Symbole statt Material-Icons und keine Zeichnungen im
/// Code“ (Issue 46), Akzeptanzkriterium 3:
///
/// „Die Semantik bleibt erhalten (Labels der Knöpfe unverändert)“ [test]
///
/// Die Material-Icons sind durch eigene Symbole (`SymbolBild`) ersetzt worden –
/// für den Vorleser (TalkBack) darf sich dadurch nichts ändern: Jeder Knopf
/// trägt weiter genau sein Label, ist ein Knopf mit Tipp-Aktion, und kein Knopf
/// wird zusätzlich als „Bild“ angesagt (ein `Image` ohne Ausschluss setzt das
/// Bild-Flag auf den Knopf-Knoten; das Material-Icon tat das nicht).
///
/// Gespielt wird wie ein Kind, das die App mit eingeschaltetem Vorleser
/// durchwandert – ein Weg über die echte Oberfläche (tippen, ziehen):
///
/// Erster Start (Charakter gestalten) → Spielwelt → Garderobe → Spielwelt →
/// Einkaufsladen (Ort) → Minispiel → Einkauf bezahlen → Belohnung → „Weiter!“
/// → zurück zum Ort → Spielwelt → Start-Begrüßung; dazu die Level-Feier und
/// die Sparziel-Feier der Bank als eigene Spiele.
///
/// An jeder Station werden zwei Dinge geprüft:
///
/// 1. **Die benannten Knöpfe** tragen ihr unverändertes Label (die Namen der
///    früheren Pakete: „Zurück zum Start“, „Zurück zur Spielwelt“, „Zurück zum
///    Ort“, „Charakter ankleiden“, „Fertig! Los geht's“ / „Los geht's“,
///    „Nochmal“, „Weiter!“, „Juhu!“ und „Kosmo sagt: …“), sind Knöpfe mit
///    Tipp-Aktion und tragen das Bild-Flag nicht.
/// 2. **Jedes Bedienelement mit einem Symbol** auf dem Screen (generisch im
///    Baum gefunden, nicht über eine feste Liste): kein Bild-Flag – es sei
///    denn, eine andere Grafik unter demselben Knoten bringt es mit (etwa
///    Kosmos Figur, die wie bisher ein `Image` ist) –, eine Tipp-Aktion und
///    ein nicht-leeres Label; und der Knopf tut nach wie vor, wofür er da ist
///    (die Navigation kommt an).
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  Finder key(String schluessel) => find.byKey(Key(schluessel));

  /// Der Knoten und alle seine Nachfahr-Knoten.
  List<SemanticsNode> teilbaum(SemanticsNode knoten) {
    final liste = <SemanticsNode>[knoten];
    knoten.visitChildren((kind) {
      liste.addAll(teilbaum(kind));
      return true;
    });
    return liste;
  }

  /// Liegt unter dem Element, dem der Semantik-Knoten gehört, eine Grafik,
  /// die kein eigenes Symbol ist (z. B. Kosmos Figur, Charakter-Ebenen)? Solche
  /// Bilder setzen das Bild-Flag wie bisher – es kommt nicht vom Symbol.
  bool andereGrafikQuelle(WidgetTester tester, Element element, SemanticsNode knoten) {
    Element? besitzer;
    bool istBesitzer(Element e) =>
        e.renderObject != null &&
        identical(e.renderObject!.debugSemantics, knoten);
    if (istBesitzer(element)) {
      besitzer = element;
    } else {
      element.visitAncestorElements((a) {
        if (istBesitzer(a)) {
          besitzer = a;
          return false;
        }
        return true;
      });
    }
    if (besitzer == null) return false;
    final bilder = find.descendant(
      of: find.byElementPredicate((e) => identical(e, besitzer)),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Image &&
            !w.excludeFromSemantics &&
            !(w.image is AssetImage &&
                (w.image as AssetImage).assetName.contains('/symbole/')),
      ),
    );
    return bilder.evaluate().isNotEmpty;
  }

  /// Die Befunde eines Knopf-Knotens (mit Nachfahren) in Bezug auf die
  /// Symbole: Bild-Flag ohne andere Quelle, kein Label, keine Tipp-Aktion.
  List<String> befundeEinesKnotens(
    WidgetTester tester,
    Element element,
    SemanticsNode knoten,
    String name,
  ) {
    final befunde = <String>[];
    final knotenListe = teilbaum(knoten);
    final hatBildFlag = knotenListe.any(
      (k) => k.getSemanticsData().flagsCollection.isImage,
    );
    if (hatBildFlag && !andereGrafikQuelle(tester, element, knoten)) {
      befunde.add('$name trägt das Bild-Flag (keine andere Grafik darunter)');
    }
    if (!knotenListe.any(
      (k) => k.getSemanticsData().hasAction(SemanticsAction.tap),
    )) {
      befunde.add('$name hat keine Tipp-Aktion');
    }
    // Der Name: auf dem Knoten oder seinem Teilbaum – oder auf dem
    // Rahmen-Knoten, mit dem die App den Knopf unmittelbar umschließt (so
    // tragen die runden Zurück-Knöpfe ihr Label: `Semantics(label)` um das
    // `IconButton`, das seinen eigenen Knoten für die Tipp-Aktion bildet).
    final rahmenLabel = knoten.parent?.label.trim() ?? '';
    if (!knotenListe.any((k) => k.label.trim().isNotEmpty) &&
        rahmenLabel.isEmpty) {
      befunde.add('$name hat kein Label');
    }
    return befunde;
  }

  /// Prüft einen Knopf mit Symbol: unverändertes Label, Knopf, tippbar, kein
  /// „Bild“ – und [erwarteteSymbole] liegen in ihm. [istKnopf] `false` für
  /// Knöpfe, die auch vor den eigenen Symbolen kein Knopf-Flag trugen (der
  /// weiße `PrimaryCtaButton` hat kein `Semantics(button: true)` – unverändert,
  /// nicht Thema dieses Pakets).
  void pruefeKnopf(
    WidgetTester tester,
    Finder knopf,
    String label, {
    List<Symbol> expectedSymbole = const [],
    bool istKnopf = true,
    required String wo,
  }) {
    expect(knopf, findsOneWidget, reason: '$wo: Der Knopf steht auf dem Screen.');
    final element = knopf.evaluate().single;
    final knoten = tester.getSemantics(knopf);
    final befunde = befundeEinesKnotens(tester, element, knoten, '„$label“');
    if (istKnopf &&
        !teilbaum(knoten).any(
          (k) => k.getSemanticsData().flagsCollection.isButton,
        )) {
      befunde.add('„$label“ ist kein Knopf');
    }
    expect(
      befunde,
      isEmpty,
      reason: '$wo – AK3: ${befunde.join(' | ')}.',
    );
    final rahmenLabel = knoten.parent?.label ?? '';
    expect(
      teilbaum(knoten).any((k) => k.label.contains(label)) ||
          rahmenLabel.contains(label),
      isTrue,
      reason: '$wo: Der Knopf trägt sein unverändertes Label „$label“ '
          '(AK3). Knoten: ${teilbaum(knoten).map((k) => k.label).toList()} '
          'Rahmen: „$rahmenLabel“',
    );
    for (final s in expectedSymbole) {
      expect(
        find.descendant(of: knopf, matching: symbol(s)),
        findsOneWidget,
        reason: '$wo: Im Knopf „$label“ liegt das Symbol ${s.name}.',
      );
    }
  }

  /// Prüft eine reine Anzeige (Issue „Garderobe oben rechts“, Variante A: die
  /// eigene Figur neben dem Garderoben-Knopf): Sie steht auf dem Screen, trägt
  /// ihr Label, ist aber kein Knopf und hat keine Tipp-Aktion – weder auf
  /// ihrem eigenen Knoten noch irgendwo darunter.
  void pruefeAnzeige(
    WidgetTester tester,
    Finder anzeige,
    String label, {
    required String wo,
  }) {
    expect(anzeige, findsOneWidget,
        reason: '$wo: Die Anzeige steht auf dem Screen.');
    final knoten = tester.getSemantics(anzeige);
    final knotenListe = teilbaum(knoten);
    final befunde = <String>[];
    if (!knotenListe.any((k) => k.label.contains(label))) {
      befunde.add('„$label“ trägt sein Label nicht (Knoten: '
          '${knotenListe.map((k) => k.label).toList()})');
    }
    if (knotenListe.any(
      (k) => k.getSemanticsData().hasAction(SemanticsAction.tap),
    )) {
      befunde.add('„$label“ hat eine Tipp-Aktion');
    }
    if (knotenListe.any(
      (k) => k.getSemanticsData().flagsCollection.isButton,
    )) {
      befunde.add('„$label“ ist ein Knopf');
    }
    expect(
      befunde,
      isEmpty,
      reason: '$wo – Anzeige „$label“ passiv (Issue „Garderobe oben rechts“, '
          'Anforderung 2): ${befunde.join(' | ')}.',
    );
  }

  /// Jedes Bedienelement des Screens (oder des modalen [bereich]), in dem ein
  /// Symbol liegt: kein Bild-Flag (ohne andere Quelle), Knopf, Tipp-Aktion,
  /// nicht-leeres Label. Liefert die Zahl der geprüften Knöpfe.
  int pruefeSymbolKnoepfe(WidgetTester tester, String wo, {Finder? bereich}) {
    var gezaehlt = 0;
    final befunde = <String>[];
    for (final InteraktivElement element
        in sammleInteraktive(tester, bereich: bereich)) {
      final symbole =
          find.descendant(of: element.finder, matching: find.byType(SymbolBild));
      if (symbole.evaluate().isEmpty) continue;
      gezaehlt++;
      final namen = symbole
          .evaluate()
          .map((e) => (e.widget as SymbolBild).symbol.name)
          .toSet();
      befunde.addAll(
        befundeEinesKnotens(
          tester,
          element.element,
          tester.getSemantics(element.finder),
          '${element.name} (Symbol $namen)',
        ),
      );
    }
    expect(
      befunde,
      isEmpty,
      reason: '$wo – Knöpfe mit Symbol bleiben Knöpfe mit Label (AK3): '
          '${befunde.join(' | ')}',
    );
    return gezaehlt;
  }

  /// Prüft die Station: Symbole vorhanden (nicht ins Leere geprüft) und alle
  /// Knöpfe mit Symbol in Ordnung.
  void pruefeStation(
    WidgetTester tester,
    String wo, {
    required Map<Symbol, int> erwartet,
    Finder? bereich,
  }) {
    for (final eintrag in erwartet.entries) {
      final finder = bereich == null
          ? symbol(eintrag.key)
          : find.descendant(of: bereich, matching: symbol(eintrag.key));
      expect(
        finder,
        findsNWidgets(eintrag.value),
        reason: '$wo: Das Symbol ${eintrag.key.name} liegt '
            '${eintrag.value}-mal auf dem Screen (Symbol-Tabelle des Issues).',
      );
    }
    final anzahl = pruefeSymbolKnoepfe(tester, wo, bereich: bereich);
    expect(
      anzahl,
      greaterThan(0),
      reason: '$wo: Auf dem Screen gibt es Knöpfe mit Symbol, sonst prüft '
          'AK3 hier nichts.',
    );
  }

  testWidgets(
    'AK3 App mit Vorleser durchspielen: Start → Spielwelt → Garderobe → Einkaufsladen → Belohnung → zurück zum Start – jedes Symbol-Knopf-Label ist unverändert, kein Knopf ist ein „Bild“',
    (tester) async {
      alsAufloesung(tester, const Size(800, 1280));

      // --- Erster Start: Charakter gestalten. „Los geht's“-Knopf mit Rakete.
      await appStarten(tester);
      pruefeStation(
        tester,
        'Start (Charakter gestalten)',
        erwartet: {Symbol.rakete: 1},
      );
      pruefeKnopf(
        tester,
        key('start_button'),
        "Fertig – los geht's!",
        expectedSymbole: [Symbol.rakete],
        wo: 'Start (Charakter gestalten)',
      );
      // Der Rahmen-Knoten des Knopfs: das Label der App dazu.
      expect(
        tester.getSemantics(key('start_button')).parent?.label,
        "Fertig! Los geht's",
        reason: 'Start: Der Knopf heißt „Fertig! Los geht’s“ (unverändert).',
      );
      await fotografieren(tester, 'ap46-start-erstellung');

      // „Los geht's“ → Altersabfrage (AP2) → Spielwelt.
      await tester.tap(key('start_button'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await alterBeantworten(tester, 8);
      expect(
        key('welt_zurueck_button'),
        findsOneWidget,
        reason: '„Fertig! Los geht’s“ startet in die Spielwelt.',
      );

      // --- Spielwelt: Haus („Zurück zum Start“), Kleidung (Garderobe), Kosmo.
      pruefeStation(
        tester,
        'Spielwelt',
        erwartet: {Symbol.haus: 1, Symbol.kleidung: 1, Symbol.stern: 1},
      );
      pruefeKnopf(
        tester,
        key('welt_zurueck_button'),
        'Zurück zum Start',
        expectedSymbole: [Symbol.haus],
        wo: 'Spielwelt',
      );
      pruefeKnopf(
        tester,
        key('charakter_ankleiden_button'),
        'Charakter ankleiden',
        expectedSymbole: [Symbol.kleidung],
        wo: 'Spielwelt',
      );
      // Die eigene Figur daneben ist seit Issue „Garderobe oben rechts“
      // (Variante A) eine reine Anzeige: Label „Deine Figur“, kein Knopf,
      // keine Tipp-Aktion – nur der Kleidungs-Knopf öffnet die Garderobe.
      pruefeAnzeige(
        tester,
        key('charakter_anzeige'),
        'Deine Figur',
        wo: 'Spielwelt (Charakter-Mini)',
      );
      // Kosmos Sprechblase ist der Vorlesen-Knopf – mit Lautsprecher-Symbol.
      final blase = tester.getSemantics(symbol(Symbol.lautsprecher));
      expect(
        blase.label,
        startsWith('Kosmo sagt: '),
        reason: 'Spielwelt: Die Sprechblase mit dem Lautsprecher bleibt der '
            'Vorlesen-Knopf „Kosmo sagt: …“.',
      );
      expect(
        blase.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
        reason: 'Spielwelt: Der Vorlesen-Knopf ist tippbar.',
      );
      await fotografieren(tester, 'ap46-spielwelt');

      // Garderobe-Knopf → Garderobe: „Zurück zur Spielwelt“, Schloss/Rakete
      // an gesperrten Teilen.
      await tester.tap(key('charakter_ankleiden_button'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(key('ankleide_screen'), findsOneWidget);
      pruefeStation(
        tester,
        'Garderobe',
        erwartet: {Symbol.haus: 1, Symbol.schloss: 3},
      );
      pruefeKnopf(
        tester,
        key('ankleide_zurueck_button'),
        'Zurück zur Spielwelt',
        expectedSymbole: [Symbol.haus],
        wo: 'Garderobe',
      );
      // Gesperrte Kachel: Knopf mit Label „… – noch gesperrt“, kein „Bild“
      // vom Symbol (die Vorschau-Figur bringt ihr eigenes Bild-Flag mit).
      pruefeKnopf(
        tester,
        key('outfit_karte_hut'),
        'Zauberhut – noch gesperrt',
        expectedSymbole: [Symbol.rakete, Symbol.schloss],
        wo: 'Garderobe (gesperrter Zauberhut)',
      );
      await fotografieren(tester, 'ap46-garderobe-gesperrt');

      // Zurück → Spielwelt → Einkaufsladen-Kachel → Ort.
      await tester.tap(key('ankleide_zurueck_button'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(key('welt_zurueck_button'), findsOneWidget);
      await tester.tap(key('ort_karte_einkaufsladen'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(key('ort_screen_einkaufsladen'), findsOneWidget);

      // --- Ort: Haus („Zurück zur Spielwelt“), Minispiel-Karte mit Play –
      // seit dem Issue „Minispiel-Karten: Schwierigkeits-Sterne sehen wie
      // verdiente Sterne aus“ ohne Sterne (die Schwierigkeit zeigt die Karte
      // nicht mehr; Sterne am Ort stehen nur für erreichte Sterne).
      pruefeStation(
        tester,
        'Ort Einkaufsladen',
        erwartet: {Symbol.haus: 1, Symbol.play: 1},
      );
      pruefeKnopf(
        tester,
        key('ort_zurueck_button'),
        'Zurück zur Spielwelt',
        expectedSymbole: [Symbol.haus],
        wo: 'Ort Einkaufsladen',
      );
      final karte = key('spiel_karte_einkaufsladen_bezahlen');
      expect(karte, findsOneWidget);
      final kartenKnoten = tester.getSemantics(karte);
      expect(
        kartenKnoten.label,
        startsWith('Minispiel Einkaufen starten'),
        reason: 'Ort: Die Minispiel-Karte bleibt mit ihrem Namen angesagt.',
      );
      expect(
        kartenKnoten.label,
        isNot(contains('Schwierigkeit')),
        reason: 'Ort: Der Vorleser-Text der Karte nennt keine Schwierigkeit '
            'mehr (Issue „Minispiel-Karten: Schwierigkeits-Sterne …“).',
      );
      final kartenBefunde = befundeEinesKnotens(
        tester,
        karte.evaluate().single,
        kartenKnoten,
        'Minispiel-Karte',
      );
      expect(
        kartenBefunde,
        isEmpty,
        reason: 'Ort – AK3: ${kartenBefunde.join(' | ')}',
      );
      expect(
        find.descendant(of: karte, matching: symbol(Symbol.play)),
        findsOneWidget,
        reason: 'Ort: Play-Symbol auf der Karte.',
      );
      // Kein Stern (voll oder leer) auf der Karte: Die Schwierigkeit wird
      // nicht mehr mit den Sternen der Belohnung dargestellt.
      expect(
        find.descendant(
          of: karte,
          matching: find.byWidgetPredicate(
            (w) => w is SymbolBild && (w.symbol == Symbol.stern || w.symbol == Symbol.sternLeer),
          ),
        ),
        findsNothing,
        reason: 'Ort: Die Minispiel-Karte zeigt keinen Stern.',
      );
      await fotografieren(tester, 'ap46-ort-einkaufsladen');

      // Karte → Minispiel: „Zurück zum Ort“. Der Knopf führt nur einen
      // Schritt zurück (zum Ort) und zeigt deshalb den linken Pfeil, nicht
      // das Haus – das Haus bedeutet nur noch Spielwelt bzw. Start (Issue
      // „Haus-Symbol bedeutet mal Start, mal einen Schritt zurück“).
      await tester.tap(karte);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(key('spiel_screen_einkaufsladen_bezahlen'), findsOneWidget);
      pruefeStation(
        tester,
        'Minispiel Einkaufsladen',
        erwartet: {Symbol.pfeilLinks: 1, Symbol.laden: 1},
      );
      pruefeKnopf(
        tester,
        key('spiel_zurueck_button'),
        'Zurück zum Ort',
        expectedSymbole: [Symbol.pfeilLinks],
        wo: 'Minispiel Einkaufsladen',
      );

      // --- Einkauf spielen: Ball (5,50 €, Stufe 8–9) mit 5 € und 2 € bezahlen,
      // Wechselgeld herausgeben → Belohnung mit „Nochmal“ und „Weiter!“.
      await tester.tap(key('ware_ball'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, key('geldstueck_500'), key('kasse'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, key('geldstueck_200'), key('kasse'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, key('schublade_100'), key('wechselgeld_fach'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, key('schublade_50'), key('wechselgeld_fach'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(key('belohnung'), findsOneWidget);
      // Seit dem Issue „Belohnungsgeld zeigt ein Sparschwein, landet aber im
      // Geldbeutel“ zeigt der Geld-Chip (belohnung_geld) die Münze der
      // Geld-Anzeige des HUD statt des Sparschweins – das Sparschwein liegt
      // auf dem Belohnungsscreen nicht mehr.
      pruefeStation(
        tester,
        'Belohnung',
        erwartet: {
          Symbol.stern: 3,
          Symbol.rakete: 1,
          Symbol.nochmal: 1,
          Symbol.pfeilRechts: 1,
        },
        bereich: key('belohnung'),
      );
      expect(
        find.descendant(
          of: key('belohnung'),
          matching: symbol(Symbol.sparschwein),
        ),
        findsNothing,
        reason: 'Belohnung: Kein Sparschwein mehr im Belohnungsfenster '
            '(der Geldgewinn landet im Geldbeutel).',
      );
      pruefeKnopf(
        tester,
        key('belohnung_nochmal_button'),
        'Nochmal',
        expectedSymbole: [Symbol.nochmal],
        wo: 'Belohnung',
      );
      pruefeKnopf(
        tester,
        key('belohnung_weiter_button'),
        'Weiter!',
        expectedSymbole: [Symbol.pfeilRechts],
        wo: 'Belohnung',
      );
      await fotografieren(tester, 'ap46-belohnung');

      // „Weiter!“ → zurück im Ort; Haus → Spielwelt; Haus → Start
      // (Begrüßung: „Los geht's“).
      await tester.tap(key('belohnung_weiter_button'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        key('belohnung'),
        findsNothing,
        reason: '„Weiter!“ schließt die Belohnung.',
      );
      expect(
        key('ort_zurueck_button'),
        findsOneWidget,
        reason: '„Weiter!“ führt zurück in den Einkaufsladen.',
      );
      await tester.tap(key('ort_zurueck_button'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        key('welt_zurueck_button'),
        findsOneWidget,
        reason: '„Zurück zur Spielwelt“ führt in die Spielwelt.',
      );
      pruefeStation(
        tester,
        'Spielwelt (nach dem Einkauf)',
        erwartet: {Symbol.haus: 1, Symbol.kleidung: 1},
      );
      await tester.tap(key('welt_zurueck_button'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      pruefeStation(
        tester,
        'Start-Begrüßung',
        erwartet: {Symbol.rakete: 1},
      );
      pruefeKnopf(
        tester,
        key('start_button'),
        "Los geht's!",
        expectedSymbole: [Symbol.rakete],
        wo: 'Start-Begrüßung',
      );
      expect(
        tester.getSemantics(key('start_button')).parent?.label,
        "Los geht's",
        reason: 'Start-Begrüßung: Der Knopf heißt „Los geht’s“ (unverändert).',
      );
    },
    semanticsEnabled: true,
  );

  testWidgets(
    'AK3 Level-Feier: „Weiter!“ mit Rakete und Sternen ist ein Knopf mit unverändertem Label und kein „Bild“ – „Weiter!“ beendet die Feier',
    (tester) async {
      alsAufloesung(tester, const Size(800, 1280));

      await levelFeierOeffnen(tester);
      pruefeStation(
        tester,
        'Level-Feier',
        erwartet: {Symbol.stern: 3, Symbol.rakete: 1},
        bereich: key('levelup_feier'),
      );
      pruefeKnopf(
        tester,
        key('levelup_weiter'),
        'Weiter!',
        expectedSymbole: [Symbol.rakete],
        wo: 'Level-Feier',
      );
      await fotografieren(tester, 'ap46-level-feier');

      await tester.tap(key('levelup_weiter'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        key('levelup_feier'),
        findsNothing,
        reason: '„Weiter!“ beendet die Level-Feier.',
      );
      expect(
        key('welt_zurueck_button'),
        findsOneWidget,
        reason: 'Nach der Feier steht die Spielwelt.',
      );
    },
    semanticsEnabled: true,
  );

  testWidgets(
    'AK3 Bank → Sparziel erreicht → Feier: „Juhu!“ mit Pfeil ist ein Knopf mit unverändertem Label und kein „Bild“ – „Juhu!“ schließt die Feier',
    (tester) async {
      alsAufloesung(tester, const Size(800, 1280));

      await sparzielFeierOeffnen(tester);
      pruefeStation(
        tester,
        'Sparziel-Feier',
        erwartet: {
          Symbol.geschenk: 1,
          Symbol.stern: 3,
          Symbol.pfeilRechtsAktion: 1,
        },
        bereich: key('sparziel_feier'),
      );
      pruefeKnopf(
        tester,
        key('sparziel_feier_weiter'),
        'Juhu!',
        expectedSymbole: [Symbol.pfeilRechtsAktion],
        // Der weiße CTA-Knopf (PrimaryCtaButton) trägt auch vor den eigenen
        // Symbolen kein Knopf-Flag – für den Vorleser unverändert.
        istKnopf: false,
        wo: 'Sparziel-Feier',
      );
      await fotografieren(tester, 'ap46-sparziel-feier');

      await tester.tap(key('sparziel_feier_weiter'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        key('sparziel_feier'),
        findsNothing,
        reason: '„Juhu!“ schließt die Sparziel-Feier.',
      );
      expect(
        key('ort_zurueck_button'),
        findsOneWidget,
        reason: 'Nach der Feier steht die Bank.',
      );
    },
    semanticsEnabled: true,
  );
}
