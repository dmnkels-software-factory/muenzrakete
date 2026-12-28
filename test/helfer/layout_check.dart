import 'dart:math' as math;

import 'package:flutter/rendering.dart'
    show MatrixUtils, RenderBox, RenderObject, RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/widgets/dialog_karte.dart';

import 'pruefgroessen.dart';

/// Kantentoleranz der Layout- und Überlappungsprüfungen in dp:
/// Reine Kantenberührung (≤ 0,5 dp) gilt nicht als Überlappung (Entwurf
/// Abschnitt 7: „nur Randberührung gilt nicht als Überlappung“).
const double layoutCheckToleranz = 0.5;

/// Tablet-Hochformat-Prüfgrößen mit Systemleisten (oben 32, unten 48 dp wie in
/// #27 / `test/abnahme/ui_kit.dart`). Sie leben bewusst hier statt in
/// `test/helfer/pruefgroessen.dart`, damit die reine Querformat-Prüfliste dort
/// unverändert bleibt.
const Pruefgroesse tabletHochKlein = Pruefgroesse(
  name: 'tablet_hoch_800x1280',
  groesse: Size(800, 1280),
  insets: tabletSystemleistenInsets,
);

/// Größtes Tablet im Hochformat mit Systemleisten (oben 32, unten 48 dp).
const Pruefgroesse tabletHochGross = Pruefgroesse(
  name: 'tablet_hoch_1200x1920',
  groesse: Size(1200, 1920),
  insets: tabletSystemleistenInsets,
);

/// Kleinstes Tablet im Querformat mit Systemleisten (oben 32, unten 48 dp).
const Pruefgroesse tabletQuerKleinMitInsets = Pruefgroesse(
  name: 'tablet_quer_1280x800',
  groesse: Size(1280, 800),
  insets: tabletSystemleistenInsets,
);

/// Größtes Tablet im Querformat mit Systemleisten (oben 32, unten 48 dp).
const Pruefgroesse tabletQuerGrossMitInsets = Pruefgroesse(
  name: 'tablet_quer_1920x1200',
  groesse: Size(1920, 1200),
  insets: tabletSystemleistenInsets,
);

/// Alle sieben Prüfgrößen aus UI-Überholung 2, Teil 3: die vier Tablet-Größen
/// aus #27 (mit Systemleisten 0/32/48 dp) plus die drei Phone-Quer-Größen
/// (844×390, 926×428, 736×414 dp mit Safe-Area-Insets 47/24/34 dp).
const List<Pruefgroesse> siebenPruefgroessen = [
  tabletHochKlein,
  tabletHochGross,
  tabletQuerKleinMitInsets,
  tabletQuerGrossMitInsets,
  phoneQuer844,
  phoneQuer926,
  phoneQuer736,
];

/// Ob [pruefgroesse] eine der drei Phone-Quer-Größen ist.
bool istPhoneQuerGroesse(Pruefgroesse pruefgroesse) =>
    phoneQuerGroessen.any((g) => g.name == pruefgroesse.name);

/// Stellt die [pruefgroesse] samt Safe-Area-Insets (`padding` und `viewPadding`)
/// bei `devicePixelRatio = 1.0` am [tester] ein und registriert die
/// Zurücksetzung im Tear-down.
void setzePruefViewport(
  WidgetTester tester,
  Pruefgroesse pruefgroesse, {
  EdgeInsets? insets,
}) {
  final effektiv = insets ?? pruefgroesse.insets;
  final viewPadding = FakeViewPadding(
    left: effektiv.left,
    top: effektiv.top,
    right: effektiv.right,
    bottom: effektiv.bottom,
  );
  tester.view.physicalSize = pruefgroesse.groesse;
  tester.view.devicePixelRatio = 1.0;
  tester.view.padding = viewPadding;
  tester.view.viewPadding = viewPadding;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

// ---------------------------------------------------------------------------
// Reine Geometrie- und Prüffunktionen (ohne Widget-Baum unit-testbar)
// ---------------------------------------------------------------------------

/// Schneiden sich [a] und [b] sichtbar um mehr als [toleranz] in beiden Achsen?
///
/// Reine Randberührung (z. B. `a.right == b.left` oder `a.bottom == b.top`)
/// und Schnitte ≤ [toleranz] liefern `false` (Entwurf Abschnitt 7).
bool rechteckeUeberlappen(
  Rect a,
  Rect b, {
  double toleranz = layoutCheckToleranz,
}) {
  if (a.isEmpty || b.isEmpty) return false;
  final schnitt = a.intersect(b);
  return !schnitt.isEmpty &&
      schnitt.width > toleranz &&
      schnitt.height > toleranz;
}

/// Berühren sich [a] und [b] nur am Rand (oder an einer Ecke) innerhalb von
/// [toleranz], ohne sich sichtbar zu überlappen?
bool istRandberuehrung(
  Rect a,
  Rect b, {
  double toleranz = layoutCheckToleranz,
}) {
  if (a.isEmpty || b.isEmpty) return false;
  if (rechteckeUeberlappen(a, b, toleranz: toleranz)) return false;
  final dx = math.max(0.0, math.max(b.left - a.right, a.left - b.right));
  final dy = math.max(0.0, math.max(b.top - a.bottom, a.top - b.bottom));
  return dx <= toleranz && dy <= toleranz;
}

/// Liegt [innen] mit allen vier Kanten innerhalb von [aussen] (mit [toleranz])?
bool liegtVollstaendigIn(
  Rect innen,
  Rect aussen, {
  double toleranz = layoutCheckToleranz,
}) =>
    innen.left >= aussen.left - toleranz &&
    innen.top >= aussen.top - toleranz &&
    innen.right <= aussen.right + toleranz &&
    innen.bottom <= aussen.bottom + toleranz;

/// Prüft als reine Funktion, ob nicht bedienbare Elemente (z. B. Hinweis-Leiste,
/// Rakete/Maskottchen, Fortschritts-Chip, HUD-Chips) eines der [ziele] (z. B.
/// Kisten, Fächer, Münzen, Knöpfe, Dialog-Elemente) oder – bei
/// [paarweiseNichtBedienbar] – einander überlappen (Akzeptanzkriterium 10).
///
/// Paare in [erlaubtePaare] (symmetrisch ausgewertet) sowie identische Namen
/// werden übersprungen (z. B. eine Leiste gegen ihr eigenes inneres `InkWell`).
List<String> ueberlappungsCheckNichtBedienbar({
  required Map<String, Rect> nichtBedienbar,
  required Map<String, Rect> ziele,
  bool paarweiseNichtBedienbar = true,
  bool paarweiseZiele = false,
  Set<(String, String)> erlaubtePaare = const {},
  double toleranz = layoutCheckToleranz,
}) {
  bool erlaubt(String a, String b) =>
      a == b ||
      erlaubtePaare.contains((a, b)) ||
      erlaubtePaare.contains((b, a));

  final befunde = <String>[];
  final gemeldet = <String>{};

  void pruefePaar(String nameA, Rect rectA, String nameB, Rect rectB) {
    if (erlaubt(nameA, nameB)) return;
    final schluessel = nameA.compareTo(nameB) <= 0
        ? '$nameA ↔ $nameB'
        : '$nameB ↔ $nameA';
    if (!gemeldet.add(schluessel)) return;
    if (!rechteckeUeberlappen(rectA, rectB, toleranz: toleranz)) return;
    final schnitt = rectA.intersect(rectB);
    befunde.add(
      'Überlappung: $nameA ↔ $nameB '
      '(${schnitt.width.toStringAsFixed(1)}×${schnitt.height.toStringAsFixed(1)} dp; '
      '$rectA ∩ $rectB).',
    );
  }

  for (final quelle in nichtBedienbar.entries) {
    for (final ziel in ziele.entries) {
      pruefePaar(quelle.key, quelle.value, ziel.key, ziel.value);
    }
  }

  if (paarweiseNichtBedienbar) {
    final liste = nichtBedienbar.entries.toList();
    for (var i = 0; i < liste.length; i++) {
      for (var j = i + 1; j < liste.length; j++) {
        pruefePaar(liste[i].key, liste[i].value, liste[j].key, liste[j].value);
      }
    }
  }

  if (paarweiseZiele) {
    final liste = ziele.entries.toList();
    for (var i = 0; i < liste.length; i++) {
      for (var j = i + 1; j < liste.length; j++) {
        pruefePaar(liste[i].key, liste[i].value, liste[j].key, liste[j].value);
      }
    }
  }

  return befunde;
}

/// Prüft als reine Funktion, ob das [kistenRaster] oberhalb der [hinweisLeiste]
/// endet (`kistenRaster.bottom <= hinweisLeiste.top + toleranz`) und sie nicht
/// überlappt (Akzeptanzkriterium 1 und 10).
List<String> kistenUeberLeisteCheck({
  required Rect kistenRaster,
  required Rect hinweisLeiste,
  double toleranz = layoutCheckToleranz,
}) {
  final befunde = <String>[];
  if (rechteckeUeberlappen(kistenRaster, hinweisLeiste, toleranz: toleranz)) {
    final schnitt = kistenRaster.intersect(hinweisLeiste);
    befunde.add(
      'Überlappung: Kisten-Raster ↔ Hinweis-Leiste '
      '(${schnitt.width.toStringAsFixed(1)}×${schnitt.height.toStringAsFixed(1)} dp; '
      '$kistenRaster ∩ $hinweisLeiste).',
    );
  }
  if (kistenRaster.bottom > hinweisLeiste.top + toleranz) {
    befunde.add(
      'Kisten-Raster endet bei y=${kistenRaster.bottom.toStringAsFixed(1)}, '
      'Hinweis-Leiste beginnt bei y=${hinweisLeiste.top.toStringAsFixed(1)} '
      '(überragt um ${(kistenRaster.bottom - hinweisLeiste.top).toStringAsFixed(1)} dp).',
    );
  }
  return befunde;
}

/// Prüft als reine Funktion Dialog-Überlauf und Safe-Area-Abstände
/// (Akzeptanzkriterium 6 und 10):
/// - obere Kante ≥ oberes Inset (`dialog.top >= insets.top - toleranz`)
/// - untere Kante ≤ Screen-Höhe − unteres Inset
///   (`dialog.bottom <= bildschirm.height - insets.bottom + toleranz`)
/// - linke/rechte Kante innerhalb der seitlichen Insets.
List<String> dialogUeberlaufCheck({
  required Rect dialog,
  required Size bildschirm,
  EdgeInsets insets = EdgeInsets.zero,
  double toleranz = layoutCheckToleranz,
  String name = 'Dialog',
}) {
  final befunde = <String>[];
  final maxUnten = bildschirm.height - insets.bottom;
  final maxRechts = bildschirm.width - insets.right;

  if (dialog.top < insets.top - toleranz) {
    befunde.add(
      'Dialog-Überlauf ($name): obere Kante ${dialog.top.toStringAsFixed(1)} dp '
      '< oberes Safe-Area-Inset ${insets.top.toStringAsFixed(1)} dp.',
    );
  }
  if (dialog.bottom > maxUnten + toleranz) {
    befunde.add(
      'Dialog-Überlauf ($name): untere Kante ${dialog.bottom.toStringAsFixed(1)} dp '
      '> erlaubte Unterkante ${maxUnten.toStringAsFixed(1)} dp '
      '(Screen-Höhe ${bildschirm.height.toStringAsFixed(0)} − unteres Inset '
      '${insets.bottom.toStringAsFixed(0)}).',
    );
  }
  if (dialog.left < insets.left - toleranz) {
    befunde.add(
      'Dialog-Überlauf ($name): linke Kante ${dialog.left.toStringAsFixed(1)} dp '
      '< linkes Safe-Area-Inset ${insets.left.toStringAsFixed(1)} dp.',
    );
  }
  if (dialog.right > maxRechts + toleranz) {
    befunde.add(
      'Dialog-Überlauf ($name): rechte Kante ${dialog.right.toStringAsFixed(1)} dp '
      '> erlaubte rechte Kante ${maxRechts.toStringAsFixed(1)} dp '
      '(Screen-Breite ${bildschirm.width.toStringAsFixed(0)} − rechtes Inset '
      '${insets.right.toStringAsFixed(0)}).',
    );
  }
  return befunde;
}

/// Prüft als reine Funktion den vollständigen Ergebnis-Dialog (Akzeptanzkriterien
/// 5, 6, 7 und 10): Safe-Area-Abstände für Dialog und Karte, alle [inhalte]
/// vollständig in Karte und Dialog ohne paarweise Überlappung, sowie [rakete]
/// innerhalb der Safe Area und des Dialogs, entweder vollständig in [karte] oder
/// vollständig außerhalb (nie halb dahinter) und ohne Überlappung mit [inhalte].
List<String> dialogInhaltUndRaketeCheck({
  required Rect dialog,
  required Rect karte,
  required Size bildschirm,
  EdgeInsets insets = EdgeInsets.zero,
  Rect? rakete,
  Map<String, Rect> inhalte = const {},
  double toleranz = layoutCheckToleranz,
}) {
  final befunde = <String>[
    ...dialogUeberlaufCheck(
      dialog: dialog,
      bildschirm: bildschirm,
      insets: insets,
      toleranz: toleranz,
      name: 'Ergebnis-Dialog',
    ),
    ...dialogUeberlaufCheck(
      dialog: karte,
      bildschirm: bildschirm,
      insets: insets,
      toleranz: toleranz,
      name: 'Dialog-Karte',
    ),
  ];

  for (final eintrag in inhalte.entries) {
    if (!liegtVollstaendigIn(eintrag.value, dialog, toleranz: toleranz)) {
      befunde.add(
        'Dialog-Inhalt „${eintrag.key}“ (${eintrag.value}) ragt über '
        'Ergebnis-Dialog ($dialog) hinaus.',
      );
    }
    if (!liegtVollstaendigIn(eintrag.value, karte, toleranz: toleranz)) {
      befunde.add(
        'Dialog-Inhalt „${eintrag.key}“ (${eintrag.value}) ragt über '
        'Dialog-Karte ($karte) hinaus.',
      );
    }
  }

  // Inhalte innerhalb der Karte dürfen sich nicht gegenseitig überlappen.
  final liste = inhalte.entries.toList();
  for (var i = 0; i < liste.length; i++) {
    for (var j = i + 1; j < liste.length; j++) {
      if (rechteckeUeberlappen(
        liste[i].value,
        liste[j].value,
        toleranz: toleranz,
      )) {
        final s = liste[i].value.intersect(liste[j].value);
        befunde.add(
          'Überlappung im Dialog: ${liste[i].key} ↔ ${liste[j].key} '
          '(${s.width.toStringAsFixed(1)}×${s.height.toStringAsFixed(1)} dp).',
        );
      }
    }
  }

  if (rakete != null) {
    befunde.addAll(
      dialogUeberlaufCheck(
        dialog: rakete,
        bildschirm: bildschirm,
        insets: insets,
        toleranz: toleranz,
        name: 'Dialog-Rakete',
      ),
    );
    if (!liegtVollstaendigIn(rakete, dialog, toleranz: toleranz)) {
      befunde.add(
        'Dialog-Rakete ($rakete) liegt nicht vollständig innerhalb des '
        'Ergebnis-Dialogs ($dialog).',
      );
    }
    final ganzInKarte = liegtVollstaendigIn(rakete, karte, toleranz: toleranz);
    final ganzAusserhalb = !rechteckeUeberlappen(
      rakete,
      karte,
      toleranz: toleranz,
    );
    if (!ganzInKarte && !ganzAusserhalb) {
      befunde.add(
        'Dialog-Rakete ($rakete) sitzt halb hinter/über der Dialog-Karte '
        '($karte) – sie muss vollständig darin oder vollständig außerhalb liegen.',
      );
    }
    befunde.addAll(
      ueberlappungsCheckNichtBedienbar(
        nichtBedienbar: {'Dialog-Rakete': rakete},
        ziele: inhalte,
        paarweiseNichtBedienbar: false,
        toleranz: toleranz,
      ),
    );
  }

  return befunde;
}

// ---------------------------------------------------------------------------
// Widget-Baum-Prüfungen (für Goldens, UI-Tests und Abnahme)
// ---------------------------------------------------------------------------

/// Prüft die modale Barriere / Maske eines offenen Dialogs per Hit-Test
/// (Entwurf Abschnitt 10, Risiko 5):
/// 1. Alle [dialogKnoepfe] sind ohne Scrollen `hitTestable()`.
/// 2. Kein interaktives Element außerhalb von [modalWurzel] bleibt durch die
///    Maske hindurch `hitTestable()`.
/// 3. Ein Hit-Test neben dem Dialog (innerhalb von [safeArea], außerhalb von
///    [dialogRect]) trifft kein Hintergrund-Bedienelement.
List<String> pruefeDialogMaske(
  WidgetTester tester, {
  required String wo,
  required Finder modalWurzel,
  required Rect dialogRect,
  required Rect safeArea,
  required List<Finder> dialogKnoepfe,
}) {
  final befunde = <String>[];
  final wurzeln = modalWurzel.evaluate().toList();
  if (wurzeln.isEmpty) {
    return ['$wo: Modale Dialog-Wurzel fehlt für die Masken-Prüfung.'];
  }
  final wurzel = wurzeln.first;

  for (final knopf in dialogKnoepfe) {
    if (knopf.evaluate().isEmpty) continue;
    if (knopf.hitTestable().evaluate().isEmpty) {
      befunde.add(
        '$wo: Dialog-Knopf (${knopf.evaluate().single.widget.key}) ist nicht '
        'ohne Scrollen treffbar (von Maske/Overlay verdeckt oder außerhalb).',
      );
    }
  }

  final hintergrundInteraktiv = <Element>[];
  for (final element in _sammleInteraktiveElemente(tester)) {
    if (_istInTeilbaum(element.element, wurzel)) continue;
    hintergrundInteraktiv.add(element.element);
    if (element.finder.hitTestable().evaluate().isNotEmpty) {
      befunde.add(
        '$wo: Maske sperrt den Hintergrund nicht – ${element.name} '
        '(${element.rect}) ist trotz offenem Dialog noch treffbar.',
      );
    }
  }

  // Hit-Test neben dem Dialog innerhalb der Safe Area (Entwurf Risiko 5).
  final punktNebenDialog = _findePunktNebenDialog(dialogRect, safeArea);
  if (punktNebenDialog != null && hintergrundInteraktiv.isNotEmpty) {
    final hintergrundRender = {
      for (final e in hintergrundInteraktiv)
        if (e.renderObject != null) e.renderObject!,
    };
    final treffer = tester.hitTestOnBinding(punktNebenDialog);
    for (final eintrag in treffer.path) {
      final target = eintrag.target;
      if (target is RenderObject && hintergrundRender.contains(target)) {
        befunde.add(
          '$wo: Hit-Test neben dem Dialog bei $punktNebenDialog trifft '
          'ein Hintergrund-Element statt der Dialog-Maske.',
        );
        break;
      }
    }
  }

  return befunde;
}

/// Führt den erweiterten Layout-, Überlappungs- und Dialog-Überlauf-Check auf
/// dem aktuell gerenderten Screen aus (Akzeptanzkriterien 10 und 11):
///
/// - **Offener Dialog** (`ergebnis-dialog` / `belohnung`, `sparziel_feier`,
///   `levelup_feier` oder generischer `Dialog`): prüft Dialog-Überlauf
///   (alle vier Safe-Area-Kanten, insbesondere untere Kante ≤ Höhe − unteres
///   Inset), alle Dialog-Inhalte, Lage der Dialog-Rakete, Abwesenheit von
///   Scrollables im Ergebnis-Dialog sowie die Dialog-Maske per Hit-Test.
/// - **Regulärer Screen**: prüft alle nicht bedienbaren / Chrome-Elemente
///   (`hinweis-leiste`, `maskottchen` samt animierter Grafik,
///   `fortschritts-chip`, `hud_sterne`/`hud_xp`/`hud_geld`,
///   `sparziel_anzeige`/`runden_ziel`, `aufgabentext` sowie
///   [extraNichtBedienbar]) gegen alle Kisten (`kiste-*`/`kiste_*`/`fach_*`),
///   alle bedienbaren Elemente und einander; prüft `kisten-raster` oberhalb von
///   `hinweis-leiste`, Safe Area für alle Elemente, Treffbarkeit jedes
///   bedienbaren Elements und optional Abwesenheit von `Scrollable`.
///
/// Gibt die Liste aller Befunde zurück (leer = ohne Befund).
List<String> pruefeErweiterteLayoutRegeln(
  WidgetTester tester, {
  required String wo,
  EdgeInsets? insets,
  bool pruefeOhneScrollable = false,
  bool pruefeDialogMaskeMit = true,
  Map<String, Finder> extraNichtBedienbar = const {},
  Map<String, Finder> extraZiele = const {},
}) {
  final dpr = tester.view.devicePixelRatio;
  final bildschirm = tester.view.physicalSize / dpr;
  final effektiveInsets =
      insets ??
      EdgeInsets.fromLTRB(
        tester.view.padding.left / dpr,
        tester.view.padding.top / dpr,
        tester.view.padding.right / dpr,
        tester.view.padding.bottom / dpr,
      );
  final safeArea = Rect.fromLTRB(
    effektiveInsets.left,
    effektiveInsets.top,
    bildschirm.width - effektiveInsets.right,
    bildschirm.height - effektiveInsets.bottom,
  );

  // 1. Ergebnis-Dialog („Geschafft!“ / BelohnungsOverlay).
  final ergebnisFinder = find.byKey(const Key('ergebnis-dialog'));
  if (ergebnisFinder.evaluate().isNotEmpty) {
    return _pruefeErgebnisDialog(
      tester,
      wo: wo,
      bildschirm: bildschirm,
      insets: effektiveInsets,
      safeArea: safeArea,
      pruefeDialogMaskeMit: pruefeDialogMaskeMit,
    );
  }

  // 2. Sparziel-Feier in der Bank.
  final sparzielFinder = find.byKey(const Key('sparziel_feier'));
  if (sparzielFinder.evaluate().isNotEmpty) {
    return _pruefeSparzielFeier(
      tester,
      wo: wo,
      bildschirm: bildschirm,
      insets: effektiveInsets,
      safeArea: safeArea,
      pruefeDialogMaskeMit: pruefeDialogMaskeMit,
    );
  }

  // 3. Level-Up-Feier in der Spielwelt.
  final levelupFinder = find.byKey(const Key('levelup_feier'));
  if (levelupFinder.evaluate().isNotEmpty) {
    return _pruefeLevelUpFeier(
      tester,
      wo: wo,
      bildschirm: bildschirm,
      insets: effektiveInsets,
      safeArea: safeArea,
      pruefeDialogMaskeMit: pruefeDialogMaskeMit,
    );
  }

  // 4. Alters-Dialog / Charakterbogen (modale Alters-Karte ohne Material-Dialog).
  final altersKarte = find.byKey(const Key('alter_karte'));
  if (altersKarte.evaluate().isNotEmpty) {
    return _pruefeAltersKarte(
      tester,
      wo: wo,
      bildschirm: bildschirm,
      insets: effektiveInsets,
      safeArea: safeArea,
      pruefeOhneScrollable: pruefeOhneScrollable,
      pruefeDialogMaskeMit: pruefeDialogMaskeMit,
    );
  }

  // 5. Generischer Material-Dialog (Gegenprobe).
  final generischerDialog = find.byType(Dialog);
  if (generischerDialog.evaluate().isNotEmpty) {
    return _pruefeGenerischenDialog(
      tester,
      wo: wo,
      bildschirm: bildschirm,
      insets: effektiveInsets,
      safeArea: safeArea,
      pruefeOhneScrollable: pruefeOhneScrollable,
      pruefeDialogMaskeMit: pruefeDialogMaskeMit,
    );
  }

  // 5. Regulärer Screen ohne offenen modalen Dialog.
  return _pruefeRegulaerenScreen(
    tester,
    wo: wo,
    safeArea: safeArea,
    pruefeOhneScrollable: pruefeOhneScrollable,
    extraNichtBedienbar: extraNichtBedienbar,
    extraZiele: extraZiele,
  );
}

/// Assert-Helfer zu [pruefeErweiterteLayoutRegeln]: erwartet null Befunde.
void erwarteErweiterteLayoutRegeln(
  WidgetTester tester, {
  required String wo,
  EdgeInsets? insets,
  bool pruefeOhneScrollable = false,
  bool pruefeDialogMaskeMit = true,
  Map<String, Finder> extraNichtBedienbar = const {},
  Map<String, Finder> extraZiele = const {},
}) {
  final befunde = pruefeErweiterteLayoutRegeln(
    tester,
    wo: wo,
    insets: insets,
    pruefeOhneScrollable: pruefeOhneScrollable,
    pruefeDialogMaskeMit: pruefeDialogMaskeMit,
    extraNichtBedienbar: extraNichtBedienbar,
    extraZiele: extraZiele,
  );
  expect(
    befunde,
    isEmpty,
    reason:
        '$wo – Erweiterter Layout-/Überlappungs-/Dialog-Check '
        '(${befunde.length} Befunde):\n - ${befunde.join('\n - ')}',
  );
}

// ---------------------------------------------------------------------------
// Interne Prüfpfade je Screen-/Dialogtyp
// ---------------------------------------------------------------------------

List<String> _pruefeErgebnisDialog(
  WidgetTester tester, {
  required String wo,
  required Size bildschirm,
  required EdgeInsets insets,
  required Rect safeArea,
  required bool pruefeDialogMaskeMit,
}) {
  final befunde = <String>[];
  final dialogFinder = find.byKey(const Key('ergebnis-dialog'));
  final belohnungFinder = find.byKey(const Key('belohnung'));
  final modalWurzel = belohnungFinder.evaluate().isNotEmpty
      ? belohnungFinder
      : dialogFinder;

  if (find
      .descendant(of: modalWurzel, matching: find.byType(Scrollable))
      .evaluate()
      .isNotEmpty) {
    befunde.add('$wo: Ergebnis-Dialog enthält ein Scrollable (Scrollzwang).');
  }

  final dialogRect = _transformierteBoxVonFinder(tester, dialogFinder);
  final karteFinder = find.byKey(const Key('belohnung_karte'));
  final karteRect = karteFinder.evaluate().isNotEmpty
      ? _transformierteBoxVonFinder(tester, karteFinder)
      : dialogRect;

  final raketeFinder = find.byKey(const Key('dialog-rakete'));
  final raketeRect = raketeFinder.evaluate().isNotEmpty
      ? _transformierteBoxVonFinder(tester, raketeFinder)
      : null;

  final inhalte = <String, Rect>{};
  for (final (label, key) in const [
    ('Titel', Key('belohnung_titel')),
    ('Stern 1', Key('belohnung_stern_0')),
    ('Stern 2', Key('belohnung_stern_1')),
    ('Stern 3', Key('belohnung_stern_2')),
    ('XP-Chip', Key('belohnung_xp')),
    ('Geld-Chip', Key('belohnung_geld')),
    ('Nochmal', Key('dialog-nochmal')),
    ('Weiter!', Key('dialog-weiter')),
  ]) {
    final f = find.byKey(key);
    if (f.evaluate().length == 1) {
      inhalte[label] = _transformierteBoxVonFinder(tester, f);
    }
  }

  befunde.addAll(
    dialogInhaltUndRaketeCheck(
      dialog: dialogRect,
      karte: karteRect,
      bildschirm: bildschirm,
      insets: insets,
      rakete: raketeRect,
      inhalte: inhalte,
    ).map((b) => '$wo: $b'),
  );

  // Auch das tatsächlich gemalte Raketen-Bild gegen Safe Area und Dialog prüfen.
  if (raketeFinder.evaluate().length == 1) {
    final bild = find.descendant(of: raketeFinder, matching: find.byType(Image));
    if (bild.evaluate().length == 1) {
      final bildRect = _transformierteBoxVonFinder(tester, bild);
      befunde.addAll(
        dialogUeberlaufCheck(
          dialog: bildRect,
          bildschirm: bildschirm,
          insets: insets,
          name: 'Dialog-Raketen-Grafik',
        ).map((b) => '$wo: $b'),
      );
    }
  }

  if (pruefeDialogMaskeMit) {
    befunde.addAll(
      pruefeDialogMaske(
        tester,
        wo: wo,
        modalWurzel: modalWurzel,
        dialogRect: dialogRect,
        safeArea: safeArea,
        dialogKnoepfe: [
          find.byKey(const Key('dialog-nochmal')),
          find.byKey(const Key('dialog-weiter')),
        ],
      ),
    );
  }

  return befunde;
}

List<String> _pruefeSparzielFeier(
  WidgetTester tester, {
  required String wo,
  required Size bildschirm,
  required EdgeInsets insets,
  required Rect safeArea,
  required bool pruefeDialogMaskeMit,
}) {
  final befunde = <String>[];
  final feierFinder = find.byKey(const Key('sparziel_feier'));
  final karteFinder = find
      .descendant(of: feierFinder, matching: find.byType(DecoratedBox))
      .first;
  final karteRect = _transformierteBoxVonFinder(tester, karteFinder);

  befunde.addAll(
    dialogUeberlaufCheck(
      dialog: karteRect,
      bildschirm: bildschirm,
      insets: insets,
      name: 'Sparziel-Feier',
    ).map((b) => '$wo: $b'),
  );

  final weiterFinder = find.byKey(const Key('sparziel_feier_weiter'));
  if (weiterFinder.evaluate().length == 1) {
    final weiterRect = _transformierteBoxVonFinder(tester, weiterFinder);
    if (!liegtVollstaendigIn(weiterRect, karteRect)) {
      befunde.add(
        '$wo: Sparziel-Feier-Knopf ($weiterRect) ragt über die Karte '
        '($karteRect) hinaus.',
      );
    }
  }

  if (pruefeDialogMaskeMit) {
    befunde.addAll(
      pruefeDialogMaske(
        tester,
        wo: wo,
        modalWurzel: feierFinder,
        dialogRect: karteRect,
        safeArea: safeArea,
        dialogKnoepfe: [weiterFinder],
      ),
    );
  }
  return befunde;
}

List<String> _pruefeLevelUpFeier(
  WidgetTester tester, {
  required String wo,
  required Size bildschirm,
  required EdgeInsets insets,
  required Rect safeArea,
  required bool pruefeDialogMaskeMit,
}) {
  final befunde = <String>[];
  final feierFinder = find.byKey(const Key('levelup_feier'));
  final karteFinder = find.descendant(
    of: feierFinder,
    matching: find.byType(DialogKarte),
  );
  if (karteFinder.evaluate().isEmpty) {
    return ['$wo: DialogKarte der Level-Feier fehlt.'];
  }
  final karteRect = _transformierteBoxVonFinder(tester, karteFinder.first);
  befunde.addAll(
    dialogUeberlaufCheck(
      dialog: karteRect,
      bildschirm: bildschirm,
      insets: insets,
      name: 'Level-Feier',
    ).map((b) => '$wo: $b'),
  );

  var gesamtRect = karteRect;
  final kosmoFinder = find.byKey(const Key('levelup_kosmo'));
  if (kosmoFinder.evaluate().length == 1) {
    final kosmoRect = _transformierteBoxVonFinder(tester, kosmoFinder);
    gesamtRect = gesamtRect.expandToInclude(kosmoRect);
    befunde.addAll(
      dialogUeberlaufCheck(
        dialog: kosmoRect,
        bildschirm: bildschirm,
        insets: insets,
        name: 'Level-Feier-Kosmo',
      ).map((b) => '$wo: $b'),
    );
    if (rechteckeUeberlappen(kosmoRect, karteRect)) {
      befunde.add(
        '$wo: Level-Feier-Kosmo ($kosmoRect) überlappt die Feier-Karte '
        '($karteRect).',
      );
    }
  }

  final weiterFinder = find.byKey(const Key('levelup_weiter'));
  if (weiterFinder.evaluate().length == 1) {
    final weiterRect = _transformierteBoxVonFinder(tester, weiterFinder);
    if (!liegtVollstaendigIn(weiterRect, karteRect)) {
      befunde.add(
        '$wo: Level-Feier-Knopf ($weiterRect) ragt über die Karte '
        '($karteRect) hinaus.',
      );
    }
  }

  if (pruefeDialogMaskeMit) {
    befunde.addAll(
      pruefeDialogMaske(
        tester,
        wo: wo,
        modalWurzel: feierFinder,
        dialogRect: gesamtRect,
        safeArea: safeArea,
        dialogKnoepfe: [weiterFinder],
      ),
    );
  }
  return befunde;
}

List<String> _pruefeAltersKarte(
  WidgetTester tester, {
  required String wo,
  required Size bildschirm,
  required EdgeInsets insets,
  required Rect safeArea,
  required bool pruefeOhneScrollable,
  required bool pruefeDialogMaskeMit,
}) {
  final befunde = <String>[];
  final karteFinder = find.byKey(const Key('alter_karte'));
  final karteRect = _transformierteBoxVonFinder(tester, karteFinder);

  befunde.addAll(
    dialogUeberlaufCheck(
      dialog: karteRect,
      bildschirm: bildschirm,
      insets: insets,
      name: 'Alters-Karte',
    ).map((b) => '$wo: $b'),
  );

  if (pruefeOhneScrollable &&
      find
          .descendant(of: karteFinder, matching: find.byType(Scrollable))
          .evaluate()
          .isNotEmpty) {
    befunde.add('$wo: Alters-Karte enthält ein Scrollable (Scrollzwang).');
  }

  if (pruefeDialogMaskeMit) {
    final karteWurzel = karteFinder.evaluate().single;
    final knoepfe = [
      for (final el in _sammleInteraktiveElemente(tester))
        if (_istInTeilbaum(el.element, karteWurzel)) el.finder,
    ];
    befunde.addAll(
      pruefeDialogMaske(
        tester,
        wo: wo,
        modalWurzel: karteFinder,
        dialogRect: karteRect,
        safeArea: safeArea,
        dialogKnoepfe: knoepfe,
      ),
    );
  }
  return befunde;
}

List<String> _pruefeGenerischenDialog(
  WidgetTester tester, {
  required String wo,
  required Size bildschirm,
  required EdgeInsets insets,
  required Rect safeArea,
  required bool pruefeOhneScrollable,
  required bool pruefeDialogMaskeMit,
}) {
  final befunde = <String>[];
  final dialogFinder = find.byType(Dialog).last;
  final material = find.descendant(
    of: dialogFinder,
    matching: find.byType(Material),
  );
  final kastenFinder = material.evaluate().isNotEmpty
      ? material.first
      : dialogFinder;
  final dialogRect = _transformierteBoxVonFinder(tester, kastenFinder);

  befunde.addAll(
    dialogUeberlaufCheck(
      dialog: dialogRect,
      bildschirm: bildschirm,
      insets: insets,
      name: 'Dialog',
    ).map((b) => '$wo: $b'),
  );

  if (pruefeOhneScrollable &&
      find
          .descendant(of: dialogFinder, matching: find.byType(Scrollable))
          .evaluate()
          .isNotEmpty) {
    befunde.add('$wo: Dialog enthält ein Scrollable (Scrollzwang).');
  }

  final raketeFinder = find.byKey(const Key('dialog-rakete'));
  if (raketeFinder.evaluate().length == 1) {
    final raketeRect = _transformierteBoxVonFinder(tester, raketeFinder);
    befunde.addAll(
      dialogInhaltUndRaketeCheck(
        dialog: dialogRect,
        karte: dialogRect,
        bildschirm: bildschirm,
        insets: insets,
        rakete: raketeRect,
      ).map((b) => '$wo: $b'),
    );
  }

  if (pruefeDialogMaskeMit) {
    final dialogWurzel = dialogFinder.evaluate().single;
    final knoepfe = [
      for (final el in _sammleInteraktiveElemente(tester))
        if (_istInTeilbaum(el.element, dialogWurzel)) el.finder,
    ];
    befunde.addAll(
      pruefeDialogMaske(
        tester,
        wo: wo,
        modalWurzel: dialogFinder,
        dialogRect: dialogRect,
        safeArea: safeArea,
        dialogKnoepfe: knoepfe,
      ),
    );
  }
  return befunde;
}

List<String> _pruefeRegulaerenScreen(
  WidgetTester tester, {
  required String wo,
  required Rect safeArea,
  required bool pruefeOhneScrollable,
  required Map<String, Finder> extraNichtBedienbar,
  required Map<String, Finder> extraZiele,
}) {
  final befunde = <String>[];

  if (pruefeOhneScrollable && find.byType(Scrollable).evaluate().isNotEmpty) {
    befunde.add('$wo: Screen enthält ein Scrollable (Scrollzwang).');
  }

  // 1. Nicht bedienbare / Chrome-Elemente sammeln (Hinweis-Leiste, Rakete,
  //    Fortschritts-Chip, HUD-Chips, Sparziel, Aufgabentext).
  final nichtBedienbar = <_GemessenesElement>[];

  void fuegeHinzuWennEinmal(
    List<_GemessenesElement> liste,
    String name,
    Finder finder,
  ) {
    final treffer = finder.evaluate().toList();
    if (treffer.length != 1) return;
    final ro = treffer.single.renderObject;
    if (ro is! RenderBox || !ro.hasSize || ro.size.isEmpty) return;
    liste.add(
      _GemessenesElement(
        name: name,
        element: treffer.single,
        rect: _transformierteBox(ro),
      ),
    );
  }

  final leisteFinder = find.byKey(const Key('hinweis-leiste'));
  if (leisteFinder.evaluate().length == 1) {
    fuegeHinzuWennEinmal(nichtBedienbar, 'Hinweis-Leiste', leisteFinder);
  } else {
    fuegeHinzuWennEinmal(
      nichtBedienbar,
      'Hinweis-Leiste',
      find.byKey(const Key('companion_sprechblase')),
    );
  }

  final raketeFinder = find.byKey(const Key('maskottchen'));
  if (raketeFinder.evaluate().length == 1) {
    fuegeHinzuWennEinmal(nichtBedienbar, 'Rakete', raketeFinder);
    final raketeBild = find.descendant(
      of: raketeFinder,
      matching: find.byType(Image),
    );
    if (raketeBild.evaluate().length == 1) {
      fuegeHinzuWennEinmal(nichtBedienbar, 'Rakete (Grafik)', raketeBild);
    }
  }

  for (final (name, key) in const [
    ('Fortschritts-Chip', Key('fortschritts-chip')),
    ('HUD-Sterne', Key('hud_sterne')),
    ('HUD-XP', Key('hud_xp')),
    ('HUD-Geld', Key('hud_geld')),
    ('Sparziel', Key('sparziel_anzeige')),
    ('Runden-Ziel', Key('runden_ziel')),
    ('Aufgabentext', Key('aufgabentext')),
  ]) {
    fuegeHinzuWennEinmal(nichtBedienbar, name, find.byKey(key));
  }

  for (final extra in extraNichtBedienbar.entries) {
    fuegeHinzuWennEinmal(nichtBedienbar, extra.key, extra.value);
  }

  // 2. Ziel- und Bedienelemente sammeln (Kisten, Fächer, alle interaktiven
  //    Widgets im Baum + optionale extraZiele).
  final ziele = <_GemessenesElement>[];
  for (final el in _sammleInteraktiveElemente(tester)) {
    ziele.add(_GemessenesElement(name: el.name, element: el.element, rect: el.rect));
  }
  for (final el in _sammleKistenUndFaecher(tester)) {
    ziele.add(el);
  }
  for (final extra in extraZiele.entries) {
    fuegeHinzuWennEinmal(ziele, extra.key, extra.value);
  }

  // Eltern-Kind-Beziehungen im Widget-Baum sind gestapelter Inhalt desselben
  // Bausteins (z. B. `hinweis-leiste` → inneres `InkWell`, `kiste-5` →
  // `kiste_5` / `DragTarget`, `maskottchen` → `Image`) und gelten nicht als
  // Überlappung.
  final erlaubtePaare = <(String, String)>{};
  final alleGemessen = [...nichtBedienbar, ...ziele];
  for (var i = 0; i < alleGemessen.length; i++) {
    for (var j = i + 1; j < alleGemessen.length; j++) {
      final a = alleGemessen[i];
      final b = alleGemessen[j];
      if (identical(a.element, b.element) ||
          _istNachfahreVon(a.element, b.element) ||
          _istNachfahreVon(b.element, a.element)) {
        erlaubtePaare.add((a.name, b.name));
      }
    }
  }

  final nichtBedienbarMap = {for (final e in nichtBedienbar) e.name: e.rect};
  final zieleMap = {for (final e in ziele) e.name: e.rect};

  // 3. Überlappungs-Check: nicht bedienbare Elemente gegen Kisten/Ziele,
  //    untereinander und paarweise unter den Zielen.
  befunde.addAll(
    ueberlappungsCheckNichtBedienbar(
      nichtBedienbar: nichtBedienbarMap,
      ziele: zieleMap,
      paarweiseNichtBedienbar: true,
      paarweiseZiele: true,
      erlaubtePaare: erlaubtePaare,
    ).map((b) => '$wo: $b'),
  );

  // 4. Kisten-Raster endet oberhalb der Hinweis-Leiste (AK1 / AK10).
  final rasterFinder = find.byKey(const Key('kisten-raster'));
  if (rasterFinder.evaluate().length == 1 &&
      nichtBedienbarMap.containsKey('Hinweis-Leiste')) {
    final rasterRect = _transformierteBoxVonFinder(tester, rasterFinder);
    befunde.addAll(
      kistenUeberLeisteCheck(
        kistenRaster: rasterRect,
        hinweisLeiste: nichtBedienbarMap['Hinweis-Leiste']!,
      ).map((b) => '$wo: $b'),
    );
  }

  // 5. Safe Area für alle nicht bedienbaren Elemente und alle interaktiven
  //    Elemente sowie Treffbarkeit aller interaktiven Elemente.
  for (final e in nichtBedienbar) {
    if (!liegtVollstaendigIn(e.rect, safeArea)) {
      befunde.add(
        '$wo: ${e.name} (${e.rect}) ragt über die Safe Area ($safeArea) hinaus.',
      );
    }
  }
  for (final interaktiv in _sammleInteraktiveElemente(tester)) {
    if (!liegtVollstaendigIn(interaktiv.rect, safeArea)) {
      befunde.add(
        '$wo: Bedienbares Element ${interaktiv.name} (${interaktiv.rect}) '
        'ragt über die Safe Area ($safeArea) hinaus.',
      );
    }
    if (interaktiv.finder.hitTestable().evaluate().isEmpty) {
      befunde.add(
        '$wo: Bedienbares Element ${interaktiv.name} (${interaktiv.rect}) '
        'ist an seiner Mitte verdeckt oder nicht ohne Scrollen treffbar.',
      );
    }
  }

  // 6. Aufgabentext im Header vollständig innerhalb der Kopfzeile und ohne
  //    Auslassung (AK3).
  final aufgabeFinder = find.byKey(const Key('aufgabentext'));
  if (aufgabeFinder.evaluate().length == 1) {
    final kopfFinder = find.byKey(const Key('spiel-kopf'));
    final aufgabeRect = _transformierteBoxVonFinder(tester, aufgabeFinder);
    if (kopfFinder.evaluate().length == 1) {
      final kopfRect = _transformierteBoxVonFinder(tester, kopfFinder);
      if (!liegtVollstaendigIn(aufgabeRect, kopfRect)) {
        befunde.add(
          '$wo: Aufgabentext ($aufgabeRect) ragt über die Kopfzeile '
          '($kopfRect) hinaus.',
        );
      }
    }
    final rich = find.descendant(
      of: aufgabeFinder,
      matching: find.byType(RichText),
    );
    if (rich.evaluate().length == 1) {
      final absatz = tester.renderObject<RenderParagraph>(rich);
      final klartext = absatz.text.toPlainText(includeSemanticsLabels: false);
      if (absatz.didExceedMaxLines || klartext.contains('…')) {
        befunde.add(
          '$wo: Aufgabentext im Header ist abgeschnitten: „$klartext“.',
        );
      }
    }
  }

  return befunde;
}

// ---------------------------------------------------------------------------
// Interne Mess- und Traversier-Helfer
// ---------------------------------------------------------------------------

class _GemessenesElement {
  const _GemessenesElement({
    required this.name,
    required this.element,
    required this.rect,
  });

  final String name;
  final Element element;
  final Rect rect;
}

class _InteraktivFund {
  const _InteraktivFund({
    required this.element,
    required this.name,
    required this.rect,
  });

  final Element element;
  final String name;
  final Rect rect;

  Finder get finder =>
      find.byElementPredicate((e) => identical(e, element), description: name);
}

Rect _transformierteBox(RenderBox box) =>
    MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);

Rect _transformierteBoxVonFinder(WidgetTester tester, Finder finder) =>
    _transformierteBox(tester.renderObject<RenderBox>(finder));

bool _istNachfahreVon(Element knoten, Element vorfahre) {
  var gefunden = false;
  knoten.visitAncestorElements((e) {
    if (identical(e, vorfahre)) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

bool _istInTeilbaum(Element element, Element vorfahre) =>
    identical(element, vorfahre) || _istNachfahreVon(element, vorfahre);

bool _istInteraktiv(Widget w) {
  if (w is InkWell) return w.onTap != null || w.onLongPress != null;
  if (w is IconButton) return w.onPressed != null;
  if (w is ElevatedButton) return w.onPressed != null;
  if (w is TextButton) return w.onPressed != null;
  if (w is OutlinedButton) return w.onPressed != null;
  if (w is FloatingActionButton) return w.onPressed != null;
  if (w is Draggable) return true;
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

bool _fastIdentisch(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  if (schnitt.isEmpty) return false;
  final kleinere = a.width * a.height <= b.width * b.height ? a : b;
  return schnitt.width * schnitt.height >=
      0.98 * kleinere.width * kleinere.height;
}

String _interaktivName(Element element, int laufnummer) {
  final eigener = element.widget.key;
  if (eigener is ValueKey<String>) return eigener.value;
  String? geerbt;
  element.visitAncestorElements((a) {
    final k = a.widget.key;
    if (k is ValueKey<String>) {
      geerbt = k.value;
      return false;
    }
    return true;
  });
  if (geerbt != null) return '$geerbt (${element.widget.runtimeType})';
  return '${element.widget.runtimeType}#$laufnummer';
}

List<_InteraktivFund> _sammleInteraktiveElemente(WidgetTester tester) {
  final alle = <_InteraktivFund>[];
  var nr = 0;
  for (final element in find.byWidgetPredicate(_istInteraktiv).evaluate()) {
    final ro = element.renderObject;
    if (ro is! RenderBox || !ro.hasSize || ro.size.isEmpty) continue;
    alle.add(
      _InteraktivFund(
        element: element,
        name: _interaktivName(element, nr++),
        rect: _transformierteBox(ro),
      ),
    );
  }
  // Eindeutige Namen sicherstellen, falls zwei Widgets denselben Vorfahren-Key
  // teilen (z. B. mehrere Buttons ohne eigenen Key unter demselben Container).
  final ziele = <_InteraktivFund>[];
  final namen = <String, int>{};
  for (final element in alle) {
    final nurImplementierung = alle.any(
      (anderes) =>
          !identical(anderes, element) &&
          _istNachfahreVon(element.element, anderes.element) &&
          _fastIdentisch(element.rect, anderes.rect),
    );
    if (nurImplementierung) continue;
    final anzahl = (namen[element.name] ?? 0) + 1;
    namen[element.name] = anzahl;
    final name = anzahl == 1 ? element.name : '${element.name} #$anzahl';
    ziele.add(
      _InteraktivFund(
        element: element.element,
        name: name,
        rect: element.rect,
      ),
    );
  }
  return ziele;
}

List<_GemessenesElement> _sammleKistenUndFaecher(WidgetTester tester) {
  final ergebnis = <_GemessenesElement>[];
  final finder = find.byWidgetPredicate((w) {
    final k = w.key;
    if (k is! ValueKey<String>) return false;
    final v = k.value;
    return v.startsWith('kiste-') ||
        v.startsWith('kiste_') ||
        v.startsWith('fach_');
  });
  for (final element in finder.evaluate()) {
    final ro = element.renderObject;
    if (ro is! RenderBox || !ro.hasSize || ro.size.isEmpty) continue;
    final name = (element.widget.key! as ValueKey<String>).value;
    ergebnis.add(
      _GemessenesElement(
        name: name,
        element: element,
        rect: _transformierteBox(ro),
      ),
    );
  }
  return ergebnis;
}

/// Sucht einen Punkt innerhalb [safeArea], der mindestens 4 dp außerhalb von
/// [dialogRect] liegt (für den Hit-Test gegen die Dialog-Maske).
Offset? _findePunktNebenDialog(Rect dialogRect, Rect safeArea) {
  final kandidaten = <Offset>[
    Offset(safeArea.left + 8, safeArea.top + 8),
    Offset(safeArea.right - 8, safeArea.top + 8),
    Offset(safeArea.left + 8, safeArea.bottom - 8),
    Offset(safeArea.right - 8, safeArea.bottom - 8),
  ];
  for (final p in kandidaten) {
    if (safeArea.contains(p) && !dialogRect.inflate(4).contains(p)) {
      return p;
    }
  }
  return null;
}
