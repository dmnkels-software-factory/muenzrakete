import 'package:flutter/foundation.dart' show FlutterExceptionHandler;
import 'package:flutter/rendering.dart' show RenderImage;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// UI-Prüfkit für die Abnahme der UI-Überholung (Arbeitsauftrag 2).
///
/// Implementiert die harten Layout-Regeln aus der Spezifikation, ohne
/// Annahmen aus dem Anwendungscode zu übernehmen:
///
/// 1. **Sichtbar & nicht verdeckt** – Hit-Test auf die Mitte jedes
///    interaktiven Elements (`hitTestable`, entspricht `tap` ohne
///    „Maybe the widget is actually off-screen“-Befund).
/// 2. **Keine Überlappung** – paarweiser Rect-Intersect-Check der globalen
///    Bounding-Boxes aller interaktiven Elemente.
/// 3. **Touch-Target ≥ 48×48 dp** – Mindestmaß der Spezifikation
///    (Owner-Entscheidung „Variante A“).
/// 4. **Kein Overflow** – fängt `RenderFlex overflowed` und andere
///    Layout-Exceptions während des Pumpens ab.
///
/// Die interaktiven Elemente werden **nicht** über eine feste Liste
/// erfragt, sondern generisch im Widget-Baum gefunden – auch Elemente, an
/// die beim Bauen niemand gedacht hat, werden geprüft.

/// Die Zielauflösungen der UI-Prüfung (logische Pixel, DPR 1): kleinste und
/// größte Zielauflösung, jeweils in Hoch- und Querformat.
const List<({String name, Size groesse})> zielAufloesungen = [
  (name: 'hoch_800x1280', groesse: Size(800, 1280)),
  (name: 'quer_1280x800', groesse: Size(1280, 800)),
  (name: 'hoch_1200x1920', groesse: Size(1200, 1920)),
  (name: 'quer_1920x1200', groesse: Size(1920, 1200)),
];

/// Hart geprüftes Touch-Minimum der Spezifikation (48×48 dp, Variante A).
const double touchMinimum = 48.0;

/// Setzt die logische Zielauflösung des Testgeräts (z. B. 800×1280).
void alsAufloesung(WidgetTester tester, Size logisch) {
  tester.view.physicalSize = logisch;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Simuliert Status- und Navigationsleiste (logische Pixel), damit die
/// SafeArea-Verpflichtung wirklich geprüft wird: Standard-Tablet-Ausstattung
/// des Fire HD 10 (Statusleiste oben, Navigationsleiste unten).
void mitSystemleisten(WidgetTester tester, {double oben = 32, double unten = 48}) {
  tester.view.padding = FakeViewPadding(top: oben, bottom: unten);
  tester.view.viewPadding = FakeViewPadding(top: oben, bottom: unten);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// Fängt Layout-Fehler („RenderFlex overflowed“, „A Renderflex overflowed …“,
/// allgemeine Exceptions) ab, die während des Pumpens gemeldet werden.
/// Am Ende mit [pruefen] gegen leer prüfen – so wird jeder Overflow rot,
/// auch wenn er die Pump-Schleife selbst nicht abbricht.
///
/// Der Wächter reicht jede Meldung zugleich an den bisherigen Handler weiter
/// (`flutter_test` selbst, dasselbe Muster wie `test/ui/helpers/ui_checks.dart`):
/// Scheitert ein `expect` im Testkörper nach dem ersten `await`, meldet der
/// Testrahmen genau über diesen Handler den Fehler an das Test-Binding – ein
/// Handler, der nur sammelt, würde die Meldung verschlucken, und der Test
/// liefe bis zum Timeout (10 Minuten) statt rot zu werden.
class LayoutWaechter {
  LayoutWaechter() {
    _alt = FlutterError.onError;
    FlutterError.onError = (details) {
      _gefunden.add(details.toString());
      _alt?.call(details);
    };
  }

  late final FlutterExceptionHandler? _alt;
  final List<String> _gefunden = <String>[];
  bool _zurueckgesetzt = false;

  /// Alle bisher abgefangenen Fehlermeldungen (vollständig, ungefiltert) –
  /// z. B. um „Unable to load asset“ gesondert auszuweisen.
  List<String> get gefunden => List.unmodifiable(_gefunden);

  /// Beendet das Abfangen (idempotent). Als tearDown registrieren
  /// (`addTearDown(waechter.stoppen)`), damit der originale Handler auch bei
  /// einem vorher gescheiterten expect wiederhergestellt ist – sonst
  /// überdeckt die Binding-Assertion des Test-Frameworks den echten Fehler
  /// und der Lauf hängt sich in sein Timeout.
  void stoppen() {
    if (_zurueckgesetzt) return;
    _zurueckgesetzt = true;
    FlutterError.onError = _alt;
  }

  /// Beendet das Abfangen und meldet jeden aufgetretenen Layout-Fehler.
  void pruefen() {
    stoppen();
    expect(
      _gefunden
          .where((f) => f.contains('overflowed') || f.contains('EXCEPTION'))
          .toList(),
      isEmpty,
      reason:
          'Auf dieser Auflösung darf kein Overflow und keine Layout-Exception '
          'auftreten.',
    );
  }
}

/// Ein im Widget-Baum gefundenes interaktives Element.
class InteraktivElement {
  InteraktivElement({required this.element, required this.name});

  final Element element;
  final String name;

  /// Finder, der genau dieses eine Element findet (Identität).
  Finder get finder =>
      find.byElementPredicate((e) => identical(e, element), description: name);

  RenderBox get _box => element.renderObject! as RenderBox;

  /// Globale Bounding-Box (Rezept aus dem Arbeitsauftrag:
  /// `RenderBox.localToGlobal` + Größe).
  Rect get rect => _box.localToGlobal(Offset.zero) & _box.size;
}

/// Wählt interaktive Widgets aus: alles, was auf Taps/Drücken reagiert und
/// aktiviert ist (deaktivierte Buttons mit `null`-Callback sind keine
/// Touch-Targets).
///
/// `Draggable`/`DragTarget` zählen ebenfalls dazu: Zieh-Objekte und Ablage-
/// Zonen sind die Touch-Targets der Minispiele (Ziehen mit dem Finger).
/// Flutter baut dafür intern weder `GestureDetector` noch `InkWell`
/// (`Draggable` hängt einen eigenen Recognizer über einen `Listener` auf),
/// deshalb müssen sie hier ausdrücklich erkannt werden – sonst würden sie
/// der 48-dp- und Überlappungsprüfung durch die Maschen gehen.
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

String _nameFuer(Widget w) {
  final schluessel = w.key;
  if (schluessel != null) {
    return '${w.runtimeType} ${schluessel.toString()}';
  }
  return w.runtimeType.toString();
}

/// Ist [knoten] ein Nachfahre von [vorfahre] im Element-Baum?
bool _istNachfahreVon(Element knoten, Element vorfahre) {
  var gefunden = false;
  knoten.visitAncestorElements((element) {
    if (identical(element, vorfahre)) {
      gefunden = true;
      return false; // Suche beenden.
    }
    return true;
  });
  return gefunden;
}

/// Decken sich zwei Rechtecke fast vollständig (≥ 98 % des kleineren)?
bool _fastIdentisch(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  if (schnitt.isEmpty) return false;
  final kleinereFlaeche =
      a.width * a.height <= b.width * b.height ? a : b;
  return schnitt.width * schnitt.height >=
      0.98 * kleinereFlaeche.width * kleinereFlaeche.height;
}

/// Findet ALLE interaktiven Touch-Targets des aktuellen Screens (offstage
/// Elemente werden übersprungen – nur das zählt für das Kind).
///
/// Mit [bereich] lässt sich die Suche auf einen Teilbaum begrenzen – nötig
/// für modale Overlays (Belohnung, Level-Feier): Sie blockieren den Screen
/// darunter per `AbsorbPointer`, dessen Elemente bleiben im Baum, sind aber
/// keine Touch-Targets mehr. Geprüft wird dann der erreichbare Bereich des
/// Overlays; separat wird bestätigt, dass das Darunterliegende gesperrt ist.
///
/// Ein Touch-Target besteht in Flutter oft aus einem gestapelten
/// Implementierungs-Inneren (z. B. baut `IconButton` intern ein `InkWell`,
/// das wiederum ein `GestureDetector` baut) – alle mit demselben Rechteck
/// und demselben Tipp-Ziel. Solche Ketten zählen als EIN Target: Nur das
/// äußerste Element bleibt in der Liste. Ein interaktives Element, das mit
/// einem *abweichenden* Rechteck in einem anderen liegt, bleibt dagegen
/// erhalten und fällt später im Überlappungs-Check auf.
List<InteraktivElement> sammleInteraktive(
  WidgetTester tester, {
  Finder? bereich,
}) {
  final suchraum = bereich == null
      ? find.byWidgetPredicate(_istInteraktiv)
      : find.descendant(
          of: bereich,
          matching: find.byWidgetPredicate(_istInteraktiv),
        );
  final alle = <InteraktivElement>[];
  for (final element in suchraum.evaluate()) {
    alle.add(
      InteraktivElement(element: element, name: _nameFuer(element.widget)),
    );
  }

  final ziele = <InteraktivElement>[];
  for (final element in alle) {
    final nurImplementation = alle.any((anderes) =>
        !identical(anderes, element) &&
        _istNachfahreVon(element.element, anderes.element) &&
        _fastIdentisch(element.rect, anderes.rect));
    if (!nurImplementation) ziele.add(element);
  }
  return ziele;
}

/// Prüft die Bedienbarkeitsregeln der Spezifikation für alle gefundenen
/// interaktiven Elemente:
///
/// - sichtbar (Box vollständig auf dem Screen),
/// - nicht verdeckt (Mittelpunkt treffbar, `tap` träfe das Element),
/// - Touch-Target ≥ [touchMinimum] in Breite und Höhe.
///
/// [ausnahmen] dokumentiert benannte Abweichungen vom 48-dp-Minimum
/// (Schlüssel → Grund); Standard ist: keine.
void pruefeBedienbarkeit(
  WidgetTester tester, {
  Map<String, String> ausnahmen = const {},
  Finder? bereich,
}) {
  final logisch =
      tester.view.physicalSize / tester.view.devicePixelRatio;
  final elemente = sammleInteraktive(tester, bereich: bereich);
  expect(elemente, isNotEmpty,
      reason: 'Es müssen interaktive Elemente gefunden werden.');

  for (final element in elemente) {
    final box = element.rect;

    // Sichtbar: die ganze Box liegt auf dem Screen.
    expect(
      box.left >= -0.5 &&
          box.top >= -0.5 &&
          box.right <= logisch.width + 0.5 &&
          box.bottom <= logisch.height + 0.5,
      isTrue,
      reason: '${element.name} ragt über den Screen hinaus: $box '
          '(Screen: $logisch).',
    );

    // Nicht verdeckt: Treffer-Test auf die Mitte muss das Element liefern.
    expect(
      element.finder.hitTestable(),
      findsOneWidget,
      reason: '${element.name} ist an seiner Mitte verdeckt oder außerhalb '
          'des Screens – ein Tap träfe es nicht.',
    );

    // Touch-Target-Minimum, sofern nicht als Ausnahme dokumentiert.
    final dokumentierteAusnahme = ausnahmen[element.name];
    if (dokumentierteAusnahme == null) {
      expect(
        box.width,
        greaterThanOrEqualTo(touchMinimum),
        reason: '${element.name} ist nur ${box.width} dp breit – Minimum '
            '$touchMinimum dp.',
      );
      expect(
        box.height,
        greaterThanOrEqualTo(touchMinimum),
        reason: '${element.name} ist nur ${box.height} dp hoch – Minimum '
            '$touchMinimum dp.',
      );
    }
  }
}

/// Paarweiser Rect-Intersect-Check: Keine zwei interaktiven Elemente dürfen
/// sich überschneiden (Kantenberührung mit ≤ 0,5 dp Toleranz ist erlaubt).
void pruefeKeineUeberlappung(WidgetTester tester, {Finder? bereich}) {
  final elemente = sammleInteraktive(tester, bereich: bereich);
  for (var i = 0; i < elemente.length; i++) {
    for (var j = i + 1; j < elemente.length; j++) {
      final a = elemente[i].rect;
      final b = elemente[j].rect;
      final schnitt = a.intersect(b);
      final ueberlappend =
          !schnitt.isEmpty && schnitt.width > 0.5 && schnitt.height > 0.5;
      expect(
        ueberlappend,
        isFalse,
        reason: '${elemente[i].name} und ${elemente[j].name} überlappen sich: '
            '$schnitt.',
      );
    }
  }
}

/// SafeArea-Prüfung: Kein interaktives Element darf in den von Status- und
/// Navigationsleiste belegten Streifen liegen (nach [mitSystemleisten]).
void pruefeSafeAreaEingehalten(WidgetTester tester, {Finder? bereich}) {
  final logisch =
      tester.view.physicalSize / tester.view.devicePixelRatio;
  final padding = tester.view.padding;
  final unsicher = <String, Rect>{
    'Statusleiste (oben)': Offset.zero & Size(logisch.width, padding.top),
    'Navigationsleiste (unten)': Offset(0, logisch.height - padding.bottom) &
        Size(logisch.width, padding.bottom),
    'linker Rand': Offset.zero & Size(padding.left, logisch.height),
    'rechter Rand':
        Offset(logisch.width - padding.right, 0) &
            Size(padding.right, logisch.height),
  };

  for (final element in sammleInteraktive(tester, bereich: bereich)) {
    final box = element.rect;
    for (final eintrag in unsicher.entries) {
      final streifen = eintrag.value;
      if (streifen.isEmpty) continue;
      final schnitt = box.intersect(streifen);
      final drin = !schnitt.isEmpty && schnitt.width > 0.5 && schnitt.height > 0.5;
      expect(
        drin,
        isFalse,
        reason: '${element.name} liegt in der ${eintrag.key}: $box ∩ '
            '$streifen = $schnitt – SafeArea wird nicht beachtet.',
      );
    }
  }
}

/// Pumpt nach dem Aufbau auf eine feste Animationsphase, damit Golden-Vergleiche
/// deterministisch sind (Entry-Animationen ≤ 300 ms, nur transform/opacity).
///
/// Die PNG-Grafiken der App (`Image.asset`: Münzen, Scheine, Waren, Charakter-
/// Ebenen, Kosmo, Orte) dekodiert der Test-Runner außerhalb der Fake-Async-Uhr
/// – `pumpAndSettle` wartet darauf nicht. Deshalb werden alle im Baum hängenden
/// Bilder einmal im echten Event-Loop aufgelöst (`runAsync` + `precacheImage`)
/// und die Frames danach neu gepumpt (dasselbe Muster wie
/// `test/ui/helpers/ui_checks.dart`); sonst zeigten die Goldens leere
/// Bildflächen statt der gebündelten Grafiken. Fehlt eine Grafik, meldet
/// `precacheImage` den Fehler („Unable to load asset“) über `FlutterError` –
/// der [LayoutWaechter] des Tests macht ihn rot.
Future<void> pumpeFuerGolden(WidgetTester tester) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await loeseBilderAuf(tester);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Löst jedes aktuell gebaute, nicht offstage `Image` und jedes
/// Dekorationsbild (`BoxDecoration.image`: Weltraum-Hintergrund, Podest,
/// Konfetti – seit PR #45 Assets statt `CustomPainter`) im echten Event-Loop
/// auf – analog zu `test/ui/helpers/ui_checks.dart`. Ohne die Dekorations-
/// bilder fehlte in den Abnahme-Goldens der Weltraum-Hintergrund.
Future<void> loeseBilderAuf(WidgetTester tester) async {
  final bilder = sichtbareBilder(tester);
  final deko = sichtbareDekorationsbilder(tester);
  if (bilder.isEmpty && deko.isEmpty) return;
  await tester.runAsync(() async {
    for (final element in bilder) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
    for (final element in deko) {
      final box = element.widget as DecoratedBox;
      await precacheImage((box.decoration as BoxDecoration).image!.image, element);
    }
  });
  // Dekorationsbilder melden ihren Abschluss nur über `markNeedsPaint`; dafür
  // wird ein Frame angefordert und gepumpt, damit die Goldens sie wirklich
  // zeigen.
  tester.binding.scheduleFrame();
  await tester.pump();
}

/// Alle aktuell gebauten `DecoratedBox`-Elemente mit `BoxDecoration.image`
/// (nicht offstage), z. B. der Weltraum-Hintergrund.
List<Element> sichtbareDekorationsbilder(WidgetTester tester) => find
    .byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).image != null,
    )
    .evaluate()
    .toList();

/// Alle aktuell gebauten `Image`-Elemente, die nicht offstage sind (der
/// Standard-Finder überspringt Offstage-Elemente, z. B. verdeckte Routen).
List<Element> sichtbareBilder(WidgetTester tester) =>
    find.byType(Image).evaluate().toList();

/// Asset-Pfad, den das `Image`-Element [element] anzeigt (`AssetImage`);
/// andere Bildquellen melden ihren Typ.
///
/// Große Grafiken (Charakter-Ebenen, Weltraum-Hintergrund) liegen seit AP9
/// als `ResizeImage` um ihr `AssetImage` (dekodiert in Anzeigegröße, AK18) –
/// der Pfad ist weiter der der Datei unter der Größenangabe.
String assetPfadVon(Element element) {
  var image = (element.widget as Image).image;
  while (image is ResizeImage) {
    image = image.imageProvider;
  }
  return image is AssetImage ? image.assetName : image.runtimeType.toString();
}

/// Hat das `Image`-Element [element] schon ein dekodiertes Bild
/// (`RenderImage.image` des darunter liegenden `RawImage`)? Ohne das bleibt
/// die Fläche auf dem Bildschirm leer.
bool bildGeladen(Element element) {
  Element? roh;
  void suche(Element e) {
    e.visitChildren((c) {
      if (c.widget is RawImage) {
        roh = c;
      } else {
        suche(c);
      }
    });
  }

  suche(element);
  return roh != null && (roh!.renderObject as RenderImage).image != null;
}
