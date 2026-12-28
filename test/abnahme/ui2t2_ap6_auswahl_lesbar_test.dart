import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import 'ui_kit.dart';
import 'ui2t2_kit.dart';

/// Abnahme der UI-Überholung 2 – Teil 2, AP6: Auswahl lesbar.
///
/// Akzeptanzkriterium 9: „In der Charakter-Erstellung ist jede Auswahl
/// vollständig lesbar.“ [test]
///
/// Anforderung 9 der Spezifikation: „Jede Auswahl (Frisur, Gesicht) ist
/// vollständig lesbar. Blättern mit Pfeilen und fester Breite von 250 dp
/// entfällt.“ Maßstab ist der Entwurf `01_charakter_hoch.png` /
/// `01_charakter_quer.png`: zwei Gruppen „Frisur“ (Kurz, Lang, Locken, Zöpfe)
/// und „Gesicht“ (Rund, Oval, Eckig), jede Option ein eigener Chip unter
/// dem Gruppennamen, darüber die Live-Vorschau.
///
/// Gespielter Ablauf wie für ein Kind, in allen vier Prüfgrößen:
///
/// 1. App zum ersten Mal öffnen → die Gestaltung steht direkt da.
/// 2. Jede Auswahl steht vollständig lesbar da – von außen am Bild gemessen,
///    ohne Annahmen über den Aufbau: Das ganze Wort steht da (kein „…“,
///    kein Rest wie „Rundes G“), in einer Zeile, es passt in seine Box, es
///    liegt vollständig im Bild und innerhalb jedes Vorfahren (kein Vorfahr
///    schneidet es ab), es ist treffbar (nicht verdeckt), es hat eine für
///    Kinder lesbare Größe, und das antippbare Element darunter ist ein
///    Chip von mindestens 48 dp (Entwurf: Pille, mindestens 48 dp hoch).
/// 3. Keine Pfeile mehr: Jede Option ist ohne Blättern sichtbar.
/// 4. Die Chips der Gruppe „Frisur“ stehen unter deren Namen, die der
///    Gruppe „Gesicht“ unter deren Namen – wie im Entwurf.
/// 5. Der Rest des Screens ist ebenfalls nicht abgeschnitten, alle
///    Bedienelemente sind sichtbar, unverdeckt, ≥ 48 dp, ohne Überlappung.
/// 6. Tippen: jede Auswahl antippen → die Vorschau zeigt sofort genau diese
///    Option; alle Optionen sind erreichbar und verschieden.
/// 7. „Fertig – los geht's!“ → in der Spielwelt trägt die Figur die
///    gewählte Frisur und das gewählte Gesicht.
///
/// Bildschirmfotos (kein Prüfkriterium) landen in `build/abnahme-bilder/`:
/// die Erstellung in allen vier Prüfgrößen, dazu nach der Auswahl und in
/// der Spielwelt (kleinste Prüfgröße).
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  /// Die Auswahlen des Entwurfs `01_charakter_*`, in der Reihenfolge des
  /// Entwurfs.
  const frisurAuswahl = ['Kurz', 'Lang', 'Locken', 'Zöpfe'];
  const gesichtAuswahl = ['Rund', 'Oval', 'Eckig'];

  /// Pfeil-Symbole, mit denen früher durch die Optionen geblättert wurde –
  /// seit AP6 gehört jede Option auf den Screen (Anforderung 9). Material-
  /// Icons genauso wie die eigenen Pfeil-Symbole der App (`SymbolBild`).
  const pfeile = [
    Icons.arrow_forward,
    Icons.arrow_back,
    Icons.arrow_right_alt,
    Icons.chevron_left,
    Icons.chevron_right,
    Icons.navigate_before,
    Icons.navigate_next,
    Icons.keyboard_arrow_left,
    Icons.keyboard_arrow_right,
    Icons.keyboard_double_arrow_right,
  ];
  const symbolPfeile = [
    Symbol.pfeilRechts,
    Symbol.pfeilRechtsAktion,
    Symbol.pfeilLinks,
    Symbol.pfeilRunter,
  ];

  /// Untergrenze für eine lesbare Schrift: Die Spezifikation hält 14 dp für
  /// lesbar (Unterzeile der Ortskacheln, 14 dp).
  const double mindestSchriftGroesse = 14;

  /// Kantentoleranz in dp.
  const double toleranz = 0.5;

  Rect bildschirm(WidgetTester tester) =>
      Offset.zero &
      (tester.view.physicalSize / tester.view.devicePixelRatio);

  /// Liegt [innen] vollständig in [außen]?
  bool enthaelt(Rect aussen, Rect innen) =>
      aussen.left <= innen.left &&
      aussen.top <= innen.top &&
      aussen.right >= innen.right &&
      aussen.bottom >= innen.bottom;

  /// Anzahl Zeilen eines Absatzes, über die Einfügemarke je Zeichen gemessen
  /// (springt die Marke zwischen zwei Zeichen in eine neue Zeile, beginnt
  /// dort eine weitere Zeile).
  int zeilen(RenderParagraph absatz) {
    final text = absatz.text.toPlainText(includeSemanticsLabels: false);
    var zeilenZahl = 1;
    double? letzteY;
    for (var i = 0; i < text.length; i++) {
      final y = absatz.getOffsetForCaret(TextPosition(offset: i), Rect.zero).dy;
      if (letzteY != null && (y - letzteY).abs() > 0.5) zeilenZahl++;
      letzteY = y;
    }
    return zeilenZahl;
  }

  /// Der Charakter, den die Live-Vorschau gerade zeigt – genau das, was
  /// gemalt wird.
  Character vorschau(WidgetTester tester) => tester
      .widget<CharacterView>(find.byKey(const Key('charakter_vorschau')))
      .character;

  /// Globales Rechteck eines Renderkastens (enthält Transformationen wie
  /// eine Skalierung des Panels); `null` bei unendlichen Maßen.
  Rect? globalesRect(RenderObject kasten) {
    if (kasten is! RenderBox) return null;
    final rect = MatrixUtils.transformRect(
      kasten.getTransformTo(null),
      Offset.zero & kasten.size,
    );
    return rect.isFinite ? rect : null;
  }

  /// Das äußerste interaktive Element, unter dessen Fläche [punkt] liegt.
  InteraktivElement? elementUnter(
    List<InteraktivElement> ziele,
    Offset punkt,
  ) {
    for (final ziel in ziele.reversed) {
      if (ziel.rect.contains(punkt)) return ziel;
    }
    return null;
  }

  /// Ein Auswahl-Text vollständig lesbar (Schritt 2).
  void pruefeLesbar(
    WidgetTester tester,
    String label, {
    required String gruppe,
    required List<InteraktivElement> ziele,
  }) {
    final wo = '„$gruppe“ → „$label“';
    final text = find.text(label);
    expect(
      text,
      findsOneWidget,
      reason: '$wo: Die Auswahl steht mit ihrem ganzen Namen auf dem '
          'Bildschirm (Entwurf 01_charakter_*).',
    );

    // Der gezeichnete Absatz des Textes (`Text` baut `Semantics` →
    // `RichText`); Rechtecke werden am Absatz gemessen.
    final absatzFinder = find.descendant(
      of: text,
      matching: find.byType(RichText),
    );
    expect(
      absatzFinder,
      findsOneWidget,
      reason: '$wo: Der Text wird als einen Absatz gezeichnet.',
    );
    final absatz = tester.renderObject<RenderParagraph>(absatzFinder);
    final klartext = absatz.text.toPlainText(includeSemanticsLabels: false);
    expect(
      klartext,
      label,
      reason: '$wo: Es steht das ganze Wort da, nicht „$klartext“ '
          '(abgekürzt, „…“).',
    );
    expect(
      absatz.didExceedMaxLines,
      isFalse,
      reason: '$wo: Der Text ist nicht mit Ellipse abgekürzt (vorher: '
          '„Gesicht: Rundes G…“).',
    );
    expect(
      zeilen(absatz),
      1,
      reason: '$wo: Der Name steht in einer Zeile.',
    );
    expect(
      absatz.textSize.width,
      lessThanOrEqualTo(absatz.size.width + toleranz),
      reason: '$wo: Der Text (${absatz.textSize.width} dp) ist breiter als '
          'seine Box (${absatz.size.width} dp) – er würde am Boxrand '
          'abgeschnitten.',
    );
    expect(
      absatz.textSize.height,
      lessThanOrEqualTo(absatz.size.height + toleranz),
      reason: '$wo: Der Text ist höher als seine Box.',
    );
    expect(
      absatz.size.height,
      greaterThan(0),
      reason: '$wo: Der Text hat eine sichtbare Höhe.',
    );

    final textRect = tester.getRect(absatzFinder);
    final rand = bildschirm(tester);
    expect(
      enthaelt(rand.inflate(toleranz), textRect),
      isTrue,
      reason: '$wo: Der Text liegt nicht vollständig im Bild ($textRect, '
          'Bild: $rand).',
    );

    // Für Kinder lesbare Größe: die Schrift, die wirklich auf dem Bild
    // steht (eine Skalierung des Panels mitgerechnet).
    final schriftGroesse = absatz.text.style?.fontSize;
    expect(
      schriftGroesse,
      isNotNull,
      reason: '$wo: Der Text hat eine Schriftgröße.',
    );
    final effektiv = textRect.height / absatz.size.height * schriftGroesse!;
    expect(
      effektiv,
      greaterThanOrEqualTo(mindestSchriftGroesse),
      reason: '$wo: Die Schrift steht nur $effektiv dp groß auf dem Bild – '
          'kleiner als $mindestSchriftGroesse dp ist für Kinder nicht '
          'lesbar.',
    );

    // Kein Vorfahr schneidet den Text ab (Beschnitt am Rand eines
    // Vorfahren, z. B. eines fest breiten Felds).
    var vorfahre = absatz.parent;
    final schneidende = <String>[];
    while (vorfahre != null) {
      final rect = globalesRect(vorfahre);
      if (rect != null && !enthaelt(rect.inflate(toleranz), textRect)) {
        schneidende.add(
          '${vorfahre.runtimeType} $rect enthält den Text $textRect nicht',
        );
      }
      vorfahre = vorfahre.parent;
    }
    expect(
      schneidende,
      isEmpty,
      reason: '$wo: Ein Vorfahr ist kleiner als der Text – er könnte ihn '
          'abschneiden: ${schneidende.join('; ')}.',
    );

    // Treffbar: Nichts liegt über dem Text; das Element darunter ist der
    // Chip (Fläche ≥ 48 × 48 dp, Entwurf: Pille mit mindestens 48 dp Höhe).
    expect(
      text.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Text ist an seiner Mitte verdeckt – ein Tippen '
          'träfe ihn nicht.',
    );
    final chip = elementUnter(ziele, textRect.center);
    expect(
      chip,
      isNotNull,
      reason: '$wo: Unter dem Text liegt kein antippbares Element – die '
          'Auswahl ließe sich nicht wählen.',
    );
    expect(
      enthaelt(chip!.rect.inflate(toleranz), textRect),
      isTrue,
      reason: '$wo: Der Text ragt aus seinem Chip heraus '
          '(Text $textRect, Chip ${chip.rect}).',
    );
    expect(
      chip.finder.hitTestable(),
      findsOneWidget,
      reason: '${chip.name} ist an seiner Mitte verdeckt.',
    );
    expect(
      chip.rect.height,
      greaterThanOrEqualTo(touchMinimum),
      reason: '$wo: Der Chip ist nur ${chip.rect.height} dp hoch – der '
          'Entwurf verlangt mindestens $touchMinimum dp.',
    );
    expect(
      chip.rect.width,
      greaterThanOrEqualTo(touchMinimum),
      reason: '$wo: Der Chip ist nur ${chip.rect.width} dp breit – '
          'mindestens $touchMinimum dp.',
    );
  }

  /// Alle sichtbaren Texte des Screens: kein Abschneiden (Schritt 5).
  void pruefeKeinTextAbgeschnitten(WidgetTester tester, String screen) {
    final texte = sammleTexte(tester);
    expect(texte, isNotEmpty, reason: 'Auf „$screen“ steht Text.');
    for (final fund in texte) {
      final p = fund.paragraph;
      expect(
        fund.abgeschnitten,
        isFalse,
        reason: '„$screen“: „${fund.kurz}“ ist abgeschnitten '
            '(maxLines überschritten).',
      );
      expect(
        fund.text,
        isNot(contains('…')),
        reason: '„$screen“: „${fund.kurz}“ trägt eine Ellipse.',
      );
      expect(
        p.textSize.width,
        lessThanOrEqualTo(p.size.width + toleranz),
        reason: '„$screen“: „${fund.kurz}“ ist breiter als seine Box – '
            'es würde am Boxrand abgeschnitten.',
      );
    }
  }

  /// Schritt 4: Die Auswahlen stehen unter dem Namen ihrer Gruppe.
  void pruefeGruppenZuordnung(WidgetTester tester) {
    final nameFrisur = tester.getRect(find.text('Frisur'));
    final nameGesicht = tester.getRect(find.text('Gesicht'));
    final reihen = <String, Set<double>>{};
    for (final (gruppe, name, auswahl) in [
      ('Frisur', nameFrisur, frisurAuswahl),
      ('Gesicht', nameGesicht, gesichtAuswahl),
    ]) {
      for (final label in auswahl) {
        final rect = tester.getRect(find.text(label));
        expect(
          rect.top,
          greaterThanOrEqualTo(name.bottom - toleranz),
          reason: '„$label“ steht unter dem Gruppennamen „$gruppe“ '
              '(Text $rect, Name $name).',
        );
        reihen.putIfAbsent(gruppe, () => <double>{}).add(rect.top);
      }
    }
    expect(
      reihen['Frisur'],
      hasLength(1),
      reason: 'Die Frisur-Auswahlen stehen in einer Reihe.',
    );
    expect(
      reihen['Gesicht'],
      hasLength(1),
      reason: 'Die Gesicht-Auswahlen stehen in einer Reihe.',
    );
    expect(
      reihen['Frisur']!.first,
      lessThanOrEqualTo(nameGesicht.top),
      reason: 'Die Frisur-Auswahlen stehen über dem Gruppennamen '
          '„Gesicht“.',
    );
  }

  for (final groesse in pruefgroessen) {
    // Fotos: die Erstellung in jeder Prüfgröße; nach der Auswahl und in der
    // Spielwelt nur in der kleinsten (zusammen sechs Bilder).
    final klein = groesse.groesse == const Size(800, 1280);

    testWidgets(
      'AK9 Auswahl lesbar: Erster Start → jede Frisur- und Gesicht-Auswahl steht vollständig lesbar da → tippen, die Vorschau folgt → Fertig → eigene Figur in der Spielwelt — ${groesse.name}',
      (tester) async {
        alsAufloesung(tester, groesse.groesse);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        // 1. Erster Start ohne Spielstand: die Gestaltung steht direkt da,
        //    alle Animationen sind vorbei, die Grafiken sind geladen.
        await appStarten(tester);
        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsOneWidget,
          reason: 'Ohne Spielstand beginnt die App in der Charakter-'
              'Erstellung.',
        );
        await pumpeFuerGolden(tester);

        // 3. Keine Pfeile: Jede Option ist ohne Blättern zu sehen.
        for (final pfeil in pfeile) {
          expect(
            find.byIcon(pfeil),
            findsNothing,
            reason: 'Der Screen zeigt einen Pfeil ($pfeil) – seit AP6 wird '
                'nicht mehr durch die Optionen geblättert, jede steht als '
                'eigene Auswahl da.',
          );
        }
        for (final pfeil in symbolPfeile) {
          expect(
            symbol(pfeil),
            findsNothing,
            reason: 'Der Screen zeigt ein eigenes Pfeil-Symbol ($pfeil) – '
                'seit AP6 wird nicht mehr durch die Optionen geblättert, '
                'jede steht als eigene Auswahl da.',
          );
        }

        // 2. Jede Auswahl vollständig lesbar – die Namen aus dem Entwurf.
        var ziele = sammleInteraktive(tester);
        expect(
          ziele,
          isNotEmpty,
          reason: 'Auf der Erstellung gibt es Bedienelemente.',
        );
        for (final label in frisurAuswahl) {
          pruefeLesbar(tester, label, gruppe: 'Frisur', ziele: ziele);
        }
        for (final label in gesichtAuswahl) {
          pruefeLesbar(tester, label, gruppe: 'Gesicht', ziele: ziele);
        }
        pruefeGruppenZuordnung(tester);

        // 5. Der Rest des Screens: kein abgeschnittener Text, jedes
        //    Bedienelement sichtbar, unverdeckt, ≥ 48 dp, keine Überlappung.
        pruefeKeinTextAbgeschnitten(tester, 'Charakter-Erstellung');
        pruefeBedienbarkeit(tester);
        pruefeKeineUeberlappung(tester);

        await fotografieren(
          tester,
          'ap6-charakter-erstellung-${groesse.name}',
        );

        // 6. Tippen: Jede Auswahl der Reihe nach – die Vorschau zeigt sofort
        //    genau diese Option; alle Optionen sind verschieden erreichbar.
        final geseheneFrisuren = <Frisur>{};
        for (final label in frisurAuswahl) {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          final frisur = vorschau(tester).frisur;
          expect(
            frisur.kurzLabel,
            label,
            reason: 'Nach dem Tippen auf „$label“ zeigt die Vorschau die '
                'Frisur „$label“ (${frisur.label}).',
          );
          geseheneFrisuren.add(frisur);
        }
        expect(
          geseheneFrisuren,
          Frisur.values.toSet(),
          reason: 'Über die Chips sind alle Frisuren erreichbar, jeder Chip '
              'eine andere.',
        );
        final geseheneGesichter = <Gesichtsform>{};
        for (final label in gesichtAuswahl) {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          final gesicht = vorschau(tester).gesichtsform;
          expect(
            gesicht.kurzLabel,
            label,
            reason: 'Nach dem Tippen auf „$label“ zeigt die Vorschau das '
                'Gesicht „$label“ (${gesicht.label}).',
          );
          geseheneGesichter.add(gesicht);
        }
        expect(
          geseheneGesichter,
          Gesichtsform.values.toSet(),
          reason: 'Über die Chips sind alle Gesichter erreichbar, jeder '
              'Chip eine andere.',
        );

        // Auch nach der Auswahl (aktive Chips) bleibt alles lesbar.
        ziele = sammleInteraktive(tester);
        for (final label in frisurAuswahl) {
          pruefeLesbar(tester, label, gruppe: 'Frisur', ziele: ziele);
        }
        for (final label in gesichtAuswahl) {
          pruefeLesbar(tester, label, gruppe: 'Gesicht', ziele: ziele);
        }

        final gewaehlt = vorschau(tester);
        expect(gewaehlt.frisur, Frisur.zipfel,
            reason: 'Zuletzt wurde „Zöpfe“ gewählt.');
        expect(gewaehlt.gesichtsform, Gesichtsform.eckig,
            reason: 'Zuletzt wurde „Eckig“ gewählt.');
        if (klein) {
          await fotografieren(
            tester,
            'ap6-charakter-ausgewaehlt-${groesse.name}',
          );
        }

        // 7. Fertig – los geht's!: In der Spielwelt trägt die Figur die
        //    gewählte Frisur und das gewählte Gesicht.
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await alterBeantworten(tester, 7);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach „Fertig – los geht\'s!“ steht das Kind in der '
              'Spielwelt.',
        );
        final figur = tester
            .widget<CharacterView>(find.byKey(const Key('charakter_figur')))
            .character;
        expect(
          figur,
          gewaehlt,
          reason: 'Die Figur in der Spielwelt zeigt die gewählte Frisur '
              'und das gewählte Gesicht.',
        );
        if (klein) {
          await fotografieren(
            tester,
            'ap6-spielwelt-mit-auswahl-${groesse.name}',
          );
        }

        waechter.pruefen();
      },
    );
  }
}
