import 'package:flutter/widgets.dart' show EdgeInsets, Rect, Size;

/// Die beiden Tablet-Prüfgrößen der UI-Prüfung (UI-Überholung 2, Teil 2 – AP1):
/// kleinste und größte Zielauflösung des Fire HD 10 / Lenovo Tab M10 Plus,
/// beide im Querformat.
///
/// Zentral als Konstanten, damit der Screen-Prüfer (`screen_pruefer.dart`)
/// und die Screen-Tests dieselben Größen verwenden und spätere Screens sie
/// unverändert übernehmen. Logische Pixel bei `devicePixelRatio` 1 (siehe
/// `alsAufloesung` in den UI-Helfern bzw. im Abnahme-Kit).
///
/// Nur Querformat (Issue „Spielstand sicher speichern, …“ – AP7): Die App
/// läuft fest im Querformat (`main.dart` legt die Ausrichtung auf Querformat
/// fest), darum enthält diese Datei keine Größe im Hochformat. Die
/// Reihenfolge von [pruefgroessen] bleibt unverändert klein vor groß –
/// `pruefgroessen.first` ist weiter die kleinste Tablet-Zielauflösung,
/// `pruefgroessen.last` die größte.
///
/// Seit UI-Überholung 2, Teil 3 (AP4) ergänzt diese Datei die drei
/// Phone-Quer-Prüfgrößen ([phoneQuerGroessen]: 844×390, 926×428, 736×414 dp
/// mit Safe-Area-Insets [phoneQuerSafeAreaInsets]), zusammengefasst mit den
/// Tablet-Größen in [alleQuerPruefgroessen].
const List<Pruefgroesse> pruefgroessen = [querKlein, querGross];

/// Kleinste Tablet-Zielauflösung im Querformat: 1280×800 dp.
const Pruefgroesse querKlein = Pruefgroesse(
  name: 'quer_1280x800',
  groesse: Size(1280, 800),
);

/// Größte Tablet-Zielauflösung im Querformat: 1920×1200 dp.
const Pruefgroesse querGross = Pruefgroesse(
  name: 'quer_1920x1200',
  groesse: Size(1920, 1200),
);

/// Konservative Safe-Area-Insets der drei Phone-Quer-Prüfgrößen in dp
/// (Spezifikation UI-Überholung 2, Teil 3 – Annahme „Prüf-Insets“: oben 24,
/// unten 34, links/rechts 47 dp, repräsentativ für Notch + Home-Balken im
/// Querformat).
const EdgeInsets phoneQuerSafeAreaInsets = EdgeInsets.fromLTRB(47, 24, 47, 34);

/// Systemleisten-Insets der Tablet-Prüfgrößen in dp (Statusleiste oben 32,
/// Navigationsleiste unten 48 dp – wie in #27 / `test/abnahme/ui_kit.dart`).
const EdgeInsets tabletSystemleistenInsets = EdgeInsets.only(
  top: 32,
  bottom: 48,
);

/// Phone-Quer-Prüfgröße: 844×390 dp mit Safe-Area-Insets (47/24/34 dp).
const Pruefgroesse phoneQuer844 = Pruefgroesse(
  name: 'quer_844x390',
  groesse: Size(844, 390),
  insets: phoneQuerSafeAreaInsets,
);

/// Phone-Quer-Prüfgröße: 926×428 dp mit Safe-Area-Insets (47/24/34 dp).
const Pruefgroesse phoneQuer926 = Pruefgroesse(
  name: 'quer_926x428',
  groesse: Size(926, 428),
  insets: phoneQuerSafeAreaInsets,
);

/// Phone-Quer-Prüfgröße: 736×414 dp mit Safe-Area-Insets (47/24/34 dp).
const Pruefgroesse phoneQuer736 = Pruefgroesse(
  name: 'quer_736x414',
  groesse: Size(736, 414),
  insets: phoneQuerSafeAreaInsets,
);

/// Die drei Phone-Quer-Prüfgrößen mit Safe-Area-Insets (UI-Überholung 2,
/// Teil 3 – AP4, Akzeptanzkriterium 11).
const List<Pruefgroesse> phoneQuerGroessen = [
  phoneQuer844,
  phoneQuer926,
  phoneQuer736,
];

/// Phone-Quer-Prüfgröße 2576×1189 dp (Issue „Alters-Dialog im Querformat“,
/// AP1, Akzeptanzkriterium 1): zusätzliche logische Prüfgröße des Alters-Dialogs
/// und des Charakterbogens (ohne Safe-Area-Insets, devicePixelRatio 1). Sie
/// gehört nicht zu [phoneQuerGroessen] (dessen drei Größen mit Insets sind
/// fest), sondern nur zu [alleQuerPruefgroessen] – damit ist ihr Golden im
/// Golden-Set eine gültige Prüfgröße.
const Pruefgroesse phoneQuerGross = Pruefgroesse(
  name: 'quer_2576x1189',
  groesse: Size(2576, 1189),
);

/// Alle Querformat-Prüfgrößen des Projekts: die beiden Tablet-Größen
/// ([pruefgroessen]) plus die drei Phone-Quer-Größen ([phoneQuerGroessen])
/// plus [phoneQuerGross].
const List<Pruefgroesse> alleQuerPruefgroessen = [
  ...pruefgroessen,
  ...phoneQuerGroessen,
  phoneQuerGross,
];

/// Auflösung der Bildschirmfoto-Tests (Golden-Vergleiche) im normalen
/// Testlauf (Issue „Testsuite verschlanken“, AP1): die größte Zielauflösung
/// 1920×1200 – so zeigt das Vergleichsbild im normalen Lauf
/// (`flutter test --exclude-tags langsam`) die Ansicht der Zielgeräte (Fire
/// HD 10 / Lenovo Tab M10 Plus). Je Screen bleibt genau ein ungetaggter
/// Golden-Test, in genau dieser einen Auflösung.
const Pruefgroesse aufloesungNormal = querGross;

/// Die weiteren Tablet-Auflösungen der Bildschirmfoto-Tests: Ihre Tests tragen
/// das Tag `langsam` (deklariert in `dart_test.yaml`), liegen unter
/// `test/langsam/` und laufen nur vor dem Release
/// (`flutter test --tags langsam`). Zusammen mit [aufloesungNormal] sind es
/// alle [pruefgroessen] – jede Prüfgröße wird weiter verglichen.
const List<Pruefgroesse> aufloesungenLangsam = [querKlein];

/// Eine Prüfgröße: Name für Test-Benennungen und Goldens, logische Größe und
/// optionale Safe-Area-Insets.
class Pruefgroesse {
  const Pruefgroesse({
    required this.name,
    required this.groesse,
    this.insets = EdgeInsets.zero,
  });

  /// Format `<format>_<breite>x<hoehe>`, z. B. `quer_1280x800`.
  final String name;

  /// Logische Größe in dp (Device-Pixel-Ratio 1).
  final Size groesse;

  /// Safe-Area-Insets in logischen Pixeln (Standard: [EdgeInsets.zero]).
  final EdgeInsets insets;

  /// Nutzbare Fläche innerhalb der Safe Area in logischen Pixeln.
  Rect get safeArea => Rect.fromLTRB(
    insets.left,
    insets.top,
    groesse.width - insets.right,
    groesse.height - insets.bottom,
  );

  @override
  String toString() => name;
}
