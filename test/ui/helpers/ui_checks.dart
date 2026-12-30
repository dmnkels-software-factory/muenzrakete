import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion_flaeche.dart';

import '../../helfer/companion_pruefung.dart' show liegtIn;
import '../../helfer/pruefgroessen.dart';
import '../../helfer/symbol_finder.dart' show bildOhneSymbol;

/// Wiederverwendbare UI-Qualitäts-Prüfungen (UI-Überholung, Arbeitsauftrag 2).
///
/// Diese Helfer implementieren die harten Layout-Regeln aus dem Entwurf und
/// werden von den Screen-Tests (zuerst Spielwelt, dann Orte/Minispiele/…)
/// gemeinsam genutzt:
///
/// 1. **Sichtbar & nicht verdeckt** – [pruefeTreffer]: Der Mittelpunkt des
///    interaktiven Elements muss hit-testbar sein (`hitTestable` entspricht
///    `tap` ohne „Maybe the widget is actually off-screen“-Befund).
/// 2. **Keine Überlappung** – [pruefeKeineUeberlappung]: paarweiser
///    Rect-Intersect-Check der globalen Bounding-Boxes.
/// 3. **Touch-Target ≥ 48×48 dp** – [pruefeTouchZiele], Mindestmaß aus
///    [AppTouch.min]; Ausnahmen werden als Karte je Element dokumentiert.
/// 4. **Kein Overflow** – [LayoutWaechter]: fängt `RenderFlex overflowed`
///    und andere Layout-Fehler während des Pumpens ab.
///
/// Die Tests stellen die Zielauflösungen mit [alsAufloesung] ein (logische
/// Pixel, DPR 1): 1280×800 und 1920×1200, beide im Querformat – die App
/// läuft fest im Querformat (Issue „Spielstand sicher speichern, …“, AP7).

/// Setzt die logische Zielauflösung des Testgeräts (z. B. 1280×800).
void alsAufloesung(WidgetTester tester, Size logisch) {
  tester.view.physicalSize = logisch;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Die beiden Ziel-Varianten der UI-Prüfung: kleinste und größte
/// Zielauflösung, beide im Querformat. Zentral gepflegt in
/// `test/helfer/pruefgroessen.dart` (UI-Überholung 2, Teil 2 – AP1), damit der
/// Screen-Prüfer und die Screen-Tests dieselben Größen verwenden.
final List<({String name, Size groesse})> zielAufloesungen = [
  for (final pruefgroesse in pruefgroessen)
    (name: pruefgroesse.name, groesse: pruefgroesse.groesse),
];

/// Fängt Layout-Fehler („RenderFlex overflowed“, Text-Overflow, …) ab, die
/// während des Pumpens gemeldet werden. Am Ende des Tests mit [pruefen]
/// gegen eine leere Liste prüfen – so wird jeder Overflow rot, auch wenn er
/// die Pump-Schleife selbst nicht abbricht.
///
/// Der Wächter reicht jede Meldung zugleich an den bisherigen Handler weiter
/// (`flutter_test` selbst): Scheitert ein `expect` im Testkörper, meldet der
/// Testrahmen genau über diesen Handler den Fehler an das Test-Binding – ein
/// Handler, der nur sammelt, würde die Meldung verschlucken, und der Test
/// liefe bis zum Timeout (10 Minuten) statt rot zu werden. Mit der Kette
/// scheitert der Test sofort und mit seiner richtigen Meldung; [pruefen]
/// meldet zusätzlich jeden gesehenen Layout-Fehler.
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

  /// Alle bisher abgefangenen Fehlermeldungen (vollständig, ungefiltert).
  List<String> get gefunden => List.unmodifiable(_gefunden);

  /// Beendet das Abfangen (idempotent). Als tearDown registriert
  /// (`addTearDown(waechter.stoppen)`), damit der originale Handler auch bei
  /// einem vorher gescheiterten expect wiederhergestellt ist – sonst
  /// überdeckt die Binding-Assertion des Test-Frameworks den echten Fehler.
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
      reason: 'Auf dieser Auflösung darf kein Overflow auftreten.',
    );
  }
}

/// Globale Bounding-Box eines Widgets (Rezept aus dem Arbeitsauftrag:
/// `RenderBox.localToGlobal` + Größe). Beide Ecken durch den Render-Baum
/// gerechnet – seit dem Issue „Planeten ohne sichtbare Namen …“ wird die
/// Planeten-Reihe im kompakten Phone-Querformat als Ganzes verkleinert
/// (`FittedBox`); die Layout-Größe unverändert an den transformierten
/// Ursprung gesetzt, hätte dort eine Überlappung mit den Kacheln gemeldet,
/// die auf dem Bildschirm nicht existiert.
Rect globaleBox(WidgetTester tester, Finder finder) {
  final box = tester.renderObject<RenderBox>(finder);
  return Rect.fromPoints(
    box.localToGlobal(Offset.zero),
    box.localToGlobal(box.size.bottomRight(Offset.zero)),
  );
}

/// Anzahl Zeilen eines gelegten Absatzes: bestimmt über die Cursor-Y-Position
/// je Zeichen (wie im Screen-Prüfer) – weicht sie vom Vorgänger ab, beginnt
/// eine neue Zeile. `RenderParagraph` hat keine öffentlichen Zeilen-Metriken.
int zeilenVon(RenderParagraph ro) {
  if (ro.text.toPlainText(includeSemanticsLabels: false).isEmpty) return 0;
  return zeilenAnfaenge(ro).length + 1;
}

/// Offsets, an denen ab der zweiten Zeile jede Zeile beginnt (0-basiert im
/// Klartext des Absatzes): weicht die Cursor-Y-Position eines Zeichens vom
/// Vorgänger ab, beginnt zwischen den beiden Zeichen eine neue Zeile – der
/// Umbruch liegt damit hinter dem Zeichen an `offset - 1`. Leer (eine Zeile),
/// wenn der Text nicht umbricht.
List<int> zeilenAnfaenge(RenderParagraph ro) {
  final text = ro.text.toPlainText(includeSemanticsLabels: false);
  final anfaenge = <int>[];
  double? letzteY;
  for (var i = 0; i < text.length; i++) {
    final y = ro.getOffsetForCaret(TextPosition(offset: i), Rect.zero).dy;
    if (letzteY != null && (y - letzteY).abs() > 0.5) anfaenge.add(i);
    letzteY = y;
  }
  return anfaenge;
}

/// Prüft die Kosmo-Leiste auf volle Breite (UI-Überholung 2, Teil 2 – AP3,
/// Kriterium 13): Die Sprechblase beginnt direkt rechts neben der Kosmo-Figur
/// und füllt die Breite bis zum rechten Rand ([randRechts]) – oder, wenn
/// [rechtsDaneben] ein Element rechts neben der Leiste findet (Bild-Demo,
/// Spiel-Knopf), bis zu diesem minus [abstandRechts]. Der Hinweis [text]
/// steht in einer Zeile, wenn er in die Blase passt, und bricht sonst nur an
/// Wortgrenzen um (Kriterium 2), nie abgeschnitten (Kriterium 3). Die Blase
/// ist mindestens so hoch wie Kosmo – die Leiste behält ihre Höhe, egal wie
/// lang der Hinweis ist.
void pruefeKosmoLeiste(
  WidgetTester tester, {
  required String text,
  required double randRechts,
  Finder? rechtsDaneben,
  double abstandRechts = 0,
}) {
  final leiste = find.byKey(const Key('companion'));
  final blase = find.byKey(const Key('companion_sprechblase'));
  expect(leiste, findsOneWidget, reason: 'Die Kosmo-Leiste muss da sein.');
  expect(blase, findsOneWidget, reason: 'Die Sprechblase muss da sein.');
  final kosmo = tester.getRect(
    find.descendant(of: leiste, matching: bildOhneSymbol()),
  );
  final blasenRect = tester.getRect(blase);
  expect(
    blasenRect.left,
    closeTo(kosmo.right + AppSpacing.s4, 0.5),
    reason: 'Die Blase beginnt direkt rechts neben Kosmo.',
  );
  final erwartetRechts = rechtsDaneben == null
      ? randRechts
      : tester.getRect(rechtsDaneben).left - abstandRechts;
  expect(
    blasenRect.right,
    closeTo(erwartetRechts, 0.5),
    reason:
        'Die Blase füllt die Breite neben Kosmo bis zum Element rechts '
        'daneben bzw. zum Rand (keine feste Obergrenze von 460 dp mehr).',
  );
  expect(
    blasenRect.width,
    greaterThan(460),
    reason:
        'Die Blase ist breiter als die alte Obergrenze (460 dp): Sie '
        'nutzt die verfügbare Breite.',
  );
  expect(
    blasenRect.height,
    greaterThanOrEqualTo(kosmo.height - 0.5),
    reason:
        'Die Blase ist mindestens so hoch wie Kosmo – die Leiste springt '
        'nicht, wenn Kosmo einen anderen Hinweis sagt.',
  );
  expect(blasenRect.overlaps(kosmo), isFalse);

  // Der Hinweis: eine Zeile, wenn er passt; sonst Umbrüche nur an Wortgrenzen.
  final textFinder = find.byKey(const Key('companion_text'));
  final absatz = tester.renderObject<RenderParagraph>(
    find.descendant(of: textFinder, matching: find.byType(RichText)),
  );
  expect(
    absatz.didExceedMaxLines,
    isFalse,
    reason: 'Der Hinweis ist nicht abgeschnitten.',
  );
  final anfaenge = zeilenAnfaenge(absatz);
  for (final stelle in anfaenge) {
    final von = math.max(0, stelle - 8);
    final bis = math.min(text.length, stelle + 8);
    expect(
      text[stelle - 1],
      ' ',
      reason:
          'Umbruch nur an einer Wortgrenze, nie mitten im Wort '
          '(„${text.substring(von, bis)}“).',
    );
  }
  // Passt der Satz in eine Zeile (mit demselben Stil an der Textbox gemessen),
  // steht er in einer Zeile.
  final messer = TextPainter(
    text: TextSpan(text: text, style: absatz.text.style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final textBreite = tester.getRect(textFinder).width;
  if (messer.width <= textBreite + 0.5) {
    expect(
      anfaenge,
      isEmpty,
      reason: 'Ein Satz, der in eine Zeile passt, steht in einer Zeile.',
    );
  } else {
    expect(
      anfaenge,
      isNotEmpty,
      reason:
          'Der Satz passt nicht in eine Zeile – er bricht um, statt '
          'abgeschnitten zu werden oder die Blase zu sprengen.',
    );
  }
  messer.dispose();
}

/// Prüft die Kosmo-Fläche mit Bild-Demo im Minigame-Rahmen (Issue „Kosmo
/// überlappt interaktive Elemente“, AP2): Die Fläche (`companion_flaeche`)
/// hat die feste Größe der Querformat-Variante – 320-dp-Seitenpalte links
/// neben dem Spielfeld (`spiel_feld`) –, Demo (`anleitung_demo`), Kosmo und
/// Blase liegen vollständig in ihr, und die Blase füllt die Breite, die die
/// Fläche ihr lässt (unter Kosmo): Die Regel „verfügbare Breite nutzen“
/// (AP3, AK13) gilt weiter, nur die verfügbare Breite ist die der Fläche.
/// Der Hinweis [text] bricht nur an Wortgrenzen um und wird nie
/// abgeschnitten. [bildschirm] ist die logische Größe des Testgeräts – immer
/// eine Querformat-Prüfgröße, die App läuft fest im Querformat (Issue
/// „Spielstand sicher speichern, …“, AP7).
void pruefeKosmoFlaecheMitDemo(
  WidgetTester tester, {
  required String text,
  required Size bildschirm,
}) {
  const layout = CompanionLayout.seitenpalte;
  final flaeche = tester.getRect(find.byKey(const Key('companion_flaeche')));
  final feld = tester.getRect(find.byKey(const Key('spiel_feld')));
  final kosmo = tester.getRect(
    find.descendant(
      of: find.byKey(const Key('companion')),
      // In der Leiste liegt seit den eigenen Symbolen auch das
      // Lautsprecher-Symbol als Image – Kosmo ist das einzige Bild ohne
      // Symbol.
      matching: bildOhneSymbol(),
    ),
  );
  final blase = tester.getRect(find.byKey(const Key('companion_sprechblase')));
  final demo = tester.getRect(find.byKey(const Key('anleitung_demo')));
  const rand = AppSpacing.s16;
  const luft = AppSpacing.s12;

  // Grundlage: 16 dp Rand links, 12 dp zum Spielfeld, Demo/Kosmo/Blase in
  // der Fläche, Blase mit ihrer festen Höhe.
  expect(flaeche.left, closeTo(rand, 0.5), reason: 'Fläche links am Rand.');
  expect(
    abstandZwischen(feld, flaeche),
    greaterThanOrEqualTo(luft - 0.5),
    reason: 'Mindestens 12 dp zwischen Spielfeld und Kosmo-Fläche.',
  );
  expect(
    blase.height,
    closeTo(companionBlasenHoehe(layout), 0.5),
    reason: 'Die Blase hat die feste Höhe ihrer Variante.',
  );
  for (final (name, rect) in [
    ('Demo', demo),
    ('Kosmo', kosmo),
    ('Blase', blase),
  ]) {
    expect(liegtIn(rect, flaeche), isTrue,
        reason: '$name liegt vollständig in der Kosmo-Fläche: $rect in $flaeche.');
  }

  // Seitenpalte: 320 dp breit, links neben dem Spielfeld, volle Höhe.
  expect(flaeche.width, closeTo(companionPaltenBreite, 0.5),
      reason: 'Die Palte ist 320 dp breit.');
  expect(flaeche.right, lessThanOrEqualTo(feld.left - luft + 0.5),
      reason: 'Die Palte steht links neben dem Spielfeld.');
  expect(flaeche.bottom, closeTo(bildschirm.height - luft, 0.5),
      reason: 'Die Palte reicht bis zum unteren Rand (12 dp Luft).');
  // Demo über Kosmo (in ihrer Größe, mittig in der Palte, contain), Blase
  // darunter.
  expect(demo.center.dx, closeTo(flaeche.center.dx, 0.5),
      reason: 'Die Demo steht mittig in der Palte.');
  expect(demo.bottom, lessThanOrEqualTo(kosmo.top - companionFlaechenAbstand + 0.5),
      reason: 'Die Demo steht über Kosmo (12 dp).');
  expect(kosmo.left, closeTo(flaeche.left, 0.5),
      reason: 'Kosmo steht oben links in der Palte.');
  expect(kosmo.width, closeTo(companionAvatarGroesse[layout]!, 0.5),
      reason: 'Kosmo behält seine Größe in der Palte.');
  expect(kosmo.height, closeTo(companionAvatarGroesse[layout]!, 0.5),
      reason: 'Kosmo behält seine Größe in der Palte.');
  expect(blase.left, closeTo(flaeche.left, 0.5),
      reason: 'Die Blase beginnt am linken Rand der Palte.');
  expect(blase.right, closeTo(flaeche.right, 0.5),
      reason: 'Die Blase füllt die Breite der Palte.');
  expect(blase.top, closeTo(kosmo.bottom + AppSpacing.s8, 0.5),
      reason: 'Die Blase steht direkt unter Kosmo.');

  // Der Hinweis: nicht abgeschnitten, Umbruch nur an Wortgrenzen.
  final absatz = tester.renderObject<RenderParagraph>(
    find.descendant(
      of: find.byKey(const Key('companion_text')),
      matching: find.byType(RichText),
    ),
  );
  expect(absatz.didExceedMaxLines, isFalse,
      reason: 'Der echte Hinweis wird nicht abgeschnitten.');
  for (final stelle in zeilenAnfaenge(absatz)) {
    expect(text[stelle - 1], ' ',
        reason: 'Umbruch nur an einer Wortgrenze (Stelle $stelle).');
  }
}

/// Prüft EIN interaktives Element: sichtbar, Mittelpunkt hit-testbar
/// (nicht verdeckt), Größe ≥ [AppTouch.min]. Ausnahmen von der Größe werden
/// benannt dokumentiert (Schlüssel → Grund).
void pruefeInteraktiv(
  WidgetTester tester, {
  required Finder finder,
  required String name,
  double minBreite = AppTouch.min,
  double minHoehe = AppTouch.min,
}) {
  expect(finder, findsOneWidget, reason: '$name muss existieren.');
  expect(
    finder.hitTestable(),
    findsOneWidget,
    reason:
        '$name muss sichtbar und an seiner Mitte treffbar sein '
        '(nicht verdeckt, nicht außerhalb des Screens).',
  );
  final box = tester.renderObject<RenderBox>(finder);
  expect(
    box.size.width,
    greaterThanOrEqualTo(minBreite),
    reason: '$name ist nur ${box.size.width} dp breit – Minimum $minBreite.',
  );
  expect(
    box.size.height,
    greaterThanOrEqualTo(minHoehe),
    reason: '$name ist nur ${box.size.height} dp hoch – Minimum $minHoehe.',
  );
}

/// Paarweiser Rect-Intersect-Check: Keine zwei interaktiven Elemente dürfen
/// sich überschneiden (Kantenberührung mit ≤ 0,5 dp Toleranz ist erlaubt).
void pruefeKeineUeberlappung(
  WidgetTester tester, {
  required Map<String, Finder> interaktiv,
}) {
  final eintraege = interaktiv.entries.toList();
  for (var i = 0; i < eintraege.length; i++) {
    for (var j = i + 1; j < eintraege.length; j++) {
      final a = globaleBox(tester, eintraege[i].value);
      final b = globaleBox(tester, eintraege[j].value);
      final schnitt = a.intersect(b);
      final ueberlappung =
          schnitt.width > 0.5 && schnitt.height > 0.5 && !schnitt.isEmpty;
      expect(
        ueberlappung,
        isFalse,
        reason:
            '${eintraege[i].key} und ${eintraege[j].key} überlappen sich: '
            '$schnitt.',
      );
    }
  }
}

/// Kantentoleranz der Rechteck-Messungen in dp.
const double kantenToleranz = 0.5;

/// Abstand zweier Rechtecke in dp (UI-Überholung 2, Teil 2 – AP8, Kriterium 5):
/// nur horizontal versetzt → dx, nur vertikal → dy, diagonal → Ecken-Abstand.
/// Negativ: Die Rechtecke überlappen sich (Betrag = Tiefe des Schnitts auf
/// der Achse, auf der sie ineinanderliegen).
double abstandZwischen(Rect a, Rect b) {
  final dx = math.max(b.left - a.right, a.left - b.right);
  final dy = math.max(b.top - a.bottom, a.top - b.bottom);
  if (dx >= 0 && dy >= 0) return math.sqrt(dx * dx + dy * dy);
  return math.max(dx, dy);
}

/// Schneiden sich zwei Rechtecke sichtbar (mehr als die Kantentoleranz)?
bool ueberlappenSichtbar(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  return !schnitt.isEmpty &&
      schnitt.width > kantenToleranz &&
      schnitt.height > kantenToleranz;
}

/// Befunde der 12-dp-Regel (Kriterium 5: „Zwischen getrennten Blöcken liegen
/// mindestens 12 dp“) – leer, wenn kein Paar sich sichtbar überlappt und jedes
/// Paar mindestens [mindest] dp auseinanderliegt. Eine reine Messung auf
/// Rechtecken (Name → Rechteck), damit Gegenproben sie an einem alten Layout
/// prüfen können; [pruefeMindestAbstand] wendet sie auf einen Screen an.
List<String> abstandBefunde(
  Map<String, Rect> bloecke, {
  double mindest = AppSpacing.s12,
}) {
  final befunde = <String>[];
  final eintraege = bloecke.entries.toList();
  for (var i = 0; i < eintraege.length; i++) {
    for (var j = i + 1; j < eintraege.length; j++) {
      final na = eintraege[i].key;
      final a = eintraege[i].value;
      final nb = eintraege[j].key;
      final b = eintraege[j].value;
      if (ueberlappenSichtbar(a, b)) {
        final s = a.intersect(b);
        befunde.add(
          '$na und $nb überlappen sich '
          '(${s.width.toStringAsFixed(1)}×${s.height.toStringAsFixed(1)} dp).',
        );
        continue;
      }
      final abstand = abstandZwischen(a, b);
      if (abstand < mindest - kantenToleranz) {
        befunde.add(
          '$na und $nb liegen nur ${abstand.toStringAsFixed(1)} dp '
          'auseinander (mindestens ${mindest.toStringAsFixed(1)} dp).',
        );
      }
    }
  }
  return befunde;
}

/// Prüft die 12-dp-Regel (Kriterium 5) für die [bloecke] eines Screens
/// (Name → Rechteck, gemessen mit `tester.getRect`): Kein Paar überlappt
/// sichtbar, jedes Paar liegt mindestens [mindest] dp auseinander.
void pruefeMindestAbstand(
  Map<String, Rect> bloecke, {
  required String wo,
  double mindest = AppSpacing.s12,
}) {
  final befunde = abstandBefunde(bloecke, mindest: mindest);
  expect(
    befunde,
    isEmpty,
    reason:
        '$wo, Kriterium 5 (mindestens ${mindest.toStringAsFixed(0)} dp '
        'zwischen getrennten Blöcken): ${befunde.join(' ')}',
  );
}

/// Befunde einer Reihe bzw. eines Rasters gleich großer Boxen (Kriterium 15:
/// „gleich groß in einer Reihe oder in einem gleichmäßigen Raster“) – leer,
/// wenn in Ordnung. Reine Messung auf Rechtecken (Name → Rechteck), sortiert
/// wird nach Oberkante, dann nach links (Leserichtung).
///
/// - **Gleich groß:** alle Boxen dieselbe Breite (und Höhe, außer
///   [gleichHoch] ist `false` – Regal-Fächer steigen bewusst auf).
/// - **Eine Reihe:** gleiche Oberkante, in Leserichtung, gleiche Abstände,
///   keine Überlappung.
/// - **Raster:** Bis [jeReihe] Boxen gehören in eine Reihe – mehrere Reihen
///   sind ein „2 + 1“ und damit ein Befund. Darüber nur volle Reihen gleicher
///   Länge, gleiche Abstände in beide Richtungen, Reihen beginnen
///   untereinander.
List<String> rasterBefunde(
  Map<String, Rect> boxen, {
  bool gleichHoch = true,
  int jeReihe = 4,
}) {
  final befunde = <String>[];
  final sortiert = boxen.entries.toList()
    ..sort((a, b) {
      final d = a.value.top.compareTo(b.value.top);
      return d != 0 ? d : a.value.left.compareTo(b.value.left);
    });
  final erste = sortiert.first.value;

  // Gleich groß.
  for (final e in sortiert.skip(1)) {
    final r = e.value;
    final gleicheBreite = (r.width - erste.width).abs() <= kantenToleranz;
    final gleicheHoehe =
        !gleichHoch || (r.height - erste.height).abs() <= kantenToleranz;
    if (!gleicheBreite || !gleicheHoehe) {
      befunde.add(
        '„${e.key}“ ist ${r.width.toStringAsFixed(1)}×${r.height.toStringAsFixed(1)} '
        'dp groß, „${sortiert.first.key}“ '
        '${erste.width.toStringAsFixed(1)}×${erste.height.toStringAsFixed(1)} dp '
        '– nicht gleich groß.',
      );
    }
  }

  // Reihen nach gleicher Oberkante.
  final reihen = <List<MapEntry<String, Rect>>>[];
  for (final e in sortiert) {
    if (reihen.isEmpty ||
        (e.value.top - reihen.last.first.value.top).abs() > kantenToleranz) {
      reihen.add([e]);
    } else {
      reihen.last.add(e);
    }
  }
  final verteilung = reihen.map((r) => r.length).join(' + ');

  if (reihen.length == 1) {
    // Eine Reihe: gleiche Abstände, keiner überlappt den anderen.
    final abstaende = <double>[
      for (var i = 1; i < sortiert.length; i++)
        sortiert[i].value.left - sortiert[i - 1].value.right,
    ];
    for (final (i, a) in abstaende.indexed) {
      if ((a - abstaende.first).abs() > kantenToleranz) {
        befunde.add(
          'Ungleiche Abstände in der Reihe: '
          '${abstaende.map((w) => w.toStringAsFixed(1)).join(', ')} dp '
          '(zwischen „${sortiert[i].key}“ und „${sortiert[i + 1].key}“).',
        );
        break;
      }
    }
    if (abstaende.any((a) => a < 0)) {
      befunde.add('Die Boxen überlappen sich in der Reihe ($verteilung).');
    }
    return befunde;
  }

  // Mehrere Reihen: mit höchstens jeReihe Stück ist nur eine Reihe gleichmäßig.
  if (sortiert.length <= jeReihe) {
    befunde.add(
      '${sortiert.length} Boxen stehen auf ${reihen.length} Reihen '
      '($verteilung) – mit höchstens $jeReihe Stück ist nur eine Reihe '
      'gleichmäßig, nicht $verteilung.',
    );
  }
  for (final reihe in reihen.take(reihen.length - 1)) {
    if (reihe.length != reihen.first.length) {
      befunde.add(
        'Die Reihen sind unterschiedlich lang ($verteilung) – kein '
        'gleichmäßiges Raster.',
      );
      break;
    }
  }
  final abstaende = <double>[
    for (final reihe in reihen)
      for (var i = 1; i < reihe.length; i++)
        reihe[i].value.left - reihe[i - 1].value.right,
  ];
  if (abstaende.isNotEmpty &&
      abstaende.any((a) => (a - abstaende.first).abs() > kantenToleranz)) {
    befunde.add('Ungleiche horizontale Abstände im Raster.');
  }
  for (final reihe in reihen.skip(1)) {
    if ((reihe.first.value.left - reihen.first.first.value.left).abs() >
        kantenToleranz) {
      befunde.add('Die Reihen des Rasters beginnen nicht untereinander.');
    }
  }
  final zeilenAbstaende = <double>[
    for (var i = 1; i < reihen.length; i++)
      reihen[i].first.value.top -
          reihen[i - 1].map((e) => e.value.bottom).reduce(math.max),
  ];
  if (zeilenAbstaende.any(
    (a) => (a - zeilenAbstaende.first).abs() > kantenToleranz,
  )) {
    befunde.add('Ungleiche vertikale Abstände im Raster.');
  }
  if (zeilenAbstaende.any((a) => a < 0)) {
    befunde.add('Die Reihen des Rasters überlappen sich.');
  }
  return befunde;
}

/// Prüft [rasterBefunde] für die Boxen eines Screens: leer, wenn sie gleich
/// groß in einer Reihe oder einem gleichmäßigen Raster stehen.
void pruefeRaster(
  Map<String, Rect> boxen, {
  required String wo,
  required String name,
  bool gleichHoch = true,
  int jeReihe = 4,
}) {
  expect(
    boxen,
    isNotEmpty,
    reason: 'Auf dem Screen muss es $name geben, sonst prüft nichts.',
  );
  final befunde = rasterBefunde(
    boxen,
    gleichHoch: gleichHoch,
    jeReihe: jeReihe,
  );
  expect(
    befunde,
    isEmpty,
    reason:
        '$wo, Kriterium 15 ($name gleich groß in einer Reihe oder '
        'einem gleichmäßigen Raster): ${befunde.join(' ')}',
  );
}

/// Pumpt nach dem Aufbau auf eine feste Animationsphase (Entwurf: 400 ms nach
/// dem Settle; Entry-Animationen sind ≤ 300 ms und nur transform/opacity).
///
/// Die PNG-Grafiken der App (`Image.asset`: Münzen, Scheine, Waren, Charakter-
/// Ebenen, Kosmo, Orte) dekodiert der Test-Runner außerhalb der Fake-Async-Uhr
/// – `pumpAndSettle` wartet darauf nicht. Deshalb werden alle im Baum hängenden
/// Bilder einmal im echten Event-Loop aufgelöst (`runAsync` + `precacheImage`)
/// und die Frames danach neu gepumpt; sonst zeigten die Goldens leere
/// Bildflächen. Fehlt eine Grafik, meldet `precacheImage` den Fehler über
/// `FlutterError` – der [LayoutWaechter] des Tests macht ihn rot.
Future<void> pumpeFuerGolden(WidgetTester tester) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await _loeseBilderAuf(tester);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Löst jedes aktuell gebaute `Image` (nicht offstage) und jedes
/// Dekorationsbild (`BoxDecoration.image`: Weltraum-Hintergrund, Podest,
/// Konfetti) im echten Event-Loop.
Future<void> _loeseBilderAuf(WidgetTester tester) async {
  final bilder = find.byType(Image).evaluate().toList();
  final deko = find
      .byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).image != null,
      )
      .evaluate()
      .toList();
  if (bilder.isEmpty && deko.isEmpty) return;
  await tester.runAsync(() async {
    for (final element in bilder) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
    for (final element in deko) {
      final box = element.widget as DecoratedBox;
      final bild = (box.decoration as BoxDecoration).image!;
      await precacheImage(bild.image, element);
    }
  });
}
