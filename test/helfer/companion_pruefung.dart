/// Prüfhelfer „Kosmo überlappt interaktive Elemente“ (Issue #44, AP1/AP2).
///
/// Die Kosmo-Fläche ([Key] `companion_flaeche`) ist seit AP1/AP2 fester Teil
/// des Layouts der Orte und Minispiele – Szene, Spielfeld und
/// Aktions-Widgets liegen ausschließlich außerhalb. Diese Helfer prüfen das
/// für einen gebauten Screen nach Ende aller Animationen:
///
/// 1. **Blase bleibt in der Fläche** – Rechteck der Sprechblase und der
///    Kosmo-Figur liegen vollständig im Rechteck der Kosmo-Fläche.
/// 2. **Keine Überlappung** – die Kosmo-Fläche schneidet kein vollständig
///    sichtbares interaktives Element (`Rect`-Schnitt, mehr als 0,5 dp in
///    beide Richtungen; Kante an Kante zählt nicht).
/// 3. **Jeder Tipp trifft** – der Hit-Test in der Mitte jedes interaktiven
///    Elements enthält dessen Render-Objekt und kein Render-Objekt der
///    Kosmo-Fläche.
/// 4. **Touch-Ziele** – jedes interaktive Element ist mindestens
///    [AppTouch.min] groß.
/// 5. **Kein Overflow** – `tester.takeException()` ist `null`.
///
/// Die vier Viewports ([companionViewports]) entsprechen der Spezifikation:
/// 800×1280 px bei DPR 1,0 und 1920×1200 px bei DPR 1,5 (Fire HD 10 /
/// Lenovo Tab M10 Plus), je Hoch- und Querformat. Der mehrzeilige Text
/// ([mehrzeiligerKosmoText], 300 Zeichen) wird über den Test-Hook
/// [CompanionTextOverride] gesetzt – er erreicht in jeder Layoutvariante die
/// Zeilengrenze.
///
/// „Interaktiv“ ist alles, was auf Tipp oder Ziehen reagiert (wie der
/// Screen-Prüfer): Buttons, InkWells, GestureDetectors, Draggables,
/// DragTargets. Der Tipp auf die Sprechblase selbst (Vorlesen wiederholen)
/// liegt in der Kosmo-Fläche und wird nicht gegen sie geprüft.
library;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion_text_override.dart';

import '../ui/helpers/spiel_oeffnen.dart' show erstenCharakterErstellen;
import 'symbol_finder.dart' show bildOhneSymbol;

/// Ein Viewport der Kosmo-Prüfung: physische Pixel, Device-Pixel-Ratio.
class CompanionViewport {
  const CompanionViewport(this.name, this.physisch, this.dpr);

  /// Format `<format>_<breite>x<hoehe>` der physischen Pixel.
  final String name;

  /// Physische Größe in Pixeln.
  final Size physisch;

  /// Device-Pixel-Ratio des Geräts.
  final double dpr;

  /// Logische Größe in dp.
  Size get logisch => physisch / dpr;

  @override
  String toString() =>
      '$name (${logisch.width.toInt()}×'
      '${logisch.height.toInt()} dp)';
}

/// Die vier Viewports der Kosmo-Prüfung (Spezifikation, Annahme 3).
const List<CompanionViewport> companionViewports = [
  viewportHochKlein,
  viewportQuerKlein,
  viewportHochGross,
  viewportQuerGross,
];

/// Hochformat, 800×1280 px bei DPR 1,0.
const CompanionViewport viewportHochKlein = CompanionViewport(
  'hoch_800x1280',
  Size(800, 1280),
  1.0,
);

/// Querformat, 1280×800 px bei DPR 1,0.
const CompanionViewport viewportQuerKlein = CompanionViewport(
  'quer_1280x800',
  Size(1280, 800),
  1.0,
);

/// Hochformat, 1200×1920 px bei DPR 1,5.
const CompanionViewport viewportHochGross = CompanionViewport(
  'hoch_1200x1920',
  Size(1200, 1920),
  1.5,
);

/// Querformat, 1920×1200 px bei DPR 1,5 – die Zielgeräte im Querformat.
const CompanionViewport viewportQuerGross = CompanionViewport(
  'quer_1920x1200',
  Size(1920, 1200),
  1.5,
);

/// Viewport der Bildschirmfoto-Tests (Fotos nach `build/abnahme-bilder/`)
/// im normalen Testlauf (Issue „Testsuite verschlanken“, AP1): das Zielgerät
/// im Querformat (1920×1200 px). Je Screen bleibt genau ein ungetaggtes
/// Foto, in genau diesem einen Viewport.
const CompanionViewport fotoViewportNormal = viewportQuerGross;

/// Die weiteren Viewports der Bildschirmfoto-Tests: Ihre Tests tragen das
/// Tag `langsam` (deklariert in `dart_test.yaml`), liegen unter
/// `test/langsam/` und laufen nur vor dem Release
/// (`flutter test --tags langsam`). Zusammen mit [fotoViewportNormal] sind
/// es alle [companionViewports].
const List<CompanionViewport> fotoViewportsLangsam = [
  viewportHochKlein,
  viewportQuerKlein,
  viewportHochGross,
];

/// Mehrzeiliger Kosmo-Text für die Prüfung: 300 Zeichen, damit jede
/// Layoutvariante ihre Zeilengrenze erreicht und die Blase kürzen muss.
const String mehrzeiligerKosmoText =
    'Hallo! Ich bin Kosmo, deine Rakete. Hier in der Geldstadt wohnen die '
    'Münzen und Scheine, und du kannst ganz viel lernen: Zieh jedes '
    'Geldstück in die Kiste mit der gleichen Zahl, lege es später ins Regal '
    'und achte immer auf den Wert. Wenn du etwas nicht weißt, tippe mich '
    'einfach an, dann sage ich es dir noch einmal – versprochen!';

/// Setzt den [viewport] als Gerätegröße (physische Pixel und DPR).
void companionViewportSetzen(WidgetTester tester, CompanionViewport viewport) {
  tester.view.physicalSize = viewport.physisch;
  tester.view.devicePixelRatio = viewport.dpr;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Umschalter für den Kosmo-Text im laufenden Test: Wrapt die App in
/// [CompanionTextOverride]; [setzen] ändert den Text (auch nach dem
/// Öffnen eines Screens), `null` schaltet den Hook aus. Die App wird beim
/// Umschalten nicht neu gebaut – nur der Companion baut neu.
class KosmoTextSchalter extends StatefulWidget {
  const KosmoTextSchalter({super.key, required this.child, this.text});

  /// Die App (oder ein Screen) unter dem Hook.
  final Widget child;

  /// Anfangstext; `null` → Hook zunächst aus.
  final String? text;

  static KosmoTextSchalterState of(BuildContext context) =>
      context.findAncestorStateOfType<KosmoTextSchalterState>()!;

  @override
  State<KosmoTextSchalter> createState() => KosmoTextSchalterState();
}

class KosmoTextSchalterState extends State<KosmoTextSchalter> {
  String? _text;

  @override
  void initState() {
    super.initState();
    _text = widget.text;
  }

  /// Setzt den angezeigten Kosmo-Text (`null` → Hook aus).
  void setzen(String? text) => setState(() => _text = text);

  @override
  Widget build(BuildContext context) =>
      CompanionTextOverride(text: _text, child: widget.child);
}

/// Hülle mit festem Kosmo-Text (ohne Umschalten im Lauf); `null` → Hook aus.
Widget mitKosmoText(Widget kind, String? text) =>
    CompanionTextOverride(text: text, child: kind);

/// Startet die App mit Fakes und zeigt [text] (Standard: der mehrzeilige
/// Text) in jeder Kosmo-Blase. [sprache] kann mitgegeben werden, um die
/// Vorlese-Aufrufe des Tests zu zählen.
Future<void> appMitKosmoTextStarten(
  WidgetTester tester, {
  String? text = mehrzeiligerKosmoText,
  SpeechService? sprache,
}) async {
  await tester.pumpWidget(
    mitKosmoText(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: sprache ?? FakeSpeechService(),
        persistenz: InMemoryPersistence(),
      ),
      text,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Öffnet den Ort [ortId] über seine Kachel in der Spielwelt – mit
/// mehrzeiligem Kosmo-Text in seiner Blase.
Future<void> ortMitKosmoTextOeffnen(
  WidgetTester tester,
  String ortId, {
  String? text = mehrzeiligerKosmoText,
  SpeechService? sprache,
}) async {
  await appMitKosmoTextStarten(tester, text: text, sprache: sprache);
  await erstenCharakterErstellen(tester);
  await tester.tap(find.byKey(Key('ort_karte_$ortId')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(Key('ort_screen_$ortId')),
    findsOneWidget,
    reason: 'Die Kachel muss den Ort „$ortId“ öffnen.',
  );
}

/// Öffnet das Minispiel über den echten Ablauf – App starten, Charakter
/// erstellen, Kachel des Orts, Auswahl-Karte – mit mehrzeiligem Kosmo-Text
/// in jeder Blase (Ort und Minispiel). [sprache] zählt die Vorlese-Aufrufe.
Future<void> minigameMitKosmoTextOeffnen(
  WidgetTester tester, {
  required Key ortKartenKey,
  required Key spielKartenKey,
  required Key spielScreenKey,
  String? text = mehrzeiligerKosmoText,
  SpeechService? sprache,
}) async {
  await appMitKosmoTextStarten(tester, text: text, sprache: sprache);
  await erstenCharakterErstellen(tester);
  await tester.tap(find.byKey(ortKartenKey));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(spielKartenKey));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(spielScreenKey),
    findsOneWidget,
    reason: 'Die Auswahl-Karte muss das Minispiel öffnen.',
  );
}

/// Wählt interaktive Widgets aus (wie der Screen-Prüfer): alles, was auf
/// Tipp oder Ziehen reagiert und aktiviert ist.
bool istInteraktiv(Widget w) {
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

/// Name eines interaktiven Elements für Befunde: eigener Key, sonst der
/// nächste App-Key über ihm, sonst der Typ.
String nameVon(Element element) {
  String? schluessel(Key? key) => key is ValueKey<String> ? key.value : null;
  final eigener = schluessel(element.widget.key);
  if (eigener != null) return eigener;
  String? geerbt;
  element.visitAncestorElements((a) {
    final k = schluessel(a.widget.key);
    if (k != null) {
      geerbt = k;
      return false;
    }
    return true;
  });
  return geerbt ?? element.widget.runtimeType.toString();
}

/// Schneiden sich zwei Rechtecke sichtbar (mehr als 0,5 dp in beide
/// Richtungen)? Kante an Kante (Berührung) zählt nicht als Überlappung.
bool ueberlappenSichtbar(Rect a, Rect b) {
  if (!a.overlaps(b)) return false;
  final schnitt = a.intersect(b);
  return !schnitt.isEmpty && schnitt.width > 0.5 && schnitt.height > 0.5;
}

/// Rechteck vollständig in einem anderen (0,5 dp Toleranz)?
bool liegtIn(Rect inner, Rect outer) =>
    inner.left >= outer.left - 0.5 &&
    inner.right <= outer.right + 0.5 &&
    inner.top >= outer.top - 0.5 &&
    inner.bottom <= outer.bottom + 0.5;

/// Finder der Kosmo-Fläche: `companion_flaeche` (reservierte Fläche der
/// Orte und Minispiele); Screens ohne sie (Bank mit eigenem Rahmen) fallen auf die
/// Kosmo-Leiste `companion` zurück – auch dort darf Kosmo nichts verdecken.
Finder kosmoFlaecheFinder() {
  final flaeche = find.byKey(const Key('companion_flaeche'));
  if (flaeche.evaluate().isNotEmpty) return flaeche;
  return find.byKey(const Key('companion'));
}

/// Befunde der Kosmo-Prüfung für den aktuell gebauten Screen – leer, wenn
/// Kosmo nichts verdeckt und alles antippbar ist. Muss nach `pumpAndSettle`
/// aufgerufen werden.
///
/// [spielfeld] (Minispiele): Rechteck eines Spielfeld-Widgets, das nicht
/// leer sein darf.
List<String> companionBefunde(WidgetTester tester, {Finder? spielfeld}) {
  final befunde = <String>[];
  final bildschirm =
      Offset.zero &
      Size(
        tester.view.physicalSize.width / tester.view.devicePixelRatio,
        tester.view.physicalSize.height / tester.view.devicePixelRatio,
      );

  final flaecheFinder = kosmoFlaecheFinder();
  if (flaecheFinder.evaluate().length != 1) {
    return [
      'Kosmo-Fläche (${flaecheFinder.evaluate().length}×) ist nicht '
          'eindeutig.',
    ];
  }
  final flaeche = tester.getRect(flaecheFinder);
  // Render-Objekte der Kosmo-Fläche (für den Hit-Test-Pfad).
  final kosmoRenderObjects = <RenderObject>{};
  void sammeln(RenderObject? ro) {
    if (ro == null) return;
    kosmoRenderObjects.add(ro);
    ro.visitChildren(sammeln);
  }

  sammeln(flaecheFinder.evaluate().single.renderObject);

  // 1. Blase und Figur bleiben in der Fläche.
  final leiste = find.byKey(const Key('companion'));
  if (leiste.evaluate().isNotEmpty) {
    final figur = find.descendant(of: leiste, matching: bildOhneSymbol());
    final blase = find.byKey(const Key('companion_sprechblase'));
    if (figur.evaluate().isNotEmpty &&
        !liegtIn(tester.getRect(figur), flaeche)) {
      befunde.add(
        'Die Kosmo-Figur ragt aus ihrer Fläche: '
        '${tester.getRect(figur)} außerhalb $flaeche.',
      );
    }
    if (blase.evaluate().isNotEmpty &&
        !liegtIn(tester.getRect(blase), flaeche)) {
      befunde.add(
        'Die Sprechblase ragt aus der Kosmo-Fläche (mehrzeiliger '
        'Text): ${tester.getRect(blase)} außerhalb $flaeche.',
      );
    }
  }

  // Interaktive Elemente außerhalb der Kosmo-Fläche.
  for (final element in find.byWidgetPredicate(istInteraktiv).evaluate()) {
    if (kosmoRenderObjects.contains(element.renderObject)) continue;
    final name = nameVon(element);
    final ro = element.renderObject;
    if (ro is! RenderBox || !ro.hasSize) {
      befunde.add('$name hat keine Größe (Render-Objekt $ro).');
      continue;
    }
    final rect = ro.localToGlobal(Offset.zero) & ro.size;
    // 4. Touch-Ziel.
    if (ro.size.width < AppTouch.min - 0.5 ||
        ro.size.height < AppTouch.min - 0.5) {
      befunde.add(
        '$name ist nur ${ro.size.width.toStringAsFixed(1)}×'
        '${ro.size.height.toStringAsFixed(1)} dp groß (Minimum '
        '${AppTouch.min.toStringAsFixed(0)} dp).',
      );
    }
    // 2. Keine Überlappung mit der Kosmo-Fläche (vollständig sichtbare).
    if (liegtIn(rect, bildschirm) && ueberlappenSichtbar(rect, flaeche)) {
      befunde.add(
        '$name überlappt die Kosmo-Fläche: $rect ∩ $flaeche = '
        '${rect.intersect(flaeche)}.',
      );
    }
    // 3. Hit-Test in der Mitte trifft das Element, nicht Kosmo.
    final mitte = rect.center;
    final resultat = HitTestResult();
    tester.binding.hitTestInView(resultat, mitte, tester.view.viewId);
    final ziele = resultat.path.map((e) => e.target).toSet();
    if (!ziele.contains(ro)) {
      befunde.add(
        'Der Tipp auf die Mitte von $name trifft es nicht '
        '(verdeckt oder außerhalb).',
      );
    }
    if (ziele.any(kosmoRenderObjects.contains)) {
      befunde.add(
        'Der Tipp auf die Mitte von $name geht durch Kosmo: der '
        'Trefferpfad enthält die Kosmo-Fläche.',
      );
    }
  }

  // 5. Kein Overflow.
  final ausnahme = tester.takeException();
  if (ausnahme != null) {
    befunde.add('Layout-Fehler während des Aufbaus: $ausnahme');
  }

  // Spielfeld (Minispiele): nicht leer.
  if (spielfeld != null) {
    final felder = spielfeld.evaluate();
    if (felder.isEmpty) {
      befunde.add('Das Spielfeld fehlt.');
    } else {
      final rect = tester.getRect(spielfeld);
      if (rect.width < AppTouch.min || rect.height < AppTouch.min) {
        befunde.add(
          'Das Spielfeld ist nur ${rect.width.toStringAsFixed(1)}×'
          '${rect.height.toStringAsFixed(1)} dp groß.',
        );
      }
    }
  }
  return befunde;
}

/// Prüft [companionBefunde] und lässt den Test bei Befunden scheitern.
void pruefeCompanionFrei(
  WidgetTester tester, {
  required String wo,
  Finder? spielfeld,
}) {
  final befunde = companionBefunde(tester, spielfeld: spielfeld);
  expect(
    befunde,
    isEmpty,
    reason:
        '$wo: Kosmo und Sprechblase dürfen kein interaktives Element '
        'verdecken, jeder Tipp muss treffen, nichts unter '
        '${AppTouch.min.toStringAsFixed(0)} dp, kein Overflow. Befunde:\n'
        '${befunde.map((b) => '  - $b').join('\n')}',
  );
}
