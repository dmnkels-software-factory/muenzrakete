import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/widgets.dart' show Element, Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart' show alterBeantworten;
import '../helfer/layout_check.dart' show setzePruefViewport;
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import '../ui/helpers/spiel_oeffnen.dart'
    show appStarten, weltMitFortschrittOeffnen;
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart'
    show InteraktivElement, LayoutWaechter, alsAufloesung, sammleInteraktive;

/// Abnahme AP2 des Issues „Haus-Symbol bedeutet mal Start, mal einen Schritt
/// zurück“ – Akzeptanzkriterium 4:
///
/// „Auf den geprüften Bildschirmen (Ort-Rahmen, Bank, Ankleide, Spielwelt)
/// gilt: Jeder Knopf mit Haus-Symbol führt zur Spielwelt bzw. zum Start; jeder
/// Knopf für einen Schritt zurück zeigt den linken Pfeil (Symbol.pfeilLinks).“
///
/// Gespielt wird wie ein Kind in einer Tour durch die App: App öffnen →
/// Charakter → Alter → Spielwelt → Haus → Start → „Los geht’s“ → Spielwelt →
/// Garderobe → Haus → Spielwelt → Bank → Haus → Spielwelt → Geldstadt → Haus →
/// Spielwelt. An jeder Station wird geprüft, was das Kind sieht: Jedes Haus auf
/// dem Bildschirm sitzt in einem treffbaren Knopf, der dem Vorleser das Ziel
/// nennt („Zurück zur Spielwelt“ bzw. „Zurück zum Start“); ein Tipp führt
/// dorthin und verlässt den Screen. Kein Knopf mit linkem Pfeil führt zur
/// Spielwelt oder zum Start – der Pfeil bleibt dem einen Schritt zurück
/// vorbehalten (seit AP1 der Zurück-Knopf der Minispiele).
///
/// Die Tour läuft in der Auflösung der Zielgeräte (1920×1200) und im kompakten
/// Phone-Querformat (844×390), weil der Ort-Rahmen dort einen anderen Knopf
/// baut (56-dp-Kreis statt 96-dp-Knopf). Ein dritter Test startet die App wie
/// am zweiten Tag (mit Spielstand direkt in der Spielwelt, ohne Start
/// darunter): Das Haus führt auch ohne Stapel zum Start.

/// Der Haus-Knopf der Spielwelt – zugleich das Zeichen dafür, dass die
/// Spielwelt auf dem Bildschirm steht.
const Key welt = Key('welt_zurueck_button');

/// Der Start-Knopf – das Zeichen dafür, dass der Start auf dem Bildschirm
/// steht.
const Key start = Key('start_button');

/// Eine Station der Tour: ihr Name, das Zeichen dafür, dass der Screen steht,
/// ihr bekannter Zurück-Knopf, das Ziel des Hauses (Zeichen und Name) und der
/// Weg dorthin – von der Spielwelt aus, bzw. für die Spielwelt vom Start aus.
typedef Station = ({
  String name,
  Key screen,
  Key knopf,
  Key ziel,
  String zielName,
  Future<void> Function(WidgetTester) oeffnen,
});

Future<void> spielweltOeffnen(WidgetTester tester) async {
  await tester.tap(find.byKey(start));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

Future<void> ankleideOeffnen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

Future<void> bankOeffnen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('ort_karte_bank')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

Future<void> ortGeldstadtOeffnen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

const List<Station> stationen = [
  (
    name: 'Spielwelt',
    screen: welt,
    knopf: welt,
    ziel: start,
    zielName: 'Start',
    oeffnen: spielweltOeffnen,
  ),
  (
    name: 'Ankleide',
    screen: Key('ankleide_screen'),
    knopf: Key('ankleide_zurueck_button'),
    ziel: welt,
    zielName: 'Spielwelt',
    oeffnen: ankleideOeffnen,
  ),
  (
    name: 'Bank',
    screen: Key('ort_screen_bank'),
    knopf: Key('ort_zurueck_button'),
    ziel: welt,
    zielName: 'Spielwelt',
    oeffnen: bankOeffnen,
  ),
  (
    name: 'Ort-Rahmen (Geldstadt)',
    screen: Key('ort_screen_geldstadt'),
    knopf: Key('ort_zurueck_button'),
    ziel: welt,
    zielName: 'Spielwelt',
    oeffnen: ortGeldstadtOeffnen,
  ),
];

/// Alle Label des Knotens, seines Rahmen-Knotens (mit dem die App den
/// runden Knopf unmittelbar umschließt) und seiner Nachfahren.
String labels(SemanticsNode knoten) {
  final liste = <String>[knoten.label, ?knoten.parent?.label];
  knoten.visitChildren((kind) {
    liste.add(labels(kind));
    return true;
  });
  return liste.join(' | ');
}

/// Der Knopf (Trefferfläche), in dem das Symbol-Element [element] liegt –
/// `null`, wenn das Symbol in keinem interaktiven Element steckt (Dekor).
InteraktivElement? knopfVon(
  Element element,
  List<InteraktivElement> interaktive,
) {
  InteraktivElement? treffer;
  element.visitAncestorElements((vorfahre) {
    for (final kandidat in interaktive) {
      if (identical(kandidat.element, vorfahre)) {
        treffer = kandidat;
        return false;
      }
    }
    return true;
  });
  return treffer;
}

/// Liegt [knoten] in [vorfahre] – oder ist er selbst das Element?
bool liegtIn(Element knoten, Element vorfahre) {
  var gefunden = identical(knoten, vorfahre);
  if (gefunden) return true;
  knoten.visitAncestorElements((element) {
    if (identical(element, vorfahre)) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

/// Die Symbole, die in [knopf] liegen.
Set<Symbol> symboleIn(WidgetTester tester, InteraktivElement knopf) => find
    .descendant(of: knopf.finder, matching: find.byType(SymbolBild))
    .evaluate()
    .map((e) => (e.widget as SymbolBild).symbol)
    .toSet();

/// Erster Start ohne Spielstand: „Fertig – los geht’s!“ → Alter → Spielwelt.
Future<void> erstenCharakterErstellen(WidgetTester tester) async {
  await tester.tap(find.byKey(start));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await alterBeantworten(tester, 7);
  expect(
    find.byKey(welt),
    findsOneWidget,
    reason: 'Nach dem Start steht das Kind in der Spielwelt.',
  );
}

void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  /// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
  /// misslungenes Foto lässt den Test nicht scheitern.
  Future<void> foto(WidgetTester tester, String name) async {
    try {
      await fotografieren(tester, name);
    } on TestFailure catch (fehler) {
      printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
    }
  }

  /// AK4 an einer Station: Der Screen steht; jedes Haus sitzt in einem
  /// treffbaren Knopf, dessen Label das Ziel nennt; kein Knopf trägt Haus
  /// und Pfeil zugleich; der bekannte Zurück-Knopf trägt das Haus (nicht den
  /// Pfeil) und ist einer der geprüften Haus-Knöpfe. Liefert die Haus-Knöpfe.
  List<InteraktivElement> pruefeHausKnoepfe(
    WidgetTester tester,
    Station station,
  ) {
    final wo = station.name;
    expect(
      find.byKey(station.screen),
      findsOneWidget,
      reason: '$wo (AK4): Der Screen steht.',
    );
    expect(
      find.byKey(station.ziel),
      findsNothing,
      reason:
          '$wo (AK4): Das Ziel „${station.zielName}“ steht noch nicht – '
          'erst der Tipp auf das Haus führt dorthin.',
    );

    final interaktive = sammleInteraktive(tester);
    final haeuser = symbol(Symbol.haus).evaluate().toList();
    expect(
      haeuser,
      isNotEmpty,
      reason:
          '$wo (AK4): Auf dem Screen steht ein Knopf mit Haus-Symbol – '
          'er führt zur ${station.zielName}.',
    );

    final knoepfe = <InteraktivElement>[];
    for (final haus in haeuser) {
      final knopf = knopfVon(haus, interaktive);
      expect(
        knopf,
        isNotNull,
        reason:
            '$wo (AK4): Jedes Haus sitzt in einem Knopf – das Haus ist '
            'kein Dekor und bedeutet nur noch „zur Spielwelt bzw. zum Start“.',
      );
      knoepfe.add(knopf!);
      expect(
        knopf.finder.hitTestable(),
        findsOneWidget,
        reason:
            '$wo (AK4): Der Haus-Knopf ist treffbar – ein Tipp träfe '
            'ihn.',
      );
      final knopfRect = knopf.rect;
      final hausRect = tester.getRect(
        find.byWidgetPredicate((w) => identical(w, haus.widget)),
      );
      expect(
        hausRect.width > 0 &&
            hausRect.height > 0 &&
            knopfRect.contains(hausRect.topLeft) &&
            knopfRect.contains(hausRect.bottomRight),
        isTrue,
        reason:
            '$wo (AK4): Das Haus ist sichtbar gezeichnet und liegt '
            'vollständig im Knopf: Haus $hausRect, Knopf $knopfRect.',
      );
      final label = labels(tester.getSemantics(knopf.finder));
      expect(
        label,
        contains(station.zielName),
        reason:
            '$wo (AK4): Der Vorleser nennt das Ziel des Hauses (Labels: '
            '$label).',
      );
      expect(
        symboleIn(tester, knopf),
        isNot(contains(Symbol.pfeilLinks)),
        reason:
            '$wo (AK4): Ein Knopf trägt nicht Haus und linken Pfeil '
            'zugleich.',
      );
    }

    // Der bekannte Zurück-Knopf der Station ist einer der Haus-Knöpfe – er
    // führt zur Spielwelt bzw. zum Start und trägt darum das Haus, nicht den
    // Pfeil.
    final bekannt = find.byKey(station.knopf);
    expect(
      bekannt,
      findsOneWidget,
      reason: '$wo (AK4): Der Zurück-Knopf steht auf dem Screen.',
    );
    expect(
      find.descendant(of: bekannt, matching: symbol(Symbol.haus)),
      findsOneWidget,
      reason:
          '$wo (AK4): Der Zurück-Knopf zeigt das Haus – sein Ziel ist '
          'die ${station.zielName}, kein Schritt zurück.',
    );
    expect(
      find.descendant(of: bekannt, matching: symbol(Symbol.pfeilLinks)),
      findsNothing,
      reason:
          '$wo (AK4): Der Zurück-Knopf zur ${station.zielName} trägt '
          'nicht den linken Pfeil.',
    );
    // Der geprüfte Haus-Knopf ist die Trefferfläche innerhalb des bekannten
    // Zurück-Knopfs (dessen Widget trägt den Key, die Trefferfläche liegt
    // darin).
    final bekanntesElement = bekannt.evaluate().single;
    expect(
      knoepfe.any((k) => liegtIn(k.element, bekanntesElement)),
      isTrue,
      reason:
          '$wo (AK4): Der Zurück-Knopf ist einer der geprüften '
          'Haus-Knöpfe.',
    );
    return knoepfe;
  }

  /// Alle Knöpfe der Station, die den linken Pfeil tragen.
  List<InteraktivElement> pfeilKnoepfe(WidgetTester tester) {
    final interaktive = sammleInteraktive(tester);
    return [
      for (final pfeil in symbol(Symbol.pfeilLinks).evaluate())
        ?knopfVon(pfeil, interaktive),
    ];
  }

  /// Tippt den [knopf] und prüft, dass die [station] verlassen und das Ziel
  /// erreicht ist – für das Haus die Spielwelt bzw. der Start.
  Future<void> tippeUndErwarteZiel(
    WidgetTester tester,
    Station station,
    InteraktivElement knopf,
  ) async {
    await tester.tap(knopf.finder);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(station.ziel),
      findsOneWidget,
      reason:
          '${station.name} (AK4): Der Tipp führt zur '
          '${station.zielName}.',
    );
    expect(
      find.byKey(station.screen),
      findsNothing,
      reason:
          '${station.name} (AK4): Der Screen ist nach dem Tipp '
          'verlassen.',
    );
  }

  /// Tippt den [knopf] und prüft, dass die Station verlassen, aber **nicht**
  /// die Spielwelt bzw. der Start erreicht ist – so verhält sich ein Schritt
  /// zurück.
  Future<void> tippeUndErwarteSchrittZurueck(
    WidgetTester tester,
    Station station,
    InteraktivElement knopf,
  ) async {
    await tester.tap(knopf.finder);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(station.screen),
      findsNothing,
      reason: '${station.name} (AK4): Der Pfeil-Knopf verlässt den Screen.',
    );
    expect(
      find.byKey(station.ziel),
      findsNothing,
      reason:
          '${station.name} (AK4): Ein Knopf mit linkem Pfeil führt nicht '
          'zur ${station.zielName} – dafür trägt er das Haus.',
    );
    if (station.zielName == 'Spielwelt') {
      expect(
        find.byKey(start),
        findsNothing,
        reason:
            '${station.name} (AK4): Ein Knopf mit linkem Pfeil führt '
            'auch nicht zum Start.',
      );
    }
  }

  /// Öffnet die Station erneut (nach einem Tipp, der sie verlassen hat) und
  /// bestätigt, dass sie steht.
  Future<void> stationErneutOeffnen(
    WidgetTester tester,
    Station station,
    Future<void> Function(WidgetTester) oeffnen,
  ) async {
    await oeffnen(tester);
    expect(
      find.byKey(station.screen),
      findsOneWidget,
      reason: '${station.name} (AK4): Die Station ist erneut geöffnet.',
    );
  }

  /// Spielt die Station: Zuerst jeder Pfeil-Knopf – er verlässt den Screen,
  /// führt aber nicht zur Spielwelt bzw. zum Start (ein Schritt zurück).
  /// Danach jeder Haus-Knopf – er führt zur Spielwelt bzw. zum Start. Zwischen
  /// den Tipps öffnet [oeffnen] die Station vom jeweiligen Ziel aus erneut;
  /// die Knöpfe werden danach neu gesammelt (der Screen ist neu gebaut).
  /// Am Ende steht das Ziel des Hauses.
  ///
  /// Auf diesen Bildschirmen führt jeder Zurück-Weg zur Spielwelt bzw. zum
  /// Start – darum gibt es hier keinen Pfeil-Knopf (seit AP1 trägt nur der
  /// Zurück-Knopf der Minispiele den Pfeil); die Schleife prüft jeden, der
  /// künftig dazukommt.
  Future<void> stationSpielen(
    WidgetTester tester,
    Station station, {
    required Future<void> Function(WidgetTester) oeffnen,
    String? fotoName,
  }) async {
    var haeuser = pruefeHausKnoepfe(tester, station);
    var pfeile = pfeilKnoepfe(tester);
    printOnFailure(
      '${station.name}: ${haeuser.length} Haus-Knopf/Knöpfe, '
      '${pfeile.length} Pfeil-Knopf/Knöpfe auf dem Screen.',
    );
    if (fotoName != null) await foto(tester, fotoName);

    for (var i = 0; i < pfeile.length; i++) {
      if (i > 0) {
        await stationErneutOeffnen(tester, station, oeffnen);
        pfeile = pfeilKnoepfe(tester);
      }
      await tippeUndErwarteSchrittZurueck(tester, station, pfeile[i]);
    }
    if (pfeile.isNotEmpty) {
      await stationErneutOeffnen(tester, station, oeffnen);
      haeuser = pruefeHausKnoepfe(tester, station);
    }

    for (var i = 0; i < haeuser.length; i++) {
      if (i > 0) {
        await stationErneutOeffnen(tester, station, oeffnen);
        haeuser = pruefeHausKnoepfe(tester, station);
      }
      await tippeUndErwarteZiel(tester, station, haeuser[i]);
    }
  }

  /// Die Tour wie ein Kind sie spielt: App öffnen → Charakter → Alter →
  /// Spielwelt → Haus → Start → „Los geht’s“ → Spielwelt → Garderobe → Haus →
  /// Spielwelt → Bank → Haus → Spielwelt → Geldstadt → Haus → Spielwelt.
  /// Mit [fotos] entstehen Bildschirmfotos jeder Station.
  Future<void> tourSpielen(WidgetTester tester, {bool fotos = true}) async {
    await appStarten(tester);
    expect(
      find.byKey(start),
      findsOneWidget,
      reason: 'Die App startet auf dem Start-Screen.',
    );
    expect(
      symbol(Symbol.haus),
      findsNothing,
      reason:
          'Start (AK4): Auf dem Start-Screen gibt es kein Haus – es gibt '
          'nichts „darüber“.',
    );
    await erstenCharakterErstellen(tester);

    // Spielwelt: Das Haus führt zum Start.
    await stationSpielen(
      tester,
      stationen[0],
      oeffnen: spielweltOeffnen,
      fotoName: fotos ? 'ap2-haus-symbol-01-spielwelt-haus' : null,
    );
    expect(
      find.text('Schön, dass du wieder da bist!'),
      findsOneWidget,
      reason:
          'Spielwelt (AK4): Das Haus führt zum Start – mit Spielstand '
          'heißt er „Schön, dass du wieder da bist!“.',
    );
    expect(
      symbol(Symbol.haus),
      findsNothing,
      reason: 'Start (AK4): Der Start-Screen trägt kein Haus.',
    );
    if (fotos) await foto(tester, 'ap2-haus-symbol-02-start-nach-haus');

    // „Los geht’s“ → Spielwelt → Garderobe. Das Haus der Garderobe führt zur
    // Spielwelt – von dort öffnet der Garderoben-Knopf sie erneut.
    await spielweltOeffnen(tester);
    await stationen[1].oeffnen(tester);
    await stationSpielen(
      tester,
      stationen[1],
      oeffnen: stationen[1].oeffnen,
      fotoName: fotos ? 'ap2-haus-symbol-03-ankleide-haus' : null,
    );

    // Spielwelt → Bank.
    await stationen[2].oeffnen(tester);
    await stationSpielen(
      tester,
      stationen[2],
      oeffnen: stationen[2].oeffnen,
      fotoName: fotos ? 'ap2-haus-symbol-04-bank-haus' : null,
    );

    // Spielwelt → Geldstadt (Ort-Rahmen).
    await stationen[3].oeffnen(tester);
    await stationSpielen(
      tester,
      stationen[3],
      oeffnen: stationen[3].oeffnen,
      fotoName: fotos ? 'ap2-haus-symbol-05-ort-geldstadt-haus' : null,
    );

    // Am Ende der Tour steht die Spielwelt – jedes Haus hat sie bzw. den
    // Start erreicht.
    expect(
      find.byKey(welt),
      findsOneWidget,
      reason: 'Tour (AK4): Nach dem letzten Haus steht die Spielwelt.',
    );
  }

  group('AK4 Haus nur noch zur Spielwelt oder zum Start', () {
    testWidgets(
      'AK4 Tour auf dem Tablet (1920×1200): Jeder Knopf mit Haus führt zur '
      'Spielwelt bzw. zum Start, kein Knopf mit linkem Pfeil führt dorthin',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        await tourSpielen(tester);
        waechter.pruefen();
      },
      semanticsEnabled: true,
    );

    testWidgets(
      'AK4 Tour im kompakten Phone-Querformat (844×390): Jeder Knopf mit Haus '
      'führt zur Spielwelt bzw. zum Start, kein Knopf mit linkem Pfeil führt '
      'dorthin',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, phoneQuer844);
        await tourSpielen(tester, fotos: false);
        waechter.pruefen();
      },
      semanticsEnabled: true,
    );

    testWidgets(
      'AK4 Zweiter Start mit Spielstand (Spielwelt ohne Start darunter): Das '
      'Haus führt auch ohne Stapel zum Start',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        await weltMitFortschrittOeffnen(tester);
        expect(
          find.byKey(start),
          findsNothing,
          reason:
              'Zweiter Start: Die App startet direkt in der Spielwelt, '
              'ohne Start-Screen darunter.',
        );

        await stationSpielen(
          tester,
          stationen[0],
          oeffnen: spielweltOeffnen,
          fotoName: 'ap2-haus-symbol-06-zweiter-start-spielwelt-haus',
        );
        expect(
          find.text('Schön, dass du wieder da bist!'),
          findsOneWidget,
          reason:
              'Zweiter Start (AK4): Das Haus hat den Start-Screen '
              'geöffnet (Ersatzweg ohne Stapel).',
        );
        waechter.pruefen();
      },
      semanticsEnabled: true,
    );
  });
}
