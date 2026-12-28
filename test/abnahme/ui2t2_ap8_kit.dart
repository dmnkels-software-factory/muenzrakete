import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show FlutterError, FlutterExceptionHandler;
import 'package:flutter/rendering.dart' show RenderBox, RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Mess-Kit für die Abnahme der UI-Überholung 2 – Teil 2, AP8: Bank und HUD
/// (Abstände, XP-Chip, Kisten-Raster).
///
/// Die Messungen gehen nur an die sichtbaren Rechtecke und die gelegten Texte
/// der echten App (`tester.getRect`, `RenderParagraph`) und übernehmen keine
/// Annahmen des Anwendungscodes außer den Schlüsseln, über die ein Kind die
/// Elemente sieht. Sie sind unabhängig vom Screen-Prüfer der Entwicklung
/// (`test/helfer/screen_pruefer.dart`) implementiert – was das Kit sieht, muss
/// der Prüfer melden.
///
/// Inhalt:
/// - [abstandZwischen]: Abstand zweier Rechtecke (nur horizontal, nur vertikal,
///   diagonal).
/// - [messeHud] / [HudMessung]: der Fortschritts-Chip im HUD der Spielwelt
///   (Kriterium 14: Level-Kreis, Textzeile und Balken lesbar nebeneinander,
///   Schrift wie die übrigen HUD-Texte).
/// - [messeZiele] / [ZielMessung]: die Ziel-Boxen eines Minispiels (Kisten der
///   Geldstadt, Kriterium 15: gleich groß, eine Reihe oder ein gleichmäßiges
///   Raster).
/// - [messeBankBloecke] / [BankBloecke]: die Blöcke der Bank für die 12-dp-
///   Prüfung (Kriterium 5).

/// Mindestabstand zwischen getrennten Blöcken (Akzeptanzkriterium 5).
const double mindestAbstand = 12.0;

/// Kantentoleranz der Messungen in dp.
const double toleranz = 0.5;

/// Fängt Layout-Fehler („RenderFlex overflowed“, andere Exceptions), die
/// während des Pumpens gemeldet werden, und reicht sie zugleich an den
/// bisherigen Handler weiter (`flutter_test` selbst).
///
/// Anders als der [LayoutWaechter] des UI-Kits ersetzt er den Handler nicht
/// für sich allein: Scheitert ein `expect`, meldet der Testrahmen genau über
/// diesen Handler den Fehler an das Test-Binding – ein Handler, der nur
/// sammelt, würde die Meldung verschlucken, und der Test liefe bis zum
/// Timeout (10 Minuten) statt rot zu werden. Mit der Kette scheitert der Test
/// sofort und mit seiner richtigen Meldung; am Ende prüft [pruefen] zusätzlich,
/// dass kein Layout-Fehler gesehen wurde.
class FehlerKette {
  FehlerKette() {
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

  /// Beendet das Abfangen (idempotent). Als tearDown registrieren
  /// (`addTearDown(kette.stoppen)`).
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

/// Logische Größe des Bildschirms.
Rect bildschirm(WidgetTester tester) =>
    Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);

/// Abstand zweier sich nicht überlappender Rechtecke: nur horizontal versetzt
/// → dx, nur vertikal → dy, diagonal → Ecken-Abstand. Negative Werte: Die
/// Rechtecke überlappen sich (Betrag = Tiefe des Schnitts auf einer Achse).
double abstandZwischen(Rect a, Rect b) {
  final dx = math.max(b.left - a.right, a.left - b.right);
  final dy = math.max(b.top - a.bottom, a.top - b.bottom);
  if (dx >= 0 && dy >= 0) return math.sqrt(dx * dx + dy * dy);
  return math.max(dx, dy);
}

/// Schneiden sich zwei Rechtecke sichtbar (mehr als die Kantentoleranz)?
bool ueberlappen(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  return !schnitt.isEmpty &&
      schnitt.width > toleranz &&
      schnitt.height > toleranz;
}

/// Der gebaute Absatz (Text) unter [finder] – `null`, wenn keiner dasteht.
RenderParagraph? absatz(WidgetTester tester, Finder finder) {
  final treffer = find
      .descendant(of: finder, matching: find.byType(RichText))
      .evaluate();
  if (treffer.isEmpty) return null;
  return treffer.first.renderObject as RenderParagraph?;
}

/// Klartext des Absatzes unter [finder] (ohne Semantik-Beschriftungen).
String textVon(WidgetTester tester, Finder finder) =>
    absatz(tester, finder)!.text.toPlainText(includeSemanticsLabels: false);

/// Schriftgröße des Absatzes unter [finder] in dp (Wurzel-Stil).
double schriftgroesse(WidgetTester tester, Finder finder) =>
    absatz(tester, finder)!.text.style!.fontSize!;

/// Zeilen eines Absatzes (Cursor-Höhe je Zeichen; ein Absatz ohne Umbruch
/// hat genau eine).
int zeilenZahl(RenderParagraph ro) {
  final text = ro.text.toPlainText(includeSemanticsLabels: false);
  final hoehen = <double>[];
  for (var i = 0; i < text.length; i++) {
    final y = ro.getOffsetForCaret(TextPosition(offset: i), Rect.zero).dy;
    if (!hoehen.any((h) => (h - y).abs() <= toleranz)) hoehen.add(y);
  }
  return hoehen.length;
}

/// Rechteck aller sichtbaren Zeichen eines Absatzes (ohne Leerraum): Flutter
/// meldet Auswahl-Boxen je Textlauf; Leerräume am Zeilenende dürfen über die
/// Box hinausragen, sichtbare Zeichen nicht.
Rect zeichenFlaeche(RenderParagraph ro, String text) {
  Rect? flaeche;
  var anfang = -1;
  for (var i = 0; i <= text.length; i++) {
    final leerraum = i == text.length || text[i].trim().isEmpty;
    if (!leerraum && anfang < 0) anfang = i;
    if (leerraum && anfang >= 0) {
      for (final box in ro.getBoxesForSelection(
        TextSelection(baseOffset: anfang, extentOffset: i),
      )) {
        final r = Rect.fromLTRB(box.left, box.top, box.right, box.bottom);
        flaeche = flaeche == null ? r : flaeche.expandToInclude(r);
      }
      anfang = -1;
    }
  }
  return flaeche ?? Rect.zero;
}

// ---------------------------------------------------------------------------
// Kriterium 14: Fortschritts-Chip im HUD
// ---------------------------------------------------------------------------

/// Schlüssel der Texte des Fortschritts-Chips.
const fortschrittsTexte = [
  'hud_level_kreis_zahl',
  'hud_level_zahl',
  'hud_xp_trenner',
  'hud_xp_text',
];

/// Schlüssel der übrigen HUD-Texte (Stern-Zahl, Betrag).
const uebrigeHudTexte = ['hud_sterne_zahl', 'hud_geld_text'];

/// Schlüssel der drei Chips des HUD – getrennte Blöcke (Kriterium 5), auch
/// mit breiten Werten („Level 13 · 95/100 XP“, „456“, „123,45 €“).
const hudChips = ['hud_sterne', 'hud_xp', 'hud_geld'];

/// Vermessener Fortschritts-Chip im HUD der Spielwelt.
class HudMessung {
  HudMessung({required this.tester});

  final WidgetTester tester;

  Finder _f(String schluessel) => find.byKey(Key(schluessel));

  /// Rechteck auf dem Bildschirm (inkl. Skalierung durch `FittedBox`).
  Rect rect(String schluessel) => tester.getRect(_f(schluessel));

  /// Layout-Größe des Elements (ohne Skalierung).
  Size layout(String schluessel) =>
      tester.renderObject<RenderBox>(_f(schluessel)).size;

  String text(String schluessel) => textVon(tester, _f(schluessel));

  double schrift(String schluessel) => schriftgroesse(tester, _f(schluessel));

  int zeilen(String schluessel) => zeilenZahl(absatz(tester, _f(schluessel))!);

  bool abgeschnitten(String schluessel) =>
      absatz(tester, _f(schluessel))!.didExceedMaxLines;

  /// Anteil der Füllung des Balkens (0–1), aus der sichtbaren Breite der
  /// Füllung gegenüber dem Balken gemessen.
  double fuellstand() {
    final fuellung = find.descendant(
      of: _f('hud_xp_balken'),
      matching: find.byType(FractionallySizedBox),
    );
    expect(
      fuellung,
      findsOneWidget,
      reason: 'Der Balken trägt eine Füllung, die mit den XP wächst.',
    );
    final breite = tester.getRect(fuellung).width;
    return breite / rect('hud_xp_balken').width;
  }

  /// Skalierung des HUD auf dem Bildschirm (1 = naturgroß).
  double skalierung(String schluessel) =>
      rect(schluessel).height / layout(schluessel).height;
}

/// Vermisst den Fortschritts-Chip im HUD der Spielwelt: Level-Kreis, Textzeile
/// („Level N · X/100 XP“), Balken, dazu Stern-Zahl und Betrag. Alle Elemente
/// müssen gebaut sein.
HudMessung messeHud(WidgetTester tester) {
  for (final schluessel in [
    'hud',
    'hud_sterne',
    'hud_xp',
    'hud_geld',
    'hud_level_kreis',
    'hud_xp_balken',
    ...fortschrittsTexte,
    ...uebrigeHudTexte,
  ]) {
    expect(
      find.byKey(Key(schluessel)),
      findsOneWidget,
      reason:
          'Das HUD zeigt „$schluessel“ (Kriterium 14: Level-Kreis, Text '
          'und Balken; AK27: Sterne und Geld).',
    );
  }
  return HudMessung(tester: tester);
}

/// Befunde des Fortschritts-Chips gegen Kriterium 14 – leer, wenn er in
/// Ordnung ist. [level] und [xpImLevel] sind die erwarteten Werte.
///
/// - **Level-Kreis:** rund, mit der Level-Zahl darin.
/// - **Nebeneinander, lesbar:** Der Kreis steht links neben der Textzeile
///   (ohne sie zu berühren); die Textzeile steht in einem Stück auf einer
///   Zeile, nicht abgeschnitten; der Balken liegt mit Luft *unter* der
///   Textzeile (nicht gequetscht darauf), innerhalb des Chips, und überdeckt
///   keinen Text.
/// - **Schrift:** Alle Texte des Chips tragen dieselbe Schriftgröße wie die
///   übrigen HUD-Texte (Stern-Zahl, Betrag) – im Stil und auf dem Bildschirm.
/// - **Lesbar auf dem Tablet:** Das HUD ist nicht so weit verkleinert, dass
///   die Texte unter [mindestSchrift] fallen.
List<String> hudBefunde(
  HudMessung m, {
  required int level,
  required int xpImLevel,
  double mindestSchrift = 16,
}) {
  final befunde = <String>[];
  String dp(double wert) => wert.toStringAsFixed(1);
  final bild = bildschirm(m.tester);

  // --- Werte. ---
  if (m.text('hud_level_kreis_zahl') != '$level') {
    befunde.add(
      'Der Level-Kreis zeigt „${m.text('hud_level_kreis_zahl')}“ statt '
      '„$level“.',
    );
  }
  if (m.text('hud_level_zahl') != 'Level $level') {
    befunde.add(
      'Die Textzeile zeigt „${m.text('hud_level_zahl')}“ statt „Level $level“.',
    );
  }
  if (m.text('hud_xp_text') != '$xpImLevel/100 XP') {
    befunde.add(
      'Die Textzeile zeigt „${m.text('hud_xp_text')}“ statt '
      '„$xpImLevel/100 XP“.',
    );
  }
  if (befunde.isNotEmpty) return befunde;

  final kreis = m.rect('hud_level_kreis');
  final kreisZahl = m.rect('hud_level_kreis_zahl');
  final levelText = m.rect('hud_level_zahl');
  final trenner = m.rect('hud_xp_trenner');
  final xpText = m.rect('hud_xp_text');
  final balken = m.rect('hud_xp_balken');
  final chip = m.rect('hud_xp');

  // --- Level-Kreis. ---
  if ((kreis.width - kreis.height).abs() > toleranz) {
    befunde.add(
      'Der Level-Kreis ist ${kreis.width}×${kreis.height} dp groß – '
      'nicht rund.',
    );
  }
  if (!kreis.contains(kreisZahl.center)) {
    befunde.add('Die Level-Zahl sitzt nicht im Kreis ($kreisZahl in $kreis).');
  }
  if (kreis.height < kreisZahl.height + 2 * 2) {
    befunde.add(
      'Der Level-Kreis (${dp(kreis.height)} dp) ist kaum größer als die Zahl '
      'darin (${dp(kreisZahl.height)} dp) – die Zahl ist gequetscht.',
    );
  }

  // --- Kreis links neben der Textzeile, Textzeile in einem Stück. ---
  final luftKreis = levelText.left - kreis.right;
  if (luftKreis < 4 - toleranz) {
    befunde.add(
      'Der Level-Kreis berührt die Textzeile fast (${dp(luftKreis)} dp Luft) '
      '– nicht lesbar nebeneinander.',
    );
  }
  if (kreis.bottom <= kreis.top || xpText.width <= 0) {
    befunde.add('Kreis oder Textzeile sind nicht sichtbar.');
  }
  if ((levelText.top - xpText.top).abs() > toleranz ||
      (levelText.bottom - xpText.bottom).abs() > toleranz) {
    befunde.add(
      '„Level $level“ und „$xpImLevel/100 XP“ stehen nicht in einer Zeile '
      '($levelText gegenüber $xpText).',
    );
  }
  if (levelText.right > trenner.left + toleranz ||
      trenner.right > xpText.left + toleranz) {
    befunde.add('Trenner steht nicht zwischen „Level $level“ und den XP.');
  }
  for (final schluessel in fortschrittsTexte) {
    if (m.zeilen(schluessel) != 1) {
      befunde.add(
        '„${m.text(schluessel)}“ steht auf ${m.zeilen(schluessel)} Zeilen.',
      );
    }
    if (m.abgeschnitten(schluessel)) {
      befunde.add('„${m.text(schluessel)}“ ist abgeschnitten.');
    }
    final ro = absatz(m.tester, find.byKey(Key(schluessel)))!;
    final zeichen = zeichenFlaeche(
      ro,
      ro.text.toPlainText(includeSemanticsLabels: false),
    );
    // Nur die Breite zählt: Die Auswahl-Boxen folgen den Schriftmaßen und
    // ragen über die Zeilenhöhe (`height: 1.3`) hinaus, ohne dass etwas
    // abgeschnitten wird.
    if (zeichen.right > ro.size.width + toleranz || zeichen.left < -toleranz) {
      befunde.add(
        '„${m.text(schluessel)}“ ragt über seine Box '
        '(${ro.size.width.toStringAsFixed(1)} dp breit) hinaus.',
      );
    }
  }

  // --- Balken unter der Textzeile mit Luft, im Chip. ---
  final luftBalken = balken.top - levelText.bottom;
  if (luftBalken < 4 - toleranz) {
    befunde.add(
      'Der Balken sitzt ${dp(luftBalken)} dp unter der Textzeile – gequetscht '
      '(mindestens 4 dp Luft).',
    );
  }
  for (final schluessel in fortschrittsTexte) {
    final t = m.rect(schluessel);
    if (ueberlappen(balken, t)) {
      befunde.add('Der Balken überdeckt „${m.text(schluessel)}“.');
    }
  }
  if (ueberlappen(balken, kreis)) {
    befunde.add('Der Balken überdeckt den Level-Kreis.');
  }
  if (balken.width < 40) {
    befunde.add(
      'Der Balken ist nur ${dp(balken.width)} dp breit – der Fortschritt ist '
      'daraan nicht ablesbar.',
    );
  }
  if (balken.height < 6) {
    befunde.add('Der Balken ist nur ${dp(balken.height)} dp hoch.');
  }
  if (balken.left < levelText.left - toleranz ||
      balken.right > xpText.right + toleranz) {
    befunde.add(
      'Der Balken ($balken) ist breiter als die Textzeile '
      '(${dp(levelText.left)}–${dp(xpText.right)} dp).',
    );
  }
  if (!chip.contains(balken.bottomLeft) ||
      !chip.contains(balken.topRight) ||
      !chip.contains(levelText.topLeft) ||
      !chip.contains(kreis.topLeft) ||
      !chip.contains(kreis.bottomRight)) {
    befunde.add('Kreis, Textzeile oder Balken ragen aus dem Chip $chip.');
  }
  if (!bild.contains(chip.topLeft) || !bild.contains(chip.bottomRight)) {
    befunde.add('Der Fortschritts-Chip $chip ragt aus dem Bildschirm $bild.');
  }

  // --- Schrift wie die übrigen HUD-Texte. ---
  final uebrige = {for (final s in uebrigeHudTexte) s: m.schrift(s)};
  final soll = uebrige.values.first;
  if (uebrige.values.any((g) => (g - soll).abs() > toleranz)) {
    befunde.add('Schon die übrigen HUD-Texte sind verschieden groß: $uebrige.');
  }
  for (final schluessel in [...fortschrittsTexte, ...uebrigeHudTexte]) {
    if ((m.schrift(schluessel) - soll).abs() > toleranz) {
      befunde.add(
        '„${m.text(schluessel)}“ steht in ${dp(m.schrift(schluessel))} dp '
        'statt ${dp(soll)} dp wie die übrigen HUD-Texte.',
      );
    }
    // Auch auf dem Bildschirm (nach der Skalierung des HUD) gleich hoch.
    final hoehe = m.rect(schluessel).height;
    final sollHoehe = m.rect(uebrigeHudTexte.first).height;
    if ((hoehe - sollHoehe).abs() > toleranz) {
      befunde.add(
        '„${m.text(schluessel)}“ ist auf dem Bildschirm ${dp(hoehe)} dp hoch '
        'statt ${dp(sollHoehe)} dp wie „${m.text(uebrigeHudTexte.first)}“.',
      );
    }
  }

  // --- Lesbar auf dem Tablet: nicht so weit verkleinert, dass die Schrift
  // unter die Mindestgröße fällt. ---
  final skalierung = m.skalierung('hud_xp_text');
  final effektiv = soll * skalierung;
  if (effektiv < mindestSchrift - toleranz) {
    befunde.add(
      'Das HUD ist auf ${dp(skalierung * 100)} % verkleinert – die Schrift '
      'effektiv ${dp(effektiv)} dp statt ${dp(soll)} dp (mindestens '
      '${dp(mindestSchrift)} dp).',
    );
  }

  // --- Die Chips des HUD überlappen einander nicht (der Abstand der Chips
  // untereinander ist Kriterium 5, siehe [hudChipBefunde]). ---
  for (var i = 0; i < hudChips.length; i++) {
    for (var j = i + 1; j < hudChips.length; j++) {
      final a = m.rect(hudChips[i]);
      final b = m.rect(hudChips[j]);
      if (ueberlappen(a, b)) {
        befunde.add('„${hudChips[i]}“ und „${hudChips[j]}“ überlappen sich.');
      }
    }
  }
  return befunde;
}

/// Befunde der drei HUD-Chips (Sterne, Fortschritt, Geld) gegen Kriterium 5 –
/// leer, wenn sie als getrennte Blöcke mindestens [mindestAbstand] dp
/// auseinanderliegen. Nach dem Review-Befund zu PR #40: Vorher maß die
/// Abnahme das HUD nur als einen Block bzw. die Chips nur auf Überlappung –
/// bei 0 dp Abstand blieb beides grün, obwohl der XP-Chip das Münz-Symbol des
/// Geld-Chips berührte.
List<String> hudChipBefunde(
  HudMessung m, {
  double mindestAbstand = mindestAbstand,
}) {
  final befunde = <String>[];
  String dp(double wert) => wert.toStringAsFixed(1);
  for (var i = 0; i < hudChips.length; i++) {
    for (var j = i + 1; j < hudChips.length; j++) {
      final a = m.rect(hudChips[i]);
      final b = m.rect(hudChips[j]);
      if (ueberlappen(a, b)) {
        befunde.add(
          '„${hudChips[i]}“ und „${hudChips[j]}“ überlappen sich '
          '(${a.intersect(b).width.toStringAsFixed(1)}×'
          '${a.intersect(b).height.toStringAsFixed(1)} dp).',
        );
        continue;
      }
      final abstand = abstandZwischen(a, b);
      if (abstand < mindestAbstand - toleranz) {
        befunde.add(
          '„${hudChips[i]}“ und „${hudChips[j]}“ liegen nur ${dp(abstand)} dp '
          'auseinander (mindestens ${dp(mindestAbstand)} dp, Kriterium 5).',
        );
      }
    }
  }
  return befunde;
}

// ---------------------------------------------------------------------------
// Kriterium 15: Ziel-Boxen eines Minispiels (Kisten der Geldstadt)
// ---------------------------------------------------------------------------

/// Eine vermessene Ziel-Box.
class ZielBox {
  const ZielBox({required this.schluessel, required this.rect});

  /// Key der Box als Text (z. B. `kiste_10`).
  final String schluessel;

  /// Rechteck auf dem Bildschirm.
  final Rect rect;
}

/// Vermessene Ziel-Boxen eines Minispiels.
class ZielMessung {
  const ZielMessung({required this.name, required this.boxen});

  /// Name der Boxen für Meldungen (z. B. „Kisten“).
  final String name;

  /// Die Boxen, in Leserichtung (oben links → unten rechts).
  final List<ZielBox> boxen;
}

/// Sammelt die Ziel-Boxen mit dem Key-Präfix [praefix] (z. B. `kiste_`),
/// die gerade auf dem Bildschirm stehen.
ZielMessung messeZiele(
  WidgetTester tester,
  String praefix, {
  required String name,
}) {
  final boxen = <ZielBox>[];
  for (final element
      in find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key as ValueKey<String>).value.startsWith('${praefix}_'),
          )
          .evaluate()) {
    final schluessel = (element.widget.key as ValueKey<String>).value;
    boxen.add(
      ZielBox(
        schluessel: schluessel,
        rect: tester.getRect(
          find.byElementPredicate((e) => identical(e, element)),
        ),
      ),
    );
  }
  expect(
    boxen,
    isNotEmpty,
    reason:
        'Auf dem Screen muss es $name mit dem Präfix „${praefix}_“ '
        'geben, sonst prüft diese Messung nichts.',
  );
  boxen.sort((a, b) {
    final d = a.rect.top.compareTo(b.rect.top);
    return d != 0 ? d : a.rect.left.compareTo(b.rect.left);
  });
  return ZielMessung(name: name, boxen: boxen);
}

/// Befunde der Ziel-Boxen gegen Kriterium 15 – leer, wenn sie in Ordnung
/// sind.
///
/// - **Gleich groß:** alle Boxen dieselbe Breite und Höhe ([gleichHoch] auch
///   in der Höhe – die Fächer des Regals steigen bewusst auf und brauchen
///   nur dieselbe Breite).
/// - **Eine Reihe oder ein gleichmäßiges Raster:** Alle Boxen in einer Zeile
///   (gleiche Oberkante), in Leserichtung sortiert, mit gleichen Abständen;
///   oder bei mehr als [jeReihe] Boxen ein Raster aus vollen Reihen gleicher
///   Länge mit gleichen Abständen in beide Richtungen – nie 2 + 1.
/// - **Sichtbar und erreichbar:** jede Box vollständig auf dem Bildschirm.
List<String> zielBefunde(
  ZielMessung m, {
  bool gleichHoch = true,
  int jeReihe = 4,
  double? mindestAbstandZwischen,
}) {
  final befunde = <String>[];
  String dp(double wert) => wert.toStringAsFixed(1);
  final boxen = m.boxen;
  final erste = boxen.first.rect;

  // --- Gleich groß. ---
  for (final b in boxen.skip(1)) {
    if ((b.rect.width - erste.width).abs() > toleranz ||
        (gleichHoch && (b.rect.height - erste.height).abs() > toleranz)) {
      befunde.add(
        '„${b.schluessel}“ ist ${dp(b.rect.width)}×${dp(b.rect.height)} dp '
        'groß, „${boxen.first.schluessel}“ '
        '${dp(erste.width)}×${dp(erste.height)} dp – nicht gleich groß.',
      );
    }
  }

  // --- Reihen (gleiche Oberkante). ---
  final reihen = <List<ZielBox>>[];
  for (final b in boxen) {
    if (reihen.isEmpty ||
        (b.rect.top - reihen.last.first.rect.top).abs() > toleranz) {
      reihen.add([b]);
    } else {
      reihen.last.add(b);
    }
  }
  if (reihen.length == 1) {
    // Eine Reihe: gleiche Abstände, in Leserichtung.
    final abstaende = [
      for (var i = 1; i < boxen.length; i++)
        boxen[i].rect.left - boxen[i - 1].rect.right,
    ];
    for (final (i, a) in abstaende.indexed) {
      if ((a - abstaende.first).abs() > toleranz) {
        befunde.add(
          'Ungleiche Abstände in der Reihe: ${abstaende.map(dp).join(', ')} '
          'dp (zwischen „${boxen[i].schluessel}“ und „${boxen[i + 1].schluessel}“).',
        );
        break;
      }
    }
    if (abstaende.any((a) => a < 0)) {
      befunde.add('Die ${m.name} überlappen sich in der Reihe.');
    }
  } else {
    // Raster: volle Reihen gleicher Länge, gleiche Abstände in beide Richtungen.
    if (boxen.length <= jeReihe) {
      befunde.add(
        '${boxen.length} ${m.name} stehen auf ${reihen.length} Reihen '
        '(${reihen.map((r) => r.length).join(' + ')}) – mit höchstens $jeReihe '
        'Stück ist nur eine Reihe gleichmäßig, nicht 2 + 1.',
      );
    }
    for (final reihe in reihen.take(reihen.length - 1)) {
      if (reihe.length != reihen.first.length) {
        befunde.add(
          'Die Reihen sind unterschiedlich lang '
          '(${reihen.map((r) => r.length).join(' + ')}) – kein gleichmäßiges '
          'Raster.',
        );
        break;
      }
    }
    final abstaende = <double>[];
    for (final reihe in reihen) {
      for (var i = 1; i < reihe.length; i++) {
        abstaende.add(reihe[i].rect.left - reihe[i - 1].rect.right);
      }
    }
    if (abstaende.any((a) => (a - abstaende.first).abs() > toleranz)) {
      befunde.add('Ungleiche horizontale Abstände im Raster.');
    }
    for (final reihe in reihen.skip(1)) {
      final a = reihe.first.rect.left - reihen.first.first.rect.left;
      if (a.abs() > toleranz) {
        befunde.add('Die Reihen des Rasters beginnen nicht untereinander.');
      }
    }
    final zeilenAbstaende = [
      for (var i = 1; i < reihen.length; i++)
        reihen[i].first.rect.top -
            reihen[i - 1].map((b) => b.rect.bottom).reduce(math.max),
    ];
    if (zeilenAbstaende.any(
      (a) => (a - zeilenAbstaende.first).abs() > toleranz,
    )) {
      befunde.add('Ungleiche vertikale Abstände im Raster.');
    }
    if (zeilenAbstaende.any((a) => a < 0)) {
      befunde.add('Die Reihen des Rasters überlappen sich.');
    }
  }

  // --- Mindestabstand der getrennten Boxen (Kriterium 5). ---
  if (mindestAbstandZwischen != null) {
    for (var i = 0; i < boxen.length; i++) {
      for (var j = i + 1; j < boxen.length; j++) {
        final a = abstandZwischen(boxen[i].rect, boxen[j].rect);
        if (a < mindestAbstandZwischen - toleranz) {
          befunde.add(
            '„${boxen[i].schluessel}“ und „${boxen[j].schluessel}“ liegen '
            '${dp(a)} dp auseinander (mindestens ${dp(mindestAbstandZwischen)} '
            'dp, Kriterium 5).',
          );
        }
      }
    }
  }

  return befunde;
}

/// Prüft, dass alle Boxen vollständig auf dem Bildschirm liegen und an ihrer
/// Mitte treffbar sind (ein Tipp bzw. ein fallen gelassenes Stück käme an).
List<String> zielSichtbarkeit(WidgetTester tester, ZielMessung m) {
  final befunde = <String>[];
  final bild = bildschirm(tester);
  for (final b in m.boxen) {
    if (b.rect.left < -toleranz ||
        b.rect.top < -toleranz ||
        b.rect.right > bild.width + toleranz ||
        b.rect.bottom > bild.height + toleranz) {
      befunde.add('„${b.schluessel}“ ragt aus dem Bildschirm: ${b.rect}.');
    }
    final finder = find.byKey(Key(b.schluessel));
    if (finder.hitTestable().evaluate().isEmpty) {
      befunde.add('„${b.schluessel}“ ist an seiner Mitte verdeckt.');
    }
  }
  return befunde;
}

// ---------------------------------------------------------------------------
// Kriterium 5: Blöcke der Bank
// ---------------------------------------------------------------------------

/// Die Blöcke der Bank für die 12-dp-Prüfung: Kopfzeile (Zurück-Kreis und
/// Titel „Bank“), die drei Karten der Szene (Sparziel, Geldsack, Sparschwein),
/// die Startkarte des Minispiels („Sparabenteuer“) und die Kosmo-Leiste.
class BankBloecke {
  const BankBloecke({
    required this.kopfzeile,
    required this.sparziel,
    required this.geldsack,
    required this.schwein,
    required this.startkarte,
    required this.kosmo,
  });

  final Rect kopfzeile;
  final Rect sparziel;
  final Rect geldsack;
  final Rect schwein;
  final Rect? startkarte;
  final Rect kosmo;

  /// Namen und Rechtecke aller Blöcke.
  Map<String, Rect> alle() => {
    'Kopfzeile': kopfzeile,
    'Sparziel-Karte': sparziel,
    'Geldsack': geldsack,
    'Sparschwein-Karte': schwein,
    'Startkarte „Sparabenteuer“': ?startkarte,
    'Kosmo-Leiste': kosmo,
  };
}

/// Sammelt die Blöcke der Bank über ihre sichtbaren Schlüssel. Fehlt die
/// Startkarte (Minispiel nicht angemeldet), bleibt sie weg – alle anderen
/// Blöcke müssen dastehen.
BankBloecke messeBankBloecke(WidgetTester tester) {
  Finder f(String schluessel) => find.byKey(Key(schluessel));
  expect(
    f('ort_zurueck_button'),
    findsOneWidget,
    reason: 'Die Bank hat den Zurück-Kreis der Kopfzeile.',
  );
  final titel = find.text('Bank');
  expect(titel, findsOneWidget, reason: 'Die Bank trägt den Titel „Bank“.');
  expect(f('sparziel_anzeige'), findsOneWidget);
  expect(f('geldsack'), findsOneWidget);
  expect(f('sparschwein_einzahlen'), findsOneWidget);
  expect(f('companion'), findsOneWidget);

  final zurueck = tester.getRect(f('ort_zurueck_button'));
  final titelRect = tester.getRect(titel);
  final kopfzeile = zurueck.expandToInclude(titelRect);

  // Die Karte des Sparschweins: der nächste Padding-Vorfahre des Drop-Ziels
  // ist die Innenraumbreite der Karte (Karte = Padding mit 16 dp rundum).
  final karte = find
      .ancestor(of: f('sparschwein_einzahlen'), matching: find.byType(Padding))
      .first;
  final schwein = tester.getRect(karte);

  final startkarte = f('bank_minigame_karte').evaluate().isEmpty
      ? null
      : tester.getRect(f('bank_minigame_karte'));

  return BankBloecke(
    kopfzeile: kopfzeile,
    sparziel: tester.getRect(f('sparziel_anzeige')),
    geldsack: tester.getRect(f('geldsack')),
    schwein: schwein,
    startkarte: startkarte,
    kosmo: tester.getRect(f('companion')),
  );
}

/// Befunde der Bank-Blöcke gegen Kriterium 5 – leer, wenn alle getrennten
/// Blöcke mindestens [mindestAbstand] dp auseinanderliegen und sich keine
/// überlappen. Blöcke, die übereinander gestapelt sind (Karte in der Szene
/// neben der anderen), zählen alle als getrennt.
List<String> bankBefunde(
  BankBloecke b, {
  double mindestAbstand = mindestAbstand,
}) {
  final befunde = <String>[];
  final bloecke = b.alle().entries.toList();
  String dp(double wert) => wert.toStringAsFixed(1);
  for (var i = 0; i < bloecke.length; i++) {
    for (var j = i + 1; j < bloecke.length; j++) {
      final na = bloecke[i].key;
      final a = bloecke[i].value;
      final nb = bloecke[j].key;
      final c = bloecke[j].value;
      if (ueberlappen(a, c)) {
        befunde.add(
          '$na und $nb überlappen sich '
          '(${a.intersect(c).width.toStringAsFixed(1)}×'
          '${a.intersect(c).height.toStringAsFixed(1)} dp).',
        );
        continue;
      }
      final abstand = abstandZwischen(a, c);
      if (abstand < mindestAbstand - toleranz) {
        befunde.add(
          '$na und $nb liegen nur ${dp(abstand)} dp auseinander '
          '(mindestens ${dp(mindestAbstand)} dp).',
        );
      }
    }
  }
  return befunde;
}
