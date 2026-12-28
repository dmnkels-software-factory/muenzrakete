import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../ui/helpers/spiel_oeffnen.dart'
    show
        appStarten,
        bankOeffnen,
        belohnungOeffnen,
        einkaufsladenBezahlenOeffnen,
        einkaufsladenWechselgeldOeffnen,
        erstenCharakterErstellen,
        garderobeAngezogenOeffnen,
        garderobeOeffnen,
        geldstadtFachOeffnen,
        geldstadtTippOeffnen,
        levelFeierOeffnen,
        sparabenteuerFortschrittOeffnen,
        sparabenteuerTippOeffnen,
        sparzielFeierOeffnen,
        weltMitFortschrittOeffnen;
import 'pruefgroessen.dart';

/// Mindestabstand zwischen getrennten Blöcken (Akzeptanzkriterium 5).
const double mindestAbstand = 12.0;

/// Kantentoleranz der Rechteck-Prüfungen in dp (wie in den bestehenden
/// Helfern: Kantenberührung bis 0,5 dp gilt nicht als Überlappung).
const double _toleranz = 0.5;

/// Anteil der Bildschirmfläche, ab dem eine Fläche als Hintergrund zählt
/// (Scrim, Scaffold-Material): Hintergründe decken den Screen ab, sie sind
/// keine Blöcke im Sinn der Abstands- und Überlappungsprüfung.
const double _hintergrundAnteil = 0.95;

/// Setzt die [pruefgroesse] als logische Größe des Testgeräts (DPR 1).
void alsPruefgroesse(WidgetTester tester, Pruefgroesse pruefgroesse) {
  tester.view.physicalSize = pruefgroesse.groesse;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Ein prüfbarer Screen-Zustand der App (ein Screen, optional mit offenem
/// modalem Overlay).
class ScreenFall {
  const ScreenFall({required this.name, required this.oeffnen, this.modal});

  /// Kurzname für Test-Benennung und Befund-Liste (z. B. `welt`).
  final String name;

  /// Startet eine frische App und navigiert bis zum Screen; danach steht der
  /// Screen (alle Animationen müssen durch `pumpAndSettle` beendet sein).
  final Future<void> Function(WidgetTester tester) oeffnen;

  /// Finder des offenen modalen Overlays (Belohnung, Level-Feier): Ein
  /// Dialog über dem Abdunkler darf den Screen darunter überlagern – der
  /// Prüfer prüft dann die Elemente des Overlays und die des Screens darunter
  /// getrennt (paarweise), nie kreuzweise.
  final Finder? modal;
}

/// Alle Screens der App: feste Screens plus jeder registrierte Ort
/// (`placeRegistry`) und jedes registrierte Minispiel (`minigameRegistry`) –
/// ein neuer Ort oder Minispiel erscheint damit automatisch in der Prüfung.
///
/// Dazu die Zwischenstände (UI-Überholung 2, Teil 2 – AP9): Ein Screen sieht
/// nach jedem Griff anders aus – lange Zahlen im HUD, „angezogen“ in der
/// Garderobe, ein leerer oder voller Geldsack, Kosmos Tipps nach einem
/// Fehler, Regal-Fächer und Wechselgeld-Fach. Diese Zustände hängen an festen
/// Abläufen (`…Oeffnen` in `spiel_oeffnen.dart`), weil nur sie den Screen in
/// den Zustand bringen.
List<ScreenFall> screenFaelle() => [
  ScreenFall(name: 'start_erstellung', oeffnen: (t) => appStarten(t)),
  ScreenFall(name: 'start_begruessung', oeffnen: _startMitSpielstand),
  ScreenFall(
    name: 'welt',
    oeffnen: (t) async {
      await appStarten(t);
      await erstenCharakterErstellen(t);
    },
  ),
  ScreenFall(
    name: 'welt_fortschritt',
    oeffnen: (t) => weltMitFortschrittOeffnen(t),
  ),
  ScreenFall(name: 'garderobe', oeffnen: (t) => garderobeOeffnen(t)),
  ScreenFall(
    name: 'garderobe_freigeschaltet',
    oeffnen: (t) => garderobeOeffnen(t, xp: 120, sterne: 12),
  ),
  ScreenFall(
    name: 'garderobe_angezogen',
    oeffnen: (t) => garderobeAngezogenOeffnen(t),
  ),
  ScreenFall(
    name: 'levelup_feier',
    oeffnen: levelFeierOeffnen,
    modal: find.byKey(const Key('levelup_feier')),
  ),
  ScreenFall(
    name: 'belohnung',
    oeffnen: belohnungOeffnen,
    modal: find.byKey(const Key('belohnung')),
  ),
  for (final ort in placeRegistry.places)
    ScreenFall(
      name: 'ort_${ort.id}',
      oeffnen: ort.id == 'bank'
          ? (t) => bankOeffnen(t)
          : (t) => ortOeffnen(t, ort.id),
    ),
  // Bank in weiteren Geldständen: leerer Geldsack (Einladung zum Spielen)
  // und viel Geld mit gefülltem Schwein (viele Stücke in der zweiten Reihe).
  ScreenFall(
    name: 'ort_bank_leer',
    oeffnen: (t) => bankOeffnen(t, taschengeldCent: 0),
  ),
  ScreenFall(
    name: 'ort_bank_viel_geld',
    oeffnen: (t) =>
        bankOeffnen(t, taschengeldCent: 12345, sparschweinCent: 420),
  ),
  ScreenFall(
    name: 'sparziel_feier',
    oeffnen: sparzielFeierOeffnen,
    modal: find.byKey(const Key('sparziel_feier')),
  ),
  for (final spiel in minigameRegistry.spiele)
    ScreenFall(
      name: 'spiel_${spiel.id}',
      oeffnen: (t) => spielOeffnen(t, spiel.id),
    ),
  // Zwischenstände der Minispiele nach festen Abläufen: Regal-Fächer und
  // falsche Kiste (Geldstadt), Ware gewählt und Wechselgeld (Einkaufsladen),
  // Fortschritt und abgelehnte Münze (Sparabenteuer).
  ScreenFall(name: 'spiel_geldstadt_fach', oeffnen: geldstadtFachOeffnen),
  ScreenFall(name: 'spiel_geldstadt_tipp', oeffnen: geldstadtTippOeffnen),
  ScreenFall(
    name: 'spiel_einkaufsladen_gewaehlt',
    oeffnen: einkaufsladenBezahlenOeffnen,
  ),
  ScreenFall(
    name: 'spiel_einkaufsladen_wechselgeld',
    oeffnen: einkaufsladenWechselgeldOeffnen,
  ),
  ScreenFall(
    name: 'spiel_sparabenteuer_fortschritt',
    oeffnen: sparabenteuerFortschrittOeffnen,
  ),
  ScreenFall(
    name: 'spiel_sparabenteuer_tipp',
    oeffnen: sparabenteuerTippOeffnen,
  ),
];

/// Start-Screen mit vorhandenem Spielstand („Schön, dass du wieder da
/// bist!“) – über den Haus-Knopf der Spielwelt erreicht.
Future<void> _startMitSpielstand(WidgetTester tester) async {
  await appStarten(tester);
  await erstenCharakterErstellen(tester);
  await tester.tap(find.byKey(const Key('welt_zurueck_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('start_button')),
    findsOneWidget,
    reason: 'Der Haus-Knopf führt zurück zum Start-Screen.',
  );
}

/// Öffnet den Ort mit [ortId] über seine Kachel in der Spielwelt.
Future<void> ortOeffnen(WidgetTester tester, String ortId) async {
  await appStarten(tester);
  await erstenCharakterErstellen(tester);
  await tester.tap(find.byKey(Key('ort_karte_$ortId')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(Key('ort_screen_$ortId')),
    findsOneWidget,
    reason: 'Die Kachel muss den Ort „$ortId“ öffnen.',
  );
}

/// Öffnet das Minispiel mit [spielId] über seine Startkarte: Die Orte
/// werden der Reihe nach durchsucht, bis einer die Karte `spiel_karte_<id>`
/// zeigt.
Future<void> spielOeffnen(WidgetTester tester, String spielId) async {
  await appStarten(tester);
  await erstenCharakterErstellen(tester);
  for (final ort in placeRegistry.places) {
    await tester.tap(find.byKey(Key('ort_karte_${ort.id}')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    final karte = find.byKey(Key('spiel_karte_$spielId'));
    if (karte.evaluate().isEmpty) {
      await tester.tap(find.byKey(const Key('ort_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      continue;
    }
    await tester.tap(karte);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(Key('spiel_screen_$spielId')),
      findsOneWidget,
      reason: 'Die Startkarte muss das Minispiel „$spielId“ öffnen.',
    );
    return;
  }
  fail('Kein Ort zeigt die Startkarte des Minispiels „$spielId“.');
}

/// Ein Befund der Screen-Prüfung; [art] nennt das Kriterium, [text] das
/// Element (oder das Paar). [schluessel] ist der stabile Eintrag der
/// Befund-Liste (`bekannte_befunde.dart`).
class Befund {
  const Befund(this.art, this.text, {this.detail = ''});

  /// `fehlerstil`, `ohneMaterial`, `wortumbruch`, `abgeschnitten`,
  /// `ueberlappung` oder `abstand`.
  final String art;

  /// Betroffene(s) Element(e), kurz und stabil.
  final String text;

  /// Ergänzung für die Fehlermeldung (nicht Teil des Schlüssels).
  final String detail;

  String get schluessel => '$art: $text';

  @override
  bool operator ==(Object other) =>
      other is Befund && other.schluessel == schluessel;

  @override
  int get hashCode => schluessel.hashCode;

  @override
  String toString() => detail.isEmpty ? schluessel : '$schluessel ($detail)';
}

/// Art eines geprüften Elements. `symbol` sind die eigenen Symbole der App
/// (`SymbolBild`): wie früher die Icons zählen sie für die Überlappungsprüfung
/// (Kriterium 4), aber nicht als Block für die Abstandsprüfung (Kriterium 5)
/// – ein Symbol in einem Knopf ist gestapelter Inhalt, kein eigener Block.
enum _Art { text, symbol, bild, block, interaktiv }

class _Element {
  _Element({
    required this.element,
    required this.name,
    required this.art,
    required this.rect,
    required this.benannt,
  });

  final Element element;

  /// Kurzname ohne Art-Vorsatz (Key, Bild-Datei oder Text); die Art zeigt
  /// [text].
  String name;

  /// Art des Elements; beim Zusammenfassen gleichnamiger Flächen gewinnt die
  /// interaktive (Knopf-Name).
  _Art art;

  /// Name stammt aus einem App-Key (nicht nur aus dem Widget-Typ).
  final bool benannt;

  /// Sichtbares Rechteck in globalen logischen Pixeln (bereits auf Screen-
  /// und Vorschau-Ausschnitte begrenzt).
  Rect rect;

  /// Block-Vorfahren von nah nach fern (wird nach dem Sammeln gesetzt).
  List<RenderObject> blockVorfahren = const [];

  RenderObject get render => element.renderObject!;

  bool get istText => art == _Art.text;
  bool get istBild => art == _Art.bild;
  bool get istSymbol => art == _Art.symbol;

  /// Fläche, Bild oder Knopf – zählt für die Abstands-Prüfung (Kriterium 5).
  bool get istBlock => art != _Art.text && art != _Art.symbol;

  /// Name im Befund (`Text(…)`, `Symbol(…)`, `Bild(…)`, `Block(…)`,
  /// `Knopf(…)`) – stabiler Bestandteil des Schlüssels in der Befund-Liste.
  String get text => switch (art) {
    _Art.text => name,
    _Art.symbol => 'Symbol($name)',
    _Art.bild => 'Bild($name)',
    _Art.block => 'Block($name)',
    _Art.interaktiv => 'Knopf($name)',
  };
}

/// Prüft den aktuell gebauten Screen auf die Kriterien 1–5 und gibt jeden
/// Befund zurück. Muss nach `pumpAndSettle` aufgerufen werden (der Prüfer
/// settle selbst noch einmal, damit auch Endpositionen von Animationen –
/// z. B. der Rakete der Level-Feier – geprüft werden).
///
/// - Kriterium 1: kein Text im Fehlerstil (gelbe doppelte Unterstreichung),
///   jeder Text hat einen `Material`-Vorfahren.
/// - Kriterium 2: jeder Zeilenumbruch liegt an einer Wortgrenze.
/// - Kriterium 3: kein Text ist abgeschnitten (maxLines, Breite, und – seit
///   AP9 – kein ausschneidender Vorfahre oder Bildschirmrand, der ein Stück
///   des Texts verdeckt).
/// - Kriterium 4: sichtbare Texte, Bilder, Flächen und Knöpfe überlappen sich
///   nicht; Ausnahmen: Vorfahren-Beziehung (gestapelter Inhalt) und
///   Bild-Ebenen innerhalb derselben Fläche (Charakter-Grafik).
/// - Kriterium 5: getrennte Blöcke haben mindestens [mindestAbstand] dp
///   Abstand; Ausnahme: Blöcke innerhalb derselben Karte.
///
/// Mit [modal] wird das offene modale Overlay benannt; Elemente des Overlays
/// und des Screens darunter werden paarweise nicht gegeneinander geprüft.
Future<List<Befund>> pruefeScreen(
  WidgetTester tester, {
  required String screen,
  Finder? modal,
}) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  final befunde = <Befund>{};
  final bildschirm =
      Offset.zero &
      Size(
        tester.view.physicalSize.width / tester.view.devicePixelRatio,
        tester.view.physicalSize.height / tester.view.devicePixelRatio,
      );
  final elemente = _elemente(bildschirm);
  final modaleWurzeln = modal == null
      ? const <Element>[]
      : modal.evaluate().toList();

  for (final e in elemente.where((e) => e.istText)) {
    befunde.addAll(_pruefeText(e));
  }
  befunde.addAll(_pruefePaare(elemente, modaleWurzeln));
  final sortiert = befunde.toList()
    ..sort((a, b) => a.schluessel.compareTo(b.schluessel));
  if (sortiert.isNotEmpty) {
    printOnFailure(
      'Befunde $screen (${bildschirm.width.toInt()}×'
      '${bildschirm.height.toInt()}):\n'
      '${sortiert.map((b) => '  $b').join('\n')}',
    );
  }
  return sortiert;
}

/// Formatiert [befunde] als Zeilen für die Befund-Liste (zum Kopieren).
String befundeAlsQuelltext(Iterable<Befund> befunde) => befunde
    .map((b) => "        '${b.schluessel.replaceAll("'", r"\'")}',")
    .join('\n');

/// Ergebnis des Abgleichs eines Prüfer-Laufs mit der Befund-Liste.
class BefundAbgleich {
  const BefundAbgleich({
    required this.gefunden,
    required this.neu,
    required this.veraltet,
    required this.geseheneAusnahmen,
  });

  /// Alle Befunde des Laufs (Schlüssel, sortiert) – der Testbericht.
  final List<String> gefunden;

  /// Befunde, die in keiner Liste stehen: neuer Fehler, sofort rot.
  final List<Befund> neu;

  /// Einträge der Screen-Liste, die nicht mehr auftreten: bitte entfernen.
  final List<String> veraltet;

  /// Ausnahmen aus [ausnahmen], die in diesem Lauf auftraten.
  final Set<String> geseheneAusnahmen;

  bool get ok => neu.isEmpty && veraltet.isEmpty;
}

/// Gleicht die [gefunden]en Befunde eines Screens mit der Befund-Liste ab
/// (UI-Überholung 2, Teil 2 – AP1b): Die Liste darf nur schrumpfen. Jeder
/// Befund muss in [bekannt] (dem Screen-Eintrag von `bekannteBefunde`) oder
/// in [ausnahmen] stehen, und jeder Screen-Eintrag muss auftreten.
/// Fehlerstil und fehlender `Material`-Vorfahre (Kriterium 1) sind nie
/// erlaubt – auch nicht per Liste.
BefundAbgleich gleicheBefundeAb({
  required String screen,
  required List<Befund> gefunden,
  required Map<String, String> bekannt,
  required Map<String, String> ausnahmen,
}) {
  final schluessel = gefunden.map((b) => b.schluessel).toSet();
  final neu = gefunden
      .where(
        (b) =>
            b.art == 'fehlerstil' ||
            b.art == 'ohneMaterial' ||
            (!bekannt.containsKey(b.schluessel) &&
                !ausnahmen.containsKey(b.schluessel)),
      )
      .toList();
  final veraltet = bekannt.keys.where((k) => !schluessel.contains(k)).toList()
    ..sort();
  return BefundAbgleich(
    gefunden: schluessel.toList()..sort(),
    neu: neu,
    veraltet: veraltet,
    geseheneAusnahmen: schluessel.where(ausnahmen.containsKey).toSet(),
  );
}

// ---------------------------------------------------------------------------
// Elemente sammeln
// ---------------------------------------------------------------------------

List<_Element> _elemente(Rect bildschirm) {
  final flaeche = bildschirm.width * bildschirm.height;
  final elemente = <_Element>[];
  final bloecke = <RenderObject>{};

  void hinzufuegen(
    Element element,
    _Art art,
    String name, {
    bool benannt = false,
  }) {
    final ro = element.renderObject;
    if (ro == null) return;
    final rect = _sichtbaresRechteck(ro, bildschirm);
    if (rect == null) return;
    // Hintergründe (Scrim, Scaffold-Material) sind keine Blöcke.
    if (art != _Art.text &&
        rect.width * rect.height >= _hintergrundAnteil * flaeche) {
      return;
    }
    elemente.add(
      _Element(
        element: element,
        name: name,
        art: art,
        rect: rect,
        benannt: benannt,
      ),
    );
    if (art == _Art.block) bloecke.add(ro);
  }

  for (final element in find.byType(RichText).evaluate()) {
    final ro = element.renderObject;
    if (ro is! RenderParagraph) continue;
    final text = ro.text.toPlainText(includeSemanticsLabels: false);
    if (text.trim().isEmpty) continue;
    hinzufuegen(element, _Art.text, _textName(ro, text, element));
  }
  // Eigene Symbole (`SymbolBild`) wie früher die Icons: als eigenes Element
  // mit Dateinamen, damit „Symbol in Knopf“ nie als „Bild überlappt Knopf“
  // zählt (der Knopf ist sein Vorfahre) und nicht als Block für Abstände.
  for (final element in find.byType(SymbolBild).evaluate()) {
    hinzufuegen(
      element,
      _Art.symbol,
      (element.widget as SymbolBild).symbol.assetName.split('/').last,
    );
  }
  for (final element in find.byType(Image).evaluate()) {
    // Das `Image` eines `SymbolBild` ist schon über sein Symbol erfasst.
    if (_inSymbolBild(element)) continue;
    final quelle = (element.widget as Image).image;
    final name = quelle is AssetImage
        ? quelle.assetName.split('/').last
        : quelle.runtimeType.toString();
    hinzufuegen(element, _Art.bild, name);
  }
  for (final element
      in find
          .byWidgetPredicate(
            (w) => w is DecoratedBox || w is ColoredBox || w is Material,
          )
          .evaluate()) {
    if (!_istSichtbareFlaeche(element)) continue;
    final (name, benannt) = _nameMitSchluessel(element);
    hinzufuegen(element, _Art.block, name, benannt: benannt);
  }
  for (final element in find.byWidgetPredicate(_istInteraktiv).evaluate()) {
    final (name, benannt) = _nameMitSchluessel(element);
    hinzufuegen(element, _Art.interaktiv, name, benannt: benannt);
  }

  for (final e in elemente) {
    e.blockVorfahren = _blockKette(e.render, bloecke);
  }
  return _vereine(elemente);
}

/// Fasst Flächen mit gleichem **Key** zusammen, die sich überlappen: Sie sind
/// ein visuelles Element – das `InkWell` und seine Fläche tragen denselben
/// Key, der Füllbalken liegt als Stack-Geschwister über dem Balken-Hintergrund,
/// das Schwein-Bild über seinem Füllbalken. Gestapelter Inhalt *innerhalb*
/// eines benannten Bausteins (Ausnahme von Kriterium 4) wird so strukturell
/// erkannt statt über eine Ausnahme-Liste; der Knopf-Name gewinnt, weil
/// Interaktivität die stärkere Eigenschaft ist. Texte und Flächen ohne Key
/// (Typ-Name) bleiben getrennt – dort wäre ein Gleichnamig-Sein kein Beweis.
List<_Element> _vereine(List<_Element> elemente) {
  final vereint = <_Element>[];
  for (final e in elemente) {
    if (e.istText || !e.benannt) {
      vereint.add(e);
      continue;
    }
    _Element? schon;
    for (final v in vereint) {
      if (!v.istText &&
          v.benannt &&
          v.name == e.name &&
          v.rect.overlaps(e.rect)) {
        schon = v;
        break;
      }
    }
    if (schon == null) {
      vereint.add(e);
      continue;
    }
    // Das größere Rechteck vertritt das Element; ist eines interaktiv, ist
    // das zusammengefasste Element ein Knopf.
    if (e.rect.longestSide > schon.rect.longestSide) schon.rect = e.rect;
    if (e.art == _Art.interaktiv) schon.art = _Art.interaktiv;
  }
  return vereint;
}

/// Sichtbare Fläche (Deckfarbe, Verlauf oder Rahmen)?
bool _istSichtbareFlaeche(Element element) {
  final ro = element.renderObject;
  final widget = element.widget;
  Color? farbe;
  var sichtbar = false;
  if (ro is RenderDecoratedBox) {
    final d = ro.decoration;
    if (d is BoxDecoration) {
      farbe = d.color;
      sichtbar = d.gradient != null || d.border != null;
    }
  } else if (widget is ColoredBox) {
    farbe = widget.color;
  } else if (widget is Material) {
    farbe = widget.color;
    if (farbe == null && ro is RenderPhysicalModel) farbe = ro.color;
    if (farbe == null && ro is RenderPhysicalShape) farbe = ro.color;
  } else {
    return false;
  }
  return sichtbar || (farbe != null && farbe.a > 0);
}

/// Wählt interaktive Widgets aus (wie das Abnahme-Kit: alles, was auf Taps
/// oder Ziehen reagiert und aktiviert ist).
bool _istInteraktiv(Widget w) {
  if (w is InkWell) return w.onTap != null || w.onLongPress != null;
  if (w is IconButton) return w.onPressed != null;
  if (w is ElevatedButton) return w.onPressed != null;
  if (w is TextButton) return w.onPressed != null;
  if (w is OutlinedButton) return w.onPressed != null;
  if (w is FloatingActionButton) return w.onPressed != null;
  if (w is Draggable) return true; // auch LongPressDraggable
  if (w is DragTarget) return true;
  if (w is GestureDetector) {
    return w.onTap != null ||
        w.onTapUp != null ||
        w.onTapDown != null ||
        w.onDoubleTap != null ||
        w.onLongPress != null ||
        w.onPanUpdate != null;
  }
  return false;
}

/// Name eines Widgets: eigener Key, sonst der nächste stabile Key über ihm,
/// sonst der Typ (dann `benannt == false`). Stabil heißt: ein `Key('…')` aus
/// der App. Flutter-interne Keys ([GlobalKey] der `InkFeatures`-Ebene jedes
/// `Material`, Slot-Keys des Scaffold, der Overlay-Einträge) sind von Lauf zu
/// Lauf anders oder kein Name der App und werden übersprungen – so heißen
/// `InkWell`s nach ihrer Karte, nicht mehr `Knopf([GlobalKey#… ink renderer])`.
(String, bool) _nameMitSchluessel(Element element) {
  final eigener = _schluesselVon(element.widget.key);
  if (eigener != null) return (eigener, true);
  String? geerbt;
  element.visitAncestorElements((a) {
    final k = _schluesselVon(a.widget.key);
    if (k != null) {
      geerbt = k;
      return false;
    }
    return true;
  });
  if (geerbt != null) return (geerbt!, true);
  return (element.widget.runtimeType.toString(), false);
}

/// Stabiler Name eines Keys: `ValueKey<String>` (auch `Key('…')`) als Text –
/// die Konvention der App (`Key('bereich_element')`). Alles andere
/// (`GlobalKey` der Flutter-Interna wie die `InkFeatures`-Ebene jedes
/// `Material`, Slot-Keys des Scaffold, `UniqueKey`) ist instabil oder kein
/// Name der App und liefert `null` – die Suche läuft dann weiter nach oben.
String? _schluesselVon(Key? key) => key is ValueKey<String> ? key.value : null;

/// Name eines Textes: `Text("…")` mit dem nächsten Key; Icons als
/// `Icon(#<key>)`, ohne Key über ihren Codepoint (`Icon(U+E050)`) – der
/// unterscheidet die Symbole, ohne von Flutters internen Keys abzuhängen.
String _textName(RenderParagraph ro, String text, Element element) {
  if (ro.text.style?.fontFamily == 'MaterialIcons') {
    final schluessel = _nexterSchluessel(element, (w) => w is Icon);
    if (schluessel != null) return 'Icon(#$schluessel)';
    final code = ro.text.toPlainText(includeSemanticsLabels: false).runes;
    final zeichen = code.isEmpty ? 0 : code.first;
    return 'Icon(U+${zeichen.toRadixString(16).toUpperCase().padLeft(4, '0')})';
  }
  final kurz = text.length > 24 ? '${text.substring(0, 24)}…' : text;
  final schluessel = _nexterSchluessel(element, (w) => w is Text);
  return 'Text("$kurz"${schluessel == null ? '' : ' #$schluessel'})';
}

/// Nächster stabiler Key von [element] aus nach oben; die Suche endet am
/// (einschließenden) Widget, auf das [grenze] zutrifft – der Key eines `Text`
/// oder `Icon` gehört noch zum Element, der seiner Karte nicht mehr.
String? _nexterSchluessel(Element element, bool Function(Widget) grenze) {
  final eigener = _schluesselVon(element.widget.key);
  if (eigener != null) return eigener;
  String? gefunden;
  element.visitAncestorElements((a) {
    final k = _schluesselVon(a.widget.key);
    if (k != null) {
      gefunden = k;
      return false;
    }
    return !grenze(a.widget);
  });
  return gefunden;
}

/// Sichtbares Rechteck eines Render-Objekts: globale Position (inkl.
/// Transformationen wie FittedBox-Skalierung), begrenzt auf ausschneidende
/// Vorfahren (Clip, Viewport) und den Bildschirm. `null`, wenn unsichtbar
/// (Offstage, Deckkraft 0, außerhalb).
Rect? _sichtbaresRechteck(RenderObject ro, Rect bildschirm) {
  if (ro is! RenderBox || !ro.hasSize || ro.size.isEmpty) return null;
  var rect = MatrixUtils.transformRect(
    ro.getTransformTo(null),
    Offset.zero & ro.size,
  );
  RenderObject? p = ro.parent;
  while (p != null) {
    if (p is RenderOpacity && p.opacity == 0) return null;
    if (p is RenderAnimatedOpacity && p.opacity.value == 0) return null;
    if (p is RenderSliverOffstage && p.offstage) return null;
    if (p is RenderOffstage && p.offstage) return null;
    if (p is RenderBox &&
        p.hasSize &&
        (p is RenderClipRect ||
            p is RenderClipRRect ||
            p is RenderClipOval ||
            p is RenderClipPath ||
            p is RenderAbstractViewport)) {
      rect = rect.intersect(
        MatrixUtils.transformRect(p.getTransformTo(null), Offset.zero & p.size),
      );
    }
    p = p.parent;
  }
  rect = rect.intersect(bildschirm);
  if (rect.width <= _toleranz || rect.height <= _toleranz) return null;
  return rect;
}

/// Kette der Block-Vorfahren (von nah nach fern).
List<RenderObject> _blockKette(RenderObject ro, Set<RenderObject> bloecke) {
  final kette = <RenderObject>[];
  RenderObject? p = ro.parent;
  while (p != null) {
    if (bloecke.contains(p)) kette.add(p);
    p = p.parent;
  }
  return kette;
}

bool _istNachfahreVon(Element knoten, Element vorfahre) {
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

/// Liegt das Element innerhalb eines [SymbolBild] (z. B. sein `Image`)?
bool _inSymbolBild(Element element) {
  var drin = false;
  element.visitAncestorElements((a) {
    if (a.widget is SymbolBild) {
      drin = true;
      return false;
    }
    return true;
  });
  return drin;
}

// ---------------------------------------------------------------------------
// Kriterien 1–3: Texte
// ---------------------------------------------------------------------------

List<Befund> _pruefeText(_Element e) {
  final ro = e.render as RenderParagraph;
  final befunde = <Befund>[];

  // Kriterium 1: Material-Vorfahre und kein Fehlerstil.
  if (!_hatMaterialVorfahren(e.element)) {
    befunde.add(
      Befund('ohneMaterial', e.text, detail: 'kein Material-Vorfahre'),
    );
  }
  _stile(ro.text, (style) {
    if (style != null &&
        style.decoration?.contains(TextDecoration.underline) == true) {
      befunde.add(
        Befund(
          'fehlerstil',
          e.text,
          detail: 'Unterstreichung ${style.decorationStyle}',
        ),
      );
    }
  });

  // Kriterium 3: nicht abgeschnitten.
  if (ro.didExceedMaxLines) {
    befunde.add(
      Befund(
        'abgeschnitten',
        e.text,
        // Ohne maxLines meldet Flutter den Befund nur, wenn eine Zeile die
        // Box übersteigt und mit Ellipse endet (TextPainter.didExceedMaxLines)
        // – dann ist nicht die Zeilenzahl, sondern die Breite die Ursache.
        detail: ro.maxLines != null
            ? 'überschreitet maxLines (${ro.maxLines})'
            : 'Zeile breiter als die Box (${ro.size.width.toStringAsFixed(1)} dp), '
                  'mit Ellipse abgekürzt (kein maxLines gesetzt)',
      ),
    );
  }
  final text = ro.text.toPlainText(includeSemanticsLabels: false);
  final zeilen = text.isEmpty ? const <_Zeile>[] : _zeilen(ro, text);
  for (final zeile in zeilen) {
    // Leerraum am Zeilenende gehört nicht zur sichtbaren Zeile: Sein
    // Auswahlgrechteck darf über die Box hinausragen (Flutter rechnet ihn
    // zur Zeilenbreite nicht dazu), ein abgeschnittenes Wort schon.
    for (final box in ro.getBoxesForSelection(zeile.sichtbar)) {
      if (box.right > ro.size.width + _toleranz) {
        befunde.add(
          Befund(
            'abgeschnitten',
            e.text,
            detail:
                'Zeile ${box.right.toStringAsFixed(1)} dp breiter als '
                'die Box (${ro.size.width.toStringAsFixed(1)} dp)',
          ),
        );
        break;
      }
    }
  }

  // Kriterium 3 (AP9): Der Text ist vollständig sichtbar – kein
  // ausschneidender Vorfahre (Clip, Viewport) und kein Bildschirmrand
  // schneidet ihn. Das sichtbare Rechteck des Elements ist bereits auf
  // beides begrenzt; ist es kleiner als der Text selbst, fehlt ein Stück.
  final voll = MatrixUtils.transformRect(
    ro.getTransformTo(null),
    Offset.zero & ro.size,
  );
  final sichtbar = e.rect;
  if (voll.left < sichtbar.left - _toleranz ||
      voll.right > sichtbar.right + _toleranz ||
      voll.top < sichtbar.top - _toleranz ||
      voll.bottom > sichtbar.bottom + _toleranz) {
    befunde.add(
      Befund(
        'abgeschnitten',
        e.text,
        detail:
            'Text ${voll.width.toStringAsFixed(1)}×${voll.height.toStringAsFixed(1)} dp, '
            'sichtbar nur ${sichtbar.width.toStringAsFixed(1)}×'
            '${sichtbar.height.toStringAsFixed(1)} dp – ein ausschneidender '
            'Vorfahre oder der Bildschirmrand schneidet ihn ab',
      ),
    );
  }

  // Kriterium 2: Umbrüche nur an Wortgrenzen.
  for (final stelle in zeilen.skip(1).map((z) => z.anfang)) {
    final davor = text[stelle - 1];
    final danach = text[stelle];
    if (_istWortgrenze(davor) || _istLeerraum(danach)) continue;
    final von = math.max(0, stelle - 12);
    final bis = math.min(text.length, stelle + 12);
    befunde.add(
      Befund(
        'wortumbruch',
        e.text,
        detail:
            'Umbruch zwischen „$davor“ und „$danach“: '
            '„${text.substring(von, bis)}“',
      ),
    );
  }
  return befunde;
}

void _stile(InlineSpan span, void Function(TextStyle? style) besuch) {
  besuch(span.style);
  if (span is TextSpan) {
    for (final kind in span.children ?? const <InlineSpan>[]) {
      _stile(kind, besuch);
    }
  }
}

bool _hatMaterialVorfahren(Element element) {
  var gefunden = false;
  element.visitAncestorElements((a) {
    if (a.widget is Material) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

/// Code units der Leerraum-Arten, an denen ein Umbruch immer an einer
/// Wortgrenze liegt: Leerzeichen, Tab, geschütztes Leerzeichen (U+00A0),
/// schmales (U+2009) und schmales geschütztes Leerzeichen (U+202F).
const List<int> _leerraumZeichen = [0x20, 0x09, 0x00A0, 0x2009, 0x202F];

/// Code units, nach denen ein Umbruch an einer Wortgrenze liegt:
/// Zeilenumbruch, Wagenrücklauf und die Bindestrich-Familie (U+002D,
/// U+2010 bis U+2014, weicher Trennstrich U+00AD).
const List<int> _trennstrichZeichen = [
  0x0A, 0x0D, 0x2D, //
  0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x00AD,
];

bool _istLeerraum(String c) => _leerraumZeichen.contains(c.codeUnitAt(0));

bool _istWortgrenze(String c) =>
    _istLeerraum(c) || _trennstrichZeichen.contains(c.codeUnitAt(0));

/// Eine Zeile eines Texts: [anfang] ist der Offset des ersten Zeichens,
/// [sichtbar] der Auswahlbereich ohne Leerraum am Zeilenende.
typedef _Zeile = ({int anfang, TextSelection sichtbar});

/// Die Zeilen eines Texts: über die Cursor-Y-Position je Zeichen bestimmt –
/// weicht sie vom Vorgänger ab, beginnt zwischen den beiden Zeichen eine
/// neue Zeile (der Umbruch liegt hinter dem Zeichen davor).
List<_Zeile> _zeilen(RenderParagraph ro, String text) {
  final zeilen = <_Zeile>[];
  var anfang = 0;
  double? letzteY;
  for (var i = 0; i < text.length; i++) {
    final y = ro.getOffsetForCaret(TextPosition(offset: i), Rect.zero).dy;
    if (letzteY != null && (y - letzteY).abs() > _toleranz) {
      zeilen.add(_zeileBis(text, anfang, i));
      anfang = i;
    }
    letzteY = y;
  }
  zeilen.add(_zeileBis(text, anfang, text.length));
  return zeilen;
}

_Zeile _zeileBis(String text, int anfang, int exklusivEnde) {
  var ende = exklusivEnde;
  while (ende > anfang && _istLeerraum(text[ende - 1])) {
    ende--;
  }
  return (
    anfang: anfang,
    sichtbar: TextSelection(baseOffset: anfang, extentOffset: ende),
  );
}

// ---------------------------------------------------------------------------
// Kriterien 4 und 5: Paare
// ---------------------------------------------------------------------------

List<Befund> _pruefePaare(
  List<_Element> elemente,
  List<Element> modaleWurzeln,
) {
  final befunde = <Befund>[];
  // Die Wurzel des Overlays selbst und alles darunter gehört zum Overlay.
  bool imModal(_Element e) => modaleWurzeln.any(
    (m) => identical(e.element, m) || _istNachfahreVon(e.element, m),
  );

  for (var i = 0; i < elemente.length; i++) {
    for (var j = i + 1; j < elemente.length; j++) {
      final a = elemente[i];
      final b = elemente[j];
      // Gestapelter Inhalt: das eine liegt im anderen.
      if (_istNachfahreVon(a.element, b.element) ||
          _istNachfahreVon(b.element, a.element)) {
        continue;
      }
      // Dialog über dem Abdunkler darf den Screen darunter überlagern.
      if (imModal(a) != imModal(b)) continue;

      final schnitt = a.rect.intersect(b.rect);
      final ueberlappt =
          !schnitt.isEmpty &&
          schnitt.width > _toleranz &&
          schnitt.height > _toleranz;
      if (ueberlappt) {
        // Bild-Ebenen innerhalb derselben Fläche (Charakter-Grafik).
        if (a.istBild &&
            b.istBild &&
            a.blockVorfahren.isNotEmpty &&
            identical(a.blockVorfahren.first, b.blockVorfahren.first)) {
          continue;
        }
        befunde.add(
          Befund('ueberlappung', _paar(a, b), detail: 'Schnitt $schnitt'),
        );
        continue;
      }
      // Kriterium 5: Abstand getrennter Blöcke.
      if (!a.istBlock || !b.istBlock) continue;
      if (_gleicheKarte(a, b)) continue;
      final abstand = _abstand(a.rect, b.rect);
      if (abstand < mindestAbstand - _toleranz) {
        befunde.add(
          Befund(
            'abstand',
            _paar(a, b),
            detail: '${abstand.toStringAsFixed(1)} dp',
          ),
        );
      }
    }
  }
  return befunde;
}

String _paar(_Element a, _Element b) {
  final namen = [a.text, b.text]..sort();
  return '${namen[0]} ↔ ${namen[1]}';
}

/// Liegen beide Blöcke innerhalb derselben Fläche? Dann ist ihr Abstand
/// Innenraum einer Karte, nicht der Abstand getrennter Blöcke.
bool _gleicheKarte(_Element a, _Element b) {
  for (final k in a.blockVorfahren) {
    if (b.blockVorfahren.contains(k)) return true;
  }
  return false;
}

/// Abstand zweier sich nicht überlappender Rechtecke: nur horizontal
/// versetzt → dx, nur vertikal → dy, diagonal → Ecken-Abstand.
double _abstand(Rect a, Rect b) {
  final dx = math.max(b.left - a.right, a.left - b.right);
  final dy = math.max(b.top - a.bottom, a.top - b.bottom);
  if (dx >= 0 && dy >= 0) return math.sqrt(dx * dx + dy * dy);
  return math.max(dx, dy);
}
