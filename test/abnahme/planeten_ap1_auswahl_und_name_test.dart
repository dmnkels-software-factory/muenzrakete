import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/fortschritts_ring.dart';

import '../helfer/pruefgroessen.dart';
import 'ui2t2_ap8_kit.dart' show toleranz, ueberlappen;
import 'ui_kit.dart'
    show LayoutWaechter, pruefeBedienbarkeit, pruefeKeineUeberlappung;
import 'welten_ap5_kit.dart';

/// Abnahme AP1 (Issue „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“)
/// – der gewählte Planet ist auf einen Blick erkennbar, sein Name steht unter
/// der Reihe.
///
/// - AK1: „Der gewählte Planet hat FortschrittsRing groesse 72, Rahmen
///   AppColors.primaerHell, Breite 4; die nicht gewählten Planeten sind
///   unverändert.“
/// - AK2: „Unter der Planeten-Reihe gibt es genau einen Text mit Key
///   planet_name, Stil AppText.hinweis, Inhalt WeltKatalog.welt(id).name des
///   gewählten Planeten: zu Beginn „MünzRakete“, nach Wahl eines anderen
///   freien Planeten dessen Name.“
/// - AK3: „Bei 891x411 dp und 1280x800 dp gibt es keinen Overflow und keine
///   Überlappung von Planetenkarten, Name und Orten.“
///
/// Gespielt wie ein Kind auf dem Gerät aus dem Issue (Pixel 7 Pro im
/// Querformat, 891×411 dp mit Safe-Area-Insets) und auf dem kleinsten
/// Ziel-Tablet (Fire HD 10 quer, 1280×800 dp mit Systemleisten): App öffnen,
/// Charakter gestalten, Rakete starten, Alter angeben – dann steht das Kind in
/// der Spielwelt, der erste Planet ist gewählt. Ein Kind, das schon gespielt
/// hat (Spielstand auf dem „Gerät“, die bisherige Welt geschafft), tippt den
/// freien Wunschmond an. Gelesen wird, was das Kind sieht: der Namestext
/// unter der Reihe, Ringgröße und Rahmen der Karten im Widget-Baum und ihre
/// Maße auf dem Bildschirm, Rechtecke von Karten, Name und Kacheln. Den
/// Namen nach dem Wechsel bestimmt der Test über
/// `WeltKatalog.welt(id).name`; nur der Anfangswert „MünzRakete“ ist Vorgabe.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;

  /// Die zwei Prüfgrößen des Issues: das kleinste Ziel-Tablet (Fire HD 10
  /// quer, 1280×800 dp mit Systemleisten) und das Pixel 7 Pro im Querformat
  /// (891×411 dp mit Safe-Area-Insets von 47/24/34 dp).
  const List<Pruefgroesse> geraete = [
    Pruefgroesse(
      name: 'tablet_1280x800',
      groesse: Size(1280, 800),
      insets: tabletSystemleistenInsets,
    ),
    Pruefgroesse(
      name: 'pixel_7_pro_891x411',
      groesse: Size(891, 411),
      insets: phoneQuerSafeAreaInsets,
    ),
  ];

  /// Startet den Ablauf auf dem Gerät [geraed] der Zielhardware: Bildschirm
  /// in dp bei DPR 1 mit seinen Systemleisten bzw. Safe-Area-Insets, dazu
  /// „Gerätespeicher“ und Netzwerk-Fänger des Kits.
  Ap5Lauf geraetStarten(WidgetTester tester, Pruefgroesse geraet) {
    final lauf = Ap5Lauf.starten(tester, physisch: geraet.groesse, dpr: 1.0);
    tester.view.padding = FakeViewPadding(
      left: geraet.insets.left,
      top: geraet.insets.top,
      right: geraet.insets.right,
      bottom: geraet.insets.bottom,
    );
    tester.view.viewPadding = tester.view.padding;
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    return lauf;
  }

  /// Der Namestext unter der Planeten-Reihe.
  Finder planetName() => find.byKey(const Key('planet_name'));

  /// Die Ortskacheln, die gerade im Raster stehen (Key `ort_karte_…`) – in
  /// der bisherigen Welt die drei Orte, in einem Planeten ohne Orte keine.
  Finder kacheln() => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key as ValueKey<String>).value.startsWith('ort_karte_'),
  );

  /// Rechtecke aller Kacheln aus [kacheln].
  List<Rect> kachelRechtecke(Ap5Lauf lauf) => [
    for (final element in kacheln().evaluate())
      lauf.rechteck(element),
  ];

  /// Der Fortschrittsring auf der Planeten-Karte an [stelle] (1 = links).
  Finder ringDerKarte(Ap5Lauf lauf, int stelle) => find.descendant(
    of: lauf.planetFinder(stelle),
    matching: find.byType(FortschrittsRing),
  );

  /// Der Rahmen der Karte an [stelle]: die eine Fläche mit einem Rand, falls
  /// die Karte einen trägt – sonst `null`.
  BoxDecoration? rahmenDerKarte(Ap5Lauf lauf, int stelle) {
    final flaechen = find
        .descendant(
          of: lauf.planetFinder(stelle),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).border != null,
          ),
        )
        .evaluate();
    expect(
      flaechen.length,
      lessThanOrEqualTo(1),
      reason:
          'Die Karte an Stelle $stelle trägt höchstens einen Rahmen '
          '(${flaechen.length} Flächen mit Rand).',
    );
    if (flaechen.isEmpty) return null;
    return (flaechen.first.widget as DecoratedBox).decoration as BoxDecoration;
  }

  /// AK2 – genau ein Namestext unter der Reihe: Key `planet_name`, Stil
  /// `AppText.hinweis`, eine Zeile, zentriert, der Name des gewählten
  /// Planeten aus dem Welt-Katalog; sichtbar (vollständig auf dem Bildschirm,
  /// nicht abgeschnitten), unter der Planeten-Reihe und über den Kacheln.
  void pruefeName(Ap5Lauf lauf, {required WeltId gewaehlt, required String wo}) {
    final tester = lauf.tester;
    final erwartet = WeltKatalog.welt(gewaehlt).name;
    expect(
      planetName(),
      findsOneWidget,
      reason: '$wo: Unter der Planeten-Reihe steht genau ein Text mit Key '
          'planet_name (AK2).',
    );
    final text = tester.widget<Text>(planetName());
    expect(
      text.data,
      erwartet,
      reason:
          '$wo: Der Name ist „$erwartet“ – WeltKatalog.welt(${gewaehlt.name})'
          '.name des gewählten Planeten (AK2; gezeigt: „${text.data}“).',
    );
    expect(
      text.style,
      AppText.hinweis,
      reason: '$wo: Der Name steht im Stil AppText.hinweis (AK2).',
    );
    expect(
      text.maxLines,
      1,
      reason: '$wo: Der Name bleibt in einer Zeile.',
    );
    expect(
      text.textAlign,
      TextAlign.center,
      reason: '$wo: Der Name steht zentriert.',
    );
    expect(
      find.text(erwartet),
      findsOneWidget,
      reason: '$wo: „$erwartet“ steht genau einmal auf dem Bildschirm (AK2).',
    );
    final absatz = tester.renderObject<RenderParagraph>(
      find.descendant(of: planetName(), matching: find.byType(RichText)),
    );
    expect(
      absatz.didExceedMaxLines,
      isFalse,
      reason: '$wo: Der Name ist nicht abgeschnitten.',
    );
    final rect = tester.getRect(planetName());
    final bildschirm = Offset.zero & lauf.bildschirm;
    expect(
      rect.left >= bildschirm.left - toleranz &&
          rect.top >= bildschirm.top - toleranz &&
          rect.right <= bildschirm.right + toleranz &&
          rect.bottom <= bildschirm.bottom + toleranz,
      isTrue,
      reason:
          '$wo: Der Name liegt vollständig auf dem Bildschirm '
          '($rect in $bildschirm).',
    );
    expect(
      rect.center.dx,
      closeTo(lauf.bildschirm.width / 2, 1),
      reason: '$wo: Der Name ist auf dem Bildschirm zentriert.',
    );
    final leiste = tester.getRect(find.byKey(const Key('planeten_leiste')));
    expect(
      rect.top,
      greaterThanOrEqualTo(leiste.bottom - toleranz),
      reason:
          '$wo: Der Name beginnt unterhalb der Planeten-Reihe '
          '(${rect.top - leiste.bottom} dp darunter).',
    );
    for (final kachel in kachelRechtecke(lauf)) {
      expect(
        kachel.top,
        greaterThanOrEqualTo(rect.bottom - toleranz),
        reason: '$wo: Die Kachel $kachel beginnt unter dem Namen (AK3).',
      );
    }
  }

  /// AK1 – die Markierung im Widget-Baum und in ihren Maßen auf dem
  /// Bildschirm: Der Ring der Karte an [gewaehlt] hat groesse 72 und einen
  /// Rahmen in AppColors.primaerHell, 4 dp breit; die Ringe aller anderen
  /// Karten behalten groesse 64 und tragen keinen Rahmen.
  void pruefeMarkierung(Ap5Lauf lauf, {required int gewaehlt, required String wo}) {
    final tester = lauf.tester;
    expect(
      lauf.planeten(),
      hasLength(7),
      reason: '$wo: Die Leiste zeigt die sieben Planeten.',
    );
    final ring = ringDerKarte(lauf, gewaehlt);
    expect(ring, findsOneWidget, reason: '$wo: Die gewählte Karte hat einen Ring.');
    expect(
      tester.widget<FortschrittsRing>(ring).groesse,
      72,
      reason:
          '$wo: Der FortschrittsRing des gewählten Planeten (Stelle $gewaehlt) '
          'hat groesse 72 (AK1).',
    );
    expect(
      tester.getSize(ring),
      const Size(72, 72),
      reason:
          '$wo: Der Ring des gewählten Planeten ist auf dem Bildschirm '
          '72 dp groß (AK1).',
    );
    final rahmen = rahmenDerKarte(lauf, gewaehlt);
    expect(
      rahmen,
      isNotNull,
      reason: '$wo: Die gewählte Karte trägt einen Rahmen (AK1).',
    );
    expect(
      rahmen!.border?.top.color,
      AppColors.primaerHell,
      reason: '$wo: Der Rahmen hat die Farbe AppColors.primaerHell (AK1).',
    );
    expect(
      rahmen.border?.top.width,
      4,
      reason: '$wo: Der Rahmen ist 4 dp breit (AK1).',
    );
    for (var stelle = 1; stelle <= 7; stelle++) {
      if (stelle == gewaehlt) continue;
      final ring = ringDerKarte(lauf, stelle);
      expect(ring, findsOneWidget, reason: '$wo: Karte $stelle hat einen Ring.');
      expect(
        tester.widget<FortschrittsRing>(ring).groesse,
        64,
        reason:
            '$wo: Der Ring des nicht gewählten Planeten an Stelle $stelle '
            'bleibt bei groesse 64 (AK1).',
      );
      expect(
        tester.getSize(ring),
        const Size(64, 64),
        reason:
            '$wo: Der Ring des Planeten an Stelle $stelle ist auf dem '
            'Bildschirm 64 dp groß (AK1).',
      );
      expect(
        rahmenDerKarte(lauf, stelle),
        isNull,
        reason:
            '$wo: Der nicht gewählte Planet an Stelle $stelle trägt keinen '
            'Rahmen (AK1).',
      );
    }
  }

  /// AK3 – keine Überlappung von Planetenkarten, Name und Orten: der Name
  /// schneidet keine Karte und keine Kachel, die interaktiven Elemente
  /// überlappen paarweise nicht, jedes ist sichtbar, unverdeckt und mindestens
  /// 48×48 dp groß. Overflow fängt der [LayoutWaechter] des Tests.
  void pruefeLayout(Ap5Lauf lauf, {required String wo}) {
    final tester = lauf.tester;
    final name = tester.getRect(planetName());
    for (final karte in lauf.planeten()) {
      final rect = lauf.rechteck(karte);
      expect(
        ueberlappen(name, rect),
        isFalse,
        reason:
            '$wo: Der Name überlappt keine Planeten-Karte '
            '($name gegenüber $rect; AK3).',
      );
    }
    for (final rect in kachelRechtecke(lauf)) {
      expect(
        ueberlappen(name, rect),
        isFalse,
        reason: '$wo: Der Name überlappt die Kachel $rect nicht (AK3).',
      );
    }
    pruefeKeineUeberlappung(tester);
    pruefeBedienbarkeit(tester);
  }

  for (final geraet in geraete) {
    final auf = 'auf dem ${geraet.name}';

    testWidgets(
      'Kind (7) öffnet die App zum ersten Mal $auf und landet in der '
      'Spielwelt: Unter der Planeten-Reihe steht genau einmal „MünzRakete“ im '
      'Hinweis-Stil, der gewählte Planet trägt den 72-dp-Ring mit hellem '
      '4-dp-Rahmen und ist deutlich größer als die übrigen – nichts '
      'überlappt, nichts läuft über (AK1, AK2, AK3)',
      (tester) async {
        final lauf = geraetStarten(tester, geraet);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        await lauf.neuesKind(7);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Das Kind steht in der Spielwelt.',
        );

        // AK2: Zu Beginn „MünzRakete“ – der Name des gewählten ersten
        // Planeten (WeltKatalog.welt(welt1).name), im Stil AppText.hinweis.
        pruefeName(lauf, gewaehlt: WeltId.welt1, wo: 'Zum Beginn $auf');
        expect(
          tester.widget<Text>(planetName()).data,
          'MünzRakete',
          reason: 'AK2: Zu Beginn zeigt planet_name „MünzRakete“.',
        );

        // AK1: Der erste Planet ist gewählt – 72-dp-Ring, heller Rahmen.
        pruefeMarkierung(lauf, gewaehlt: 1, wo: 'Zum Beginn $auf');

        // AK3: Karten, Name und Orte überlappen nicht, kein Overflow.
        pruefeLayout(lauf, wo: 'Zum Beginn $auf');
        waechter.pruefen();

        await lauf.fotografieren('ap1-planetenname-start-${geraet.name}');
      },
    );

    testWidgets(
      'Kind mit Spielstand, dessen bisherige Welt geschafft ist, öffnet die '
      'App $auf und tippt den freien Wunschmond an: Der Name unter der Reihe '
      'wechselt von „MünzRakete“ zum Namen des Wunschmonds, die Markierung '
      '(72-dp-Ring, heller Rahmen) wandert mit – nichts überlappt, nichts '
      'läuft über (AK1, AK2, AK3)',
      (tester) async {
        final lauf = geraetStarten(tester, geraet);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.hauptdateiSchreiben(lauf.altstand());
        await lauf.bestandskindOeffnen(9);

        // Der Wunschmond (Stelle 2) ist frei; gewählt ist noch die bisherige
        // Welt mit ihrem Namen darunter.
        expect(
          lauf.schlossAn(2),
          findsNothing,
          reason: 'Mit der bisherigen Welt geschafft ist der Wunschmond frei.',
        );
        pruefeName(lauf, gewaehlt: WeltId.welt1, wo: 'Vor der Wahl $auf');
        pruefeMarkierung(lauf, gewaehlt: 1, wo: 'Vor der Wahl $auf');

        // Das Kind tippt den Wunschmond an.
        await lauf.planetAntippen(2);

        // AK2: Der Name unter der Reihe ist jetzt der des Wunschmonds –
        // aus dem Welt-Katalog, nicht mehr „MünzRakete“.
        pruefeName(lauf, gewaehlt: WeltId.wunschmond, wo: 'Nach der Wahl $auf');
        expect(
          tester.widget<Text>(planetName()).data,
          isNot('MünzRakete'),
          reason: 'AK2: Nach der Wahl eines anderen freien Planeten ist dessen '
              'Name gezeigt, nicht mehr „MünzRakete“.',
        );

        // AK1: Die Markierung ist mitgewechselt – Wunschmond 72 mit Rahmen,
        // die bisherige Welt wieder 64 ohne Rahmen.
        pruefeMarkierung(lauf, gewaehlt: 2, wo: 'Nach der Wahl $auf');

        // AK3: Auch nach dem Wechsel überlappt nichts, kein Overflow.
        pruefeLayout(lauf, wo: 'Nach der Wahl $auf');
        waechter.pruefen();

        await lauf.fotografieren('ap1-planetenname-wechsel-${geraet.name}');
      },
    );
  }

  testWidgets(
    'Kind (7) spielt auf dem Fire HD 10 die drei Orte der bisherigen Welt, '
    'bis der Wunschmond frei ist, und tippt ihn an: Der Name unter der Reihe '
    'wechselt zum Wunschmond und die Markierung wandert mit (AK1, AK2)',
    (tester) async {
      final lauf = geraetStarten(tester, geraete.first);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await lauf.neuesKind(7);

      // Drei Orte spielen, wie das Kind sie spielt; nach jedem Ort steht es
      // wieder in der Übersicht, der gewählte Planet ist unverändert.
      for (final ortSpielen in [
        lauf.sparabenteuerSpielen,
        lauf.einkaufsladenSpielen,
        lauf.geldstadtSpielen,
      ]) {
        await ortSpielen();
        await lauf.levelFeierWegWennDa();
        // Mit dem dritten Ort feiert die App den Abschluss der Welt; die
        // Feier endet von selbst, danach ist die Übersicht wieder bedienbar.
        await lauf.pumpenBisFeierWeg(tester);
        pruefeName(lauf, gewaehlt: WeltId.welt1, wo: 'Nach einem Ort');
      }
      expect(
        lauf.schlossAn(2),
        findsNothing,
        reason: 'Nach drei geschafften Orten ist der Wunschmond frei.',
      );

      // Das Kind tippt den freien Wunschmond an.
      await lauf.planetAntippen(2);
      pruefeName(lauf, gewaehlt: WeltId.wunschmond, wo: 'Nach der Wahl');
      pruefeMarkierung(lauf, gewaehlt: 2, wo: 'Nach der Wahl');
      pruefeLayout(lauf, wo: 'Nach der Wahl');
      waechter.pruefen();

      await lauf.fotografieren('ap1-planetenname-wechsel-nach-drei-orten');
    },
  );
}

/// Pumpt die Übersicht weiter, bis eine Feier zum Abschluss der Welt (die mit
/// dem dritten geschafften Ort erscheint) von selbst vorbei ist – ohne
/// Antippen, wie es das Kind erlebt.
extension on Ap5Lauf {
  Future<void> pumpenBisFeierWeg(WidgetTester tester) async {
    for (var i = 0; i < 100 && sichtbar('welt_feier'); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(
      sichtbar('welt_feier'),
      isFalse,
      reason: 'Die Feier zum Abschluss der Welt ist vorbei.',
    );
    expect(
      sichtbar('welt_zurueck_button'),
      isTrue,
      reason: 'Das Kind steht wieder in der Übersicht.',
    );
  }
}
