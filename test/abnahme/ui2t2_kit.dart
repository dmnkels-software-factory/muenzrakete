import 'dart:math' as math;

import 'package:flutter/rendering.dart'
    show InlineSpan, RenderParagraph, TextSpan;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';

import 'ui_kit.dart' show pumpeFuerGolden;

/// Prüfkit für die Abnahme der UI-Überholung 2 – Teil 2 (AP1: Fehlerstil und
/// Screen-Prüfer).
///
/// Die Prüfungen hier sind absichtlich **unabhängig** vom Screen-Prüfer der
/// Entwicklung (`test/helfer/screen_pruefer.dart`) implementiert: Sie gehen
/// selbst durch die `RenderParagraph`-Objekte des gebauten Baums. So dient
/// das Kit zugleich als Gegenprobe, wenn der Prüfer auf den echten Screens
/// läuft: Was das Kit sieht, muss der Prüfer melden.
///
/// Alle Abläufe starten die echte App (`MuenzRaketeApp`) mit Fakes und
/// navigieren wie ein Kind: tippen, ziehen, zurück.

/// Startet die App wie ein Kind sie öffnet. Mit [mitSpielstand] liegt bereits
/// ein Spielstand an ([xp], [levelAufstiegAusstehend]) – die App startet dann
/// direkt in der Spielwelt; sonst in der Charakter-Erstellung.
Future<void> appStarten(
  WidgetTester tester, {
  bool mitSpielstand = false,
  int xp = 0,
  bool levelAufstiegAusstehend = false,
}) async {
  final persistenz = InMemoryPersistence();
  if (mitSpielstand) {
    final stand = GameState(
      persistenz: persistenz,
      xp: xp,
      levelAufstiegAusstehend: levelAufstiegAusstehend,
    );
    await stand.charakterErstellen(const Character());
  }
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: FakeSpeechService(),
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Zieht per Drag-and-drop (Finger) [von] auf [zu].
Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
  final start = tester.getCenter(von);
  final ziel = tester.getCenter(zu);
  await tester.dragFrom(start, ziel - start);
}

/// Ein gebauter Text des aktuellen Baums.
class TextFund {
  const TextFund({
    required this.element,
    required this.paragraph,
    required this.text,
  });

  final Element element;
  final RenderParagraph paragraph;

  /// Klartext (ohne Semantik-Beschriftungen).
  final String text;

  /// Kurzform für Meldungen.
  String get kurz => text.length > 24 ? '${text.substring(0, 24)}…' : text;

  /// Beschreibt jede Unterstreichung, die ein Textstil des Absatzes trägt
  /// (Wurzel-Stil und jeder Span): Art, Farbe, Debug-Label. Leer, wenn keine.
  ///
  /// Flutters Fehlerstil (`_errorTextStyle` in `material/app.dart`) ist eine
  /// gelbe doppelte Unterstreichung mit dem Label „fallback style; consider
  /// putting your text in a Material“ – sie landet im `TextSpan`, den `Text`
  /// aus dem `DefaultTextStyle` baut.
  List<String> unterstreichungen() {
    final befunde = <String>[];
    void besuch(InlineSpan span) {
      final stil = span.style;
      if (stil != null &&
          (stil.decoration?.contains(TextDecoration.underline) ?? false)) {
        befunde.add(
          '${stil.decorationStyle?.name ?? 'einfach'}, '
          '${stil.decorationColor ?? unbekannteFarbe}'
          '${stil.debugLabel == null ? '' : ' – „${stil.debugLabel}“'}',
        );
      }
      if (span is TextSpan) {
        for (final kind in span.children ?? const <InlineSpan>[]) {
          besuch(kind);
        }
      }
    }

    besuch(paragraph.text);
    return befunde;
  }

  /// Hat der Text einen `Material`-Vorfahren (liefert den richtigen
  /// `DefaultTextStyle`, ohne ihn gilt der Fehlerstil)?
  bool hatMaterialVorfahren() {
    var gefunden = false;
    element.visitAncestorElements((vorfahre) {
      if (vorfahre.widget is Material) {
        gefunden = true;
        return false;
      }
      return true;
    });
    return gefunden;
  }

  /// Überschreitet der Text seine `maxLines` (Ellipse, abgeschnittene Zeilen)?
  bool get abgeschnitten => paragraph.didExceedMaxLines;

  /// Bricht der Absatz mitten in einem Wort um? Die Zeilen werden aus den
  /// Auswahl-Boxen von Flutter selbst gelesen (eine Zeile = Boxen mit
  /// gemeinsamem vertikalen Bereich, in Leserichtung); der erste Buchstabe
  /// jeder weiteren Zeile wird über `getPositionForOffset` im Text
  /// aufgesucht – unabhängig vom Verfahren des Screen-Prüfers. Ein Umbruch
  /// gilt als Wortgrenze, wenn davor ein Leerraum, Bindestrich oder
  /// expliziter Zeilenumbruch steht oder danach ein Leerraum folgt.
  /// Abgeschnittene Texte ([abgeschnitten]) haben keine sichtbaren weiteren
  /// Zeilen und gelten hier als nicht umgebrochen.
  bool brichtImWortUm() {
    if (abgeschnitten || text.length < 2) return false;
    final boxen = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: text.length),
    );
    if (boxen.length < 2) return false;
    final zeilenAnfaenge = <int>[];
    var zeileOben = double.infinity;
    var zeileUnten = double.negativeInfinity;
    for (final box in boxen) {
      final mitte = (box.top + box.bottom) / 2;
      if (mitte < zeileOben - 0.5 || mitte > zeileUnten + 0.5) {
        zeilenAnfaenge.add(
          paragraph.getPositionForOffset(Offset(box.left, mitte)).offset,
        );
        zeileOben = box.top;
        zeileUnten = box.bottom;
      } else {
        zeileOben = math.min(zeileOben, box.top);
        zeileUnten = math.max(zeileUnten, box.bottom);
      }
    }
    for (final anfang in zeilenAnfaenge.skip(1)) {
      if (anfang <= 0 || anfang >= text.length) continue;
      final davor = text[anfang - 1];
      final danach = text[anfang];
      if (!_istLeerraum(davor) &&
          !_istTrennstrich(davor) &&
          !_istLeerraum(danach)) {
        return true;
      }
    }
    return false;
  }
}

const String unbekannteFarbe = 'Farbe unverändert';

bool _istLeerraum(String c) => const [0x20, 0x09, 0x00A0, 0x2009, 0x202F]
    .contains(c.codeUnitAt(0));

/// Zeichen, nach denen ein Zeilenwechsel eine Wortgrenze ist: Bindestriche
/// (U+002D, U+2010–U+2014, weicher Trennstrich U+00AD) und explizite
/// Zeilenumbrüche.
bool _istTrennstrich(String c) => const [
  0x0A, 0x0D, 0x2D, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x00AD,
].contains(c.codeUnitAt(0));

/// Alle aktuell gebauten Texte (`RichText` → `RenderParagraph`) mit
/// sichtbarem Inhalt; Offstage-Elemente (verdeckte Routen) ausgenommen.
List<TextFund> sammleTexte(WidgetTester tester) {
  final funde = <TextFund>[];
  for (final element in find.byType(RichText).evaluate()) {
    final ro = element.renderObject;
    if (ro is! RenderParagraph) continue;
    final text = ro.text.toPlainText(includeSemanticsLabels: false);
    if (text.trim().isEmpty) continue;
    funde.add(TextFund(element: element, paragraph: ro, text: text));
  }
  return funde;
}

/// Akzeptanzkriterium 1 (AP1): Kein Text trägt den Fehlerstil von Flutter
/// (gelbe doppelte Unterstreichung), jeder hat einen `Material`-Vorfahren.
///
/// Prüft jeden gebauten Text des aktuellen Screens; [screen] benennt ihn in
/// Meldungen, [mussZeigen] listet Texte, die auf dem Screen sichtbar sein
/// müssen (damit die Prüfung nicht ins Leere läuft – z. B. die HUD-Texte aus
/// dem Issue). Liefert die Zahl der geprüften Texte.
int pruefeKeinFehlerstil(
  WidgetTester tester, {
  required String screen,
  List<String> mussZeigen = const [],
}) {
  final texte = sammleTexte(tester);
  expect(
    texte,
    isNotEmpty,
    reason: 'Auf „$screen“ muss es Texte geben, sonst prüft dieser Test nichts.',
  );
  for (final fund in texte) {
    final unterstreichungen = fund.unterstreichungen();
    expect(
      unterstreichungen,
      isEmpty,
      reason: 'Fehlerstil auf „$screen“: Der Text „${fund.kurz}“ trägt eine '
          'Unterstreichung (${unterstreichungen.join('; ')}).',
    );
    expect(
      fund.hatMaterialVorfahren(),
      isTrue,
      reason: '„${fund.kurz}“ auf „$screen“ hat keinen Material-Vorfahren – '
          'ohne ihn gilt Flutters Fehlerstil.',
    );
  }
  final sichtbar = texte.map((fund) => fund.text).toSet();
  for (final text in mussZeigen) {
    expect(
      sichtbar,
      contains(text),
      reason: '„$screen“ muss den Text „$text“ zeigen.',
    );
  }
  return texte.length;
}

/// Speichert das Bildschirmfoto des aktuellen Screens unter
/// `build/abnahme-bilder/<name>.png`. Entsteht erst nach Ende aller
/// Animationen (Spezifikation: Screenshots nach `pumpAndSettle`), ist aber
/// kein Prüfkriterium – mit `autoUpdateGoldenFiles = true` schreibt der
/// Vergleich die Datei nur.
Future<void> fotografieren(WidgetTester tester, String name) async {
  // Bilder (PNG-Grafiken der App) dekodiert der Test-Runner außerhalb der
  // Fake-Async-Uhr – erst auflösen, dann einen festen Endzustand pumpen.
  await pumpeFuerGolden(tester);
  expect(
    tester.hasRunningAnimations,
    isFalse,
    reason: 'Das Bildschirmfoto „$name“ entsteht erst nach Ende aller '
        'Animationen (z. B. Raketen-Flug der Level-Feier).',
  );
  await expectLater(
    find.byType(MuenzRaketeApp),
    matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
  );
}
