import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart' show alterBeantworten;
import '../helfer/bild_pixels.dart' show Bild, bilddaten;
import 'ui_kit.dart' show pumpeFuerGolden;
import 'welten_kit.dart' show NetzFaenger, altstandVersion1;

/// Werkzeugkasten der Abnahme zu AP5 (Issue „Sechs neue Welten, Fortschritt
/// je Welt, Raketenteile und Schwierigkeit nach Alter“): Weltenreihenfolge,
/// Freischaltung und gesperrte Planeten.
///
/// Hält die Schritte, mit denen die Abnahmetests die App wie ein Kind auf
/// dem Tablet bedienen – mit der echten App und der echten Datei-Persistenz
/// (`DateiPersistenz` auf `IoDateisystem`) in einem echten
/// Temporärverzeichnis als „Gerätespeicher“ (Muster aus
/// `welten_ap4_fortschritt_je_ort_test.dart`):
///
/// - [Ap5Lauf.starten]: Tablet-Größe, „Gerätespeicher“, Sprachausgabe
///   (Aufzeichnung) und Netzwerk-Fänger.
/// - [Ap5Lauf.neuesKind], [Ap5Lauf.bestandskindOeffnen]: App öffnen.
/// - [Ap5Lauf.planet]: die Planeten der Leiste **nach ihrer Stelle von
///   links** – wer dort steht, erschließen die Tests allein aus dem, was ein
///   Kind sieht und hört (Farbe, Kosmos Satz), nicht aus dem Schlüssel.
/// - [Ap5Lauf.geldstadtSpielen] u. a.: die drei Minispiele der bisherigen
///   Welt spielen, wie sie ein Kind spielt.
///
/// Dazu kommen die Maße der Spezifikation und des Entwurfs, gegen die die
/// Tests prüfen: die sieben Planeten in fester Reihenfolge mit ihren Farben
/// ([planetenDerSpezifikation]) und die Frage, ob Kosmos Hinweis kindgerecht
/// sagt, was noch fehlt ([hinweisNenntFehlendeOrte], [hinweisNenntWelt]).

/// Die sieben Planeten der Spezifikation (R2) in fester Reihenfolge – die
/// Namen wie im Issue, die Farben wie im Entwurf (Abschnitt 5). Die bisherige
/// Welt behält Namen und Optik (A8); ihre Farbe prüft die Abnahme nicht.
const List<({String name, Color? farbe})> planetenDerSpezifikation = [
  (name: 'bisherige Welt', farbe: null),
  (name: 'Wunschmond', farbe: Color(0xFFC77DFF)),
  (name: 'Brauchwas', farbe: Color(0xFFFF9F45)),
  (name: 'Schnäppchen-Stern', farbe: Color(0xFFFFD166)),
  (name: 'Fleißstern', farbe: Color(0xFFFF6B6B)),
  (name: 'Zinsinsel', farbe: Color(0xFF4ADE80)),
  (name: 'Herzstern', farbe: Color(0xFFFF7EB6)),
];

/// Ein Farbwert eines Bildpunkts (RGBA, 0–255).
typedef Rgba = ({int r, int g, int b, int a});

/// Helligkeit eines Bildpunkts (relative Luminanz ohne Gamma, 0–255).
double hell(Rgba c) => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;

/// Größter Unterschied eines Kanals zwischen zwei Bildpunkten.
int farbAbstand(Rgba a, Rgba b) =>
    math.max(math.max((a.r - b.r).abs(), (a.g - b.g).abs()), (a.b - b.b).abs());

/// Ein Farbton als Bildpunktwert (RGBA, 0–255).
Rgba bildpunkt(Color farbe) => (
  r: (farbe.r * 255).round(),
  g: (farbe.g * 255).round(),
  b: (farbe.b * 255).round(),
  a: (farbe.a * 255).round(),
);

/// Ein Bildpunktwert als Hex-Text (`#rrggbb`) für Meldungen.
String hex(Rgba c) =>
    '#${[c.r, c.g, c.b].map((k) => k.toRadixString(16).padLeft(2, '0')).join()}';

/// Mit welcher Deckkraft (0 bis 1) steht die Farbe [voll] im Bildpunkt
/// [beobachtet] vor dem Hintergrund [grund]? Gegengezeichnet wird über den
/// Kanal, in dem sich Farbe und Hintergrund am meisten unterscheiden – dort
/// ist die Rechnung am genauesten.
double deckkraft(Rgba beobachtet, Rgba voll, Rgba grund) {
  var beste = 0.0;
  var groessteSpanne = 0;
  for (final (b, v, g) in [
    (beobachtet.r, voll.r, grund.r),
    (beobachtet.g, voll.g, grund.g),
    (beobachtet.b, voll.b, grund.b),
  ]) {
    final spanne = (v - g).abs();
    if (spanne > groessteSpanne) {
      groessteSpanne = spanne;
      beste = ((b - g) / (v - g)).clamp(0.0, 1.0);
    }
  }
  return beste;
}

/// Die Farbe, die entsteht, wenn [voll] mit der Deckkraft [anteil] vor dem
/// Hintergrund [grund] steht.
Rgba mischung(double anteil, Rgba voll, Rgba grund) => (
  r: (anteil * voll.r + (1 - anteil) * grund.r).round(),
  g: (anteil * voll.g + (1 - anteil) * grund.g).round(),
  b: (anteil * voll.b + (1 - anteil) * grund.b).round(),
  a: 255,
);

/// Sagt Kosmo im Satz [satz], dass in der aktuellen Welt noch [n] Orte
/// fehlen (Annahme A5: „Auf dem Wunschmond musst du noch zwei Orte
/// schaffen“; Entwurf: „noch {n} Ort{e}“, bei einem fehlenden Ort
/// „noch einen Ort“)? Die Zahl darf als Wort oder Ziffer stehen.
bool hinweisNenntFehlendeOrte(String satz, int n) => switch (n) {
  1 => RegExp(r'noch einen Ort(?![a-zäöü])').hasMatch(satz),
  2 => RegExp(r'noch (2|zwei) Orte(?![a-zäöü])').hasMatch(satz),
  3 => RegExp(r'noch (3|drei) Orte(?![a-zäöü])').hasMatch(satz),
  _ => throw ArgumentError.value(n, 'n', 'Nur 1 bis 3 fehlende Orte.'),
};

/// Nennt der Satz [satz] genau die Zahl fehlender Orte – und keine andere?
bool hinweisNenntNurDieseZahl(String satz, int n) =>
    [for (var m = 1; m <= 3; m++) m]
        .every((m) => hinweisNenntFehlendeOrte(satz, m) == (m == n));

/// Die Zahl fehlender Orte, die Kosmo im Satz [satz] nennt (0, wenn keine
/// seiner drei Zahlen darinsteckt).
int genannteFehlendeOrte(String satz) => [
  for (var m = 1; m <= 3; m++)
    if (hinweisNenntFehlendeOrte(satz, m)) m,
].fold(0, (a, b) => a + b);

/// Nennt der Hinweis [satz] die Welt, an der noch etwas fehlt ([aktuelleWelt]
/// = ihre Stelle in der Planeten-Leiste: 1 die bisherige Welt, 2 der
/// Wunschmond, …)? Bei einer neuen Welt sagt Kosmo ihren Namen (A5: „Auf dem
/// Wunschmond musst du …“). Die bisherige Welt steht das Kind gerade vor
/// sich – hier genügt „hier“ oder ihr Name.
bool hinweisNenntAktuelleWelt(String satz, {required int aktuelleWelt}) {
  if (aktuelleWelt <= 1) {
    return RegExp(r'\bhier\b', caseSensitive: false).hasMatch(satz) ||
        satz.contains('MünzRakete') ||
        RegExp(r'Welt\s*1').hasMatch(satz);
  }
  return satz.contains(planetenDerSpezifikation[aktuelleWelt - 1].name);
}

/// Nennt Kosmo im Satz [satz] den Planeten an [stelle] beim Namen (Entwurf:
/// „{welt} ist noch geschlossen.“)?
bool satzNenntPlanet(String satz, int stelle) =>
    stelle >= 2 && satz.contains(planetenDerSpezifikation[stelle - 1].name);

/// Ist der Satz [satz] ein sauberer, kindgerechter Kosmo-Satz – ohne
/// stehengebliebene Platzhalter der Textvorlage („{n}“), ohne
/// Programmwort („null“) und ohne Vorwurf?
bool hinweisIstSauber(String satz) {
  const keinePlatzhalter = ['{', '}', 'null', 'NULL', 'NaN', 'Infinity'];
  const keinVorwurf = [
    'Fehler',
    'verboten',
    'Strafe',
    'verloren',
    'nicht erlaubt',
    'gescheitert',
    'nicht geschafft',
  ];
  final klein = satz.toLowerCase();
  return !keinePlatzhalter.any(satz.contains) &&
      !keinVorwurf.any((wort) => klein.contains(wort.toLowerCase()));
}

/// Geldbetrag-Muster der Bildschirmtexte („1,50 €“, „noch 0,80 €“, „2 €“).
final RegExp _geldMuster = RegExp(r'(\d+)(?:,(\d{2}))?\s*€');

/// Ein laufender Abnahme-Ablauf: „Gerätespeicher“, Sprachausgabe und
/// Netzwerk-Fänger des Tests und die Schritte eines Kindes auf dem Tablet.
class Ap5Lauf {
  Ap5Lauf._(this.tester);

  /// Der Test-Rahmen des laufenden Tests.
  final WidgetTester tester;

  /// „Gerätespeicher“: echtes Temporärverzeichnis mit der Spielstanddatei.
  late final Directory geraeteSpeicher;

  /// Die Spielstanddatei auf dem „Gerät“.
  late final File hauptdatei;

  /// Fängt jeden Versuch, das Netzwerk zu benutzen (die App arbeitet
  /// komplett offline).
  final NetzFaenger netz = NetzFaenger();

  /// Die Sprachausgabe des Tests: zeichnet jeden Satz auf, den Kosmo sagt.
  final FakeSpeechService sprache = FakeSpeechService();

  /// Fire HD 10 quer (1920×1200 px bei DPR 1,5 – 1280×800 dp).
  static const Size fireHd10Quer = Size(1920, 1200);

  /// Größtes Ziel-Tablet quer, 1920×1200 dp bei DPR 1 (Lenovo Tab M10 Plus
  /// Klasse; die größte Tablet-Prüfgröße des Projekts, `querGross` in
  /// `test/helfer/pruefgroessen.dart`). Die App läuft fest im Querformat
  /// (`main.dart`), darum prüft die Abnahme kein Hochformat.
  static const Size tabletGrossQuer = Size(1920, 1200);

  /// Startet einen Ablauf auf einem Tablet der Zielhardware: [physisch] sind
  /// die Bildschirmgröße in Pixeln bei [dpr]; ohne Angabe der Fire HD 10
  /// quer. Aufräumen (Temporärverzeichnis, Netzwerk-Fänger, Bildschirmgröße)
  /// registriert der Ablauf selbst.
  static Ap5Lauf starten(
    WidgetTester tester, {
    Size physisch = fireHd10Quer,
    double dpr = 1.5,
  }) {
    final lauf = Ap5Lauf._(tester);
    tester.view.physicalSize = physisch;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    lauf.geraeteSpeicher = Directory.systemTemp.createTempSync(
      'muenzrakete_welten_ap5_',
    );
    lauf.hauptdatei = File(
      '${lauf.geraeteSpeicher.path}${Platform.pathSeparator}'
      '${DateiPersistenz.dateiName}',
    );
    addTearDown(() async {
      try {
        await lauf.geraeteSpeicher.delete(recursive: true);
      } on FileSystemException {
        // Reste im Temporärverzeichnis sind für die Prüfung ohne Belang.
      }
    });

    final vorher = HttpOverrides.current;
    HttpOverrides.global = lauf.netz;
    addTearDown(() => HttpOverrides.global = vorher);
    return lauf;
  }

  /// Logische Bildschirmgröße in dp.
  Size get bildschirm =>
      tester.view.physicalSize / tester.view.devicePixelRatio;

  bool sichtbar(String schluessel) =>
      find.byKey(Key(schluessel)).evaluate().isNotEmpty;

  /// Wartet, bis [bereit] zutrifft: Pumpt Frames und lässt den echten
  /// Event-Loop für Datei-Ein-/ausgabe laufen.
  Future<void> warteBis(
    bool Function() bereit,
    String grund, {
    int versuche = 2000,
  }) async {
    for (var versuch = 0; versuch < versuche; versuch++) {
      await tester.pump();
      if (bereit()) return;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    fail(grund);
  }

  // -------------------------------------------------------------------------
  // App öffnen, Spielstand auf dem „Gerät“
  // -------------------------------------------------------------------------

  /// Öffnet die App komplett neu (frische App-Instanz, lädt aus der Datei im
  /// „Gerätespeicher“) und wartet, bis ein Startbildschirm steht. Die App
  /// steht in einer Zeichen-Grenze ([RepaintBoundary]): Sie ist der ganze
  /// Bildschirm, den [bildaufnahme] für Bildpunkt-Messungen aufnimmt.
  Future<void> appOeffnen() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      RepaintBoundary(
        child: MuenzRaketeApp(
          persistenz: DateiPersistenz(
            verzeichnis: () async => geraeteSpeicher,
            dateisystem: const IoDateisystem(),
          ),
          sound: FakeSoundService(),
          sprache: sprache,
        ),
      ),
    );
    await warteBis(
      () =>
          sichtbar('welt_zurueck_button') ||
          sichtbar('alters_abfrage_screen') ||
          sichtbar('charakter_vorschau') ||
          sichtbar('start_button'),
      'Die App hat den Startbildschirm nach 40 s nicht erreicht.',
    );
    await tester.pumpAndSettle();
  }

  Map<String, Object?>? hauptdateiLesen() => hauptdatei.existsSync()
      ? jsonDecode(hauptdatei.readAsStringSync()) as Map<String, Object?>
      : null;

  /// Schreibt einen Spielstand als Datei auf den „Gerätespeicher“ – im
  /// Format der App (`GameState.toJson`) oder als Altstand von vor der
  /// Welt-Struktur (`altstandVersion1`).
  void hauptdateiSchreiben(Map<String, Object?> stand) {
    hauptdatei.writeAsStringSync(jsonEncode(stand));
  }

  /// Wartet, bis die Spielstanddatei auf dem Gerät [erwartet] erfüllt.
  Future<void> warteAufDatei(
    bool Function(Map<String, Object?> datei) erwartet,
    String was,
  ) => warteBis(() {
    final datei = hauptdateiLesen();
    return datei != null && erwartet(datei);
  }, '$was steht nicht in der Spielstanddatei auf dem Gerät.');

  /// Die geschafften Orte (Schlüssel) der [welt] in der Datei.
  Set<String> dateiGeschaffteOrte(WeltId welt) {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return const {};
    final eintraege = fortschritt[welt.name];
    if (eintraege is! Map) return const {};
    return {
      for (final MapEntry(:key, :value) in eintraege.entries)
        if (value is Map && value['geschafft'] == true) key.toString(),
    };
  }

  /// Legt beim ersten Start ohne Spielstand einen Charakter (Locken) mit
  /// [alter] an und wartet, bis das Kind in der Übersicht steht.
  Future<void> neuesKind(int alter) async {
    await appOeffnen();
    expect(
      find.byKey(const Key('charakter_vorschau')),
      findsOneWidget,
      reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.',
    );
    await tester.tap(find.byKey(const Key('frisur_chip_locken')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle();
    await alterBeantworten(tester, alter);
    await warteBis(
      () => sichtbar('welt_zurueck_button'),
      '„Los geht’s!“ hat nicht in die Übersicht geführt.',
    );
    await tester.pumpAndSettle();
    await warteAufDatei(
      (d) => d['alter'] == alter && d['character'] != null,
      'Der neue Spielstand mit Alter $alter',
    );
  }

  /// Öffnet die App mit einem Spielstand, der schon auf dem „Gerät“ liegt
  /// (ein Kind, das schon gespielt hat), und tippt das Alter an, falls die
  /// App noch danach fragt. Danach steht das Kind in der Übersicht.
  Future<void> bestandskindOeffnen(int alter) async {
    await appOeffnen();
    expect(
      find.byKey(const Key('charakter_vorschau')),
      findsNothing,
      reason:
          'Mit Spielstand auf dem Gerät beginnt die App nicht in der '
          'Charaktererstellung.',
    );
    if (sichtbar('alters_abfrage_screen')) {
      await alterBeantworten(tester, alter);
      await warteBis(
        () => sichtbar('welt_zurueck_button'),
        'Nach der Altersangabe steht das Kind in der Übersicht.',
      );
      await tester.pumpAndSettle();
    }
    await warteAufDatei(
      (d) => d['alter'] == alter,
      'Das Alter $alter im Spielstand',
    );
  }

  /// Ein Spielstand (Format der App), in dem die Welten [fertig] vollständig
  /// geschafft sind und die Welten in [teilweise] ihre ersten Orte (Anzahl
  /// je Welt). Die Orts-Schlüssel kommen aus dem Welt-Katalog – welche
  /// Orte eine Welt hat, legt die App mit ihren Paketen fest.
  Map<String, Object?> standMitWelten({
    required List<WeltId> fertig,
    Map<WeltId, int> teilweise = const {},
    int alter = 8,
  }) => GameState(
    character: const Character(),
    alter: alter,
    fortschritt: {
      for (final welt in [...fertig, ...teilweise.keys])
        welt: {
          for (final (i, ort) in WeltKatalog.orte(welt).indexed)
            if (fertig.contains(welt) || i < (teilweise[welt] ?? 0))
              ort: const OrtFortschritt(geschafft: true, sterne: 3),
        },
    },
  ).toJson();

  /// Ein Altstand von vor der Welt-Struktur (Version 1): ein Kind, das
  /// schon gespielt hat – 5 Sterne, 130 XP, 3,40 € Taschengeld.
  Map<String, Object?> altstand() =>
      altstandVersion1(charakter: const Character());

  // -------------------------------------------------------------------------
  // Die Planeten-Leiste: Karten nach ihrer Stelle von links
  // -------------------------------------------------------------------------

  /// Trägt das Widget [w] den Schlüssel einer Planeten-Karte (`planet_…`)?
  static bool _istPlanetenKarte(Widget w) {
    final schluessel = w.key;
    return schluessel is ValueKey<String> &&
        schluessel.value.startsWith('planet_');
  }

  /// Die Planeten-Karten der Leiste von links nach rechts. Gefunden über
  /// ihre Schlüssel (äußerstes `planet_…`-Element jeder Karte; was die Karte
  /// selbst daran an Schlüsseln trägt, zählt nicht noch einmal) – welche
  /// Welt dahintersteht, sagen die Tests nicht aus dem Schlüssel, sondern
  /// aus dem, was das Kind sieht und hört.
  List<Element> planeten() {
    expect(
      find.byKey(const Key('planeten_leiste')),
      findsOneWidget,
      reason: 'Die Übersicht hat die Planeten-Leiste.',
    );
    final leiste = tester.element(find.byKey(const Key('planeten_leiste')));
    final karten = <Element>[];
    void besuche(Element knoten) {
      if (_istPlanetenKarte(knoten.widget)) {
        karten.add(knoten);
        return;
      }
      knoten.visitChildren(besuche);
    }

    leiste.visitChildren(besuche);
    karten.sort((a, b) => rechteck(a).left.compareTo(rechteck(b).left));
    return karten;
  }

  /// Rechteck eines Elements (globale Box).
  Rect rechteck(Element element) {
    final box = element.renderObject! as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Die Planeten-Karte an [stelle] (1 = ganz links, 7 = ganz rechts).
  /// Stehen nicht genug Karten in der Leiste, scheitert der Aufruf.
  Element planet(int stelle) {
    final karten = planeten();
    expect(
      karten.length,
      greaterThanOrEqualTo(stelle),
      reason:
          'An Stelle $stelle steht ein Planet – die Leiste zeigt '
          '${karten.length} Karten.',
    );
    return karten[stelle - 1];
  }

  /// Finder für genau die Planeten-Karte an [stelle]. Das Element wird einmal
  /// aufgelöst – ein Prädikat, das je besuchtem Element die Leiste neu
  /// durchsucht, macht jeden `find.descendant` unnötig langsam.
  Finder planetFinder(int stelle) {
    final karte = planet(stelle);
    return find.byElementPredicate(
      (e) => identical(e, karte),
      description: 'Planet an Stelle $stelle',
    );
  }

  /// Tippt das Kind die Mitte der Planeten-Karte an [stelle] an.
  Future<void> planetAntippen(int stelle) async {
    final mitte = rechteck(planet(stelle)).center;
    expect(
      planetFinder(stelle).hitTestable(),
      findsOneWidget,
      reason:
          'Der Planet an Stelle $stelle ist sichtbar und treffbar – ein '
          'Antippen trifft ihn.',
    );
    await tester.tapAt(mitte);
    await tester.pumpAndSettle();
  }

  /// Die Symbol-Bilder mit dem Symbol [symbol] auf der Planeten-Karte an
  /// [stelle].
  Finder symbolAn(int stelle, Symbol symbol) => find.descendant(
    of: planetFinder(stelle),
    matching: find.byWidgetPredicate(
      (w) => w is SymbolBild && w.symbol == symbol,
    ),
  );

  /// Die Schloss-Bilder auf der Planeten-Karte an [stelle].
  Finder schlossAn(int stelle) => symbolAn(stelle, Symbol.schloss);

  /// Texte (auch RichText) auf der Planeten-Karte an [stelle].
  Finder textAn(int stelle) => find.descendant(
    of: planetFinder(stelle),
    matching: find.byWidgetPredicate((w) => w is Text || w is RichText),
  );

  /// Das Rechteck der Planeten-Scheibe in der Kartenmitte (der farbige
  /// Kreis innerhalb des Fortschrittsrings): der kleinste kreisförmige,
  /// gefüllte Kasten der Karte.
  Rect scheibenRechteck(int stelle) {
    final kreise = find
        .descendant(
          of: planetFinder(stelle),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).shape == BoxShape.circle &&
                (w.decoration as BoxDecoration).color != null &&
                (w.decoration as BoxDecoration).color != Colors.transparent,
          ),
        )
        .evaluate();
    Rect klein = tester.getRect(planetFinder(stelle));
    for (final kreis in kreise) {
      final rect = rechteck(kreis);
      if (rect.width <= klein.width) klein = rect;
    }
    expect(
      kreise,
      isNotEmpty,
      reason: 'Der Planet an Stelle $stelle hat eine farbige Scheibe.',
    );
    return klein;
  }

  /// Ein Bild des ganzen Bildschirms (Grafiken vorher aufgelöst, wie für
  /// die Bildschirmfotos); Bildpunkte sind über globale Positionen lesbar.
  Future<Bild> bildaufnahme() async {
    await pumpeFuerGolden(tester);
    return bilddaten(tester, find.byType(MuenzRaketeApp).first);
  }

  /// Die durchschnittliche Farbe der Planeten-Scheibe an [stelle]: eine
  /// Ringbahn kurz innerhalb ihres Randes, frei vom Symbol in der Mitte.
  Future<Rgba> scheibenFarbe(int stelle, Bild bild) async {
    final scheibe = scheibenRechteck(stelle);
    final mitte = scheibe.center;
    final rand = scheibe.shortestSide / 2;
    final werte = <Rgba>[];
    for (var winkel = 0; winkel < 360; winkel += 15) {
      for (final anteil in const [0.86, 0.9, 0.94]) {
        final bogen = winkel * math.pi / 180;
        final stelleAmRing =
            mitte + Offset(math.cos(bogen), math.sin(bogen)) * rand * anteil;
        final wert = bild.an(stelleAmRing);
        if (wert.a >= 0) werte.add(wert);
      }
    }
    expect(werte, isNotEmpty, reason: 'Die Scheibe liegt im Bild.');
    int mittel(int Function(Rgba) kanal) {
      final alle = werte.map(kanal).toList()..sort();
      return alle[alle.length ~/ 2];
    }

    return (
      r: mittel((c) => c.r),
      g: mittel((c) => c.g),
      b: mittel((c) => c.b),
      a: 255,
    );
  }

  /// Die durchschnittliche Farbe des Hintergrunds rund um die
  /// Planeten-Karte an [stelle] (Hintergrund der Leiste ohne die Karte).
  Future<Rgba> hintergrundAn(int stelle, Bild bild) async {
    final karte = rechteck(planet(stelle));
    final stellen = <Offset>[
      Offset(karte.left - 5, karte.center.dy),
      Offset(karte.right + 5, karte.center.dy),
      Offset(karte.center.dx, karte.top - 2),
      Offset(karte.center.dx, karte.bottom + 2),
    ];
    final werte = <Rgba>[
      for (final p in stellen)
        if (bild.an(p).a >= 0) bild.an(p),
    ];
    expect(werte, isNotEmpty, reason: 'Um den Planeten ist Hintergrund.');
    return (
      r: werte.map((c) => c.r).reduce((a, b) => a + b) ~/ werte.length,
      g: werte.map((c) => c.g).reduce((a, b) => a + b) ~/ werte.length,
      b: werte.map((c) => c.b).reduce((a, b) => a + b) ~/ werte.length,
      a: 255,
    );
  }

  /// Anteil der Bildpunkte im Rechteck [rect], die sich von [grund] deutlich
  /// abheben (Grund: Farbe der Fläche an der linken oberen Ecke).
  Future<double> sichtbarerAnteil(
    Bild bild,
    Rect rect, {
    required int abstand,
  }) async {
    final grund = bild.an(rect.topLeft + const Offset(0.5, 0.5));
    var gesamt = 0;
    var sichtbar = 0;
    for (var x = rect.left + 0.5; x < rect.right; x += 1) {
      for (var y = rect.top + 0.5; y < rect.bottom; y += 1) {
        final wert = bild.an(Offset(x, y));
        if (wert.a < 0) continue;
        gesamt++;
        if (farbAbstand(wert, grund) > abstand) sichtbar++;
      }
    }
    return gesamt == 0 ? 0 : sichtbar / gesamt;
  }

  // -------------------------------------------------------------------------
  // Kosmo: Sprechblase und Sprachausgabe
  // -------------------------------------------------------------------------

  /// Was in Kosmos Sprechblase steht (der ganze Satz).
  String blasenText() =>
      tester.widget<Text>(find.byKey(const Key('companion_text'))).data!;

  /// Die Sätze, die Kosmo seit App-Start gesagt hat, in Reihenfolge.
  List<String> get gesprochen => sprache.aufrufe;

  /// Kosmos letzter Satz.
  String zuletztGesprochen() => gesprochen.last;

  /// Ist der Sprechblasen-Text vollständig zu sehen – ungekürzt und
  /// vollständig innerhalb der Blase und des Bildschirms?
  void pruefeBlaseVollstaendig(String wo) {
    final absatz = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(const Key('companion_text')),
        matching: find.byType(RichText),
      ),
    );
    expect(
      absatz.didExceedMaxLines,
      isFalse,
      reason: '$wo: Kosmos Satz in der Sprechblase ist nicht gekürzt.',
    );
    final text = tester.getRect(find.byKey(const Key('companion_text')));
    final blase = tester.getRect(
      find.byKey(const Key('companion_sprechblase')),
    );
    expect(
      blase.contains(text.topLeft) && blase.contains(text.bottomRight),
      isTrue,
      reason:
          '$wo: Kosmos Satz liegt vollständig in der Sprechblase '
          '($text in $blase).',
    );
    expect(
      (Offset.zero & bildschirm).contains(blase.topLeft) &&
          (Offset.zero & bildschirm).contains(blase.bottomRight),
      isTrue,
      reason: '$wo: Kosmos Sprechblase liegt vollständig auf dem Bildschirm.',
    );
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium,
  /// darf keinen Test scheitern lassen.
  Future<void> fotografieren(String name) async {
    try {
      await pumpeFuerGolden(tester);
      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } catch (e) {
      debugPrint('Bildschirmfoto $name konnte nicht erstellt werden: $e');
    }
  }

  // -------------------------------------------------------------------------
  // Die drei Minispiele der bisherigen Welt, gespielt wie ein Kind
  // -------------------------------------------------------------------------

  Future<void> ziehe(Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
    await tester.pumpAndSettle();
  }

  /// Öffnet den Ort [ort] über seine Kachel in der Übersicht und startet
  /// das Minispiel mit der Auswahl-Karte [spielKarte].
  Future<void> minispielOeffnen(String ort, Finder spielKarte) async {
    expect(
      find.byKey(Key('ort_karte_$ort')),
      findsOneWidget,
      reason: 'Die Übersicht zeigt die Kachel des Orts „$ort“.',
    );
    await tester.tap(find.byKey(Key('ort_karte_$ort')));
    await tester.pumpAndSettle();
    await tester.tap(spielKarte);
    await tester.pumpAndSettle();
  }

  /// Spielt eine Geldstadt-Runde (jedes Geldstück in seine Kiste, dann in
  /// der richtigen Reihenfolge ins Regal) und kehrt in die Übersicht
  /// zurück.
  Future<void> geldstadtSpielen() async {
    // Jede Runde beginnt mit Aufgaben-Set 1 (deterministisch).
    GeldstadtSortieren.rundeZuruecksetzen();
    await minispielOeffnen(
      Welt1Orte.geldstadt,
      find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
    );
    const moegliche = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000];
    final stuecke = [
      for (final cent in moegliche)
        if (find.byKey(Key('geldstueck_$cent')).evaluate().isNotEmpty) cent,
    ];
    expect(stuecke, isNotEmpty, reason: 'Die Geldstadt legt Geldstücke aus.');
    for (final cent in stuecke) {
      await ziehe(
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(Key('kiste_$cent')),
      );
    }
    final sortiert = [...stuecke]..sort();
    for (final (i, cent) in sortiert.indexed) {
      await ziehe(
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(Key('fach_$i')),
      );
    }
    await zurueckInDieUebersicht();
  }

  /// Ein Geldbetrag im Text eines Preisschilds oder Rest-Zählers („1,50 €“,
  /// „noch 0,80 €“, „2 €“) in Cent; `null`, wenn kein Betrag darinsteht
  /// („bezahlt!“, „voll!“).
  int? geldCent(String text) {
    final treffer = _geldMuster.firstMatch(text);
    if (treffer == null) return null;
    return int.parse(treffer.group(1)!) * 100 +
        (treffer.group(2) == null ? 0 : int.parse(treffer.group(2)!));
  }

  /// Der Text (das erste `Text`-Widget) in [bereich] – auch, wenn der
  /// Schlüssel selbst am `Text`-Widget steht (Rest-Zähler).
  String textIn(Finder bereich) => tester
      .widget<Text>(
        find
            .descendant(
              of: bereich,
              matching: find.byType(Text),
              matchRoot: true,
            )
            .first,
      )
      .data!;

  /// Die Namens-Suffixe aller Widgets mit einem Schlüssel
  /// `<praefix>_<suffix>` (z. B. `ware_apfel`, `geldstueck_200`), von links
  /// nach rechts – was das Kind auf dem Bildschirm sieht.
  List<String> schluesselMitPraefix(String praefix) {
    final voll = '${praefix}_';
    final elemente = find
        .byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key as ValueKey<String>).value.startsWith(voll),
        )
        .evaluate()
        .toList();
    double links(Element e) =>
        tester.getRect(find.byElementPredicate((x) => identical(x, e))).left;
    elemente.sort((a, b) => links(a).compareTo(links(b)));
    return [
      for (final e in elemente)
        ((e.widget.key as ValueKey<String>).value).substring(voll.length),
    ];
  }

  /// Spielt einen fehlerfreien Einkauf – wie ein Kind ohne Lesen: die erste
  /// Ware im Regal antippen, Münzen aus dem Beutel auf die Kasse ziehen, bis
  /// der Preis bezahlt ist, kam zu viel in die Kasse, das Wechselgeld aus der
  /// Schublade holen – und kehrt in die Übersicht zurück. Gelesen wird nur,
  /// was auf dem Bildschirm steht (Preisschild, Rest-Zähler); die Werte
  /// kommen aus der Schwierigkeit des Alters (A2), nicht aus diesem Kit.
  Future<void> einkaufsladenSpielen() async {
    await minispielOeffnen(
      Welt1Orte.einkaufsladen,
      find.byKey(Key('spiel_karte_${EinkaufsladenBezahlen.idWert}')),
    );
    await einkaufsladenLoesen();
    await zurueckInDieUebersicht();
  }

  /// Spielt eine Sparabenteuer-Runde – wie ein Kind ohne Lesen: die kleinste
  /// Münze, die in den offenen Rest passt, ins Sparschwein ziehen, bis das
  /// Sparziel voll ist – und kehrt in die Übersicht zurück. Die Werte kommen
  /// aus der Schwierigkeit des Alters (A2), nicht aus diesem Kit.
  Future<void> sparabenteuerSpielen() async {
    await minispielOeffnen(
      Welt1Orte.bank,
      find.byKey(const Key('bank_minigame_karte')),
    );
    await sparabenteuerLoesen();
    await zurueckInDieUebersicht();
  }

  /// Löst den Einkaufsladen von vorne (erste Ware im Regal antippen) und
  /// liefert, ob das Kind Wechselgeld holen musste.
  Future<bool> einkaufsladenLoesen() async {
    final waren = schluesselMitPraefix('ware');
    expect(waren, isNotEmpty, reason: 'Das Regal zeigt Waren.');
    final ware = waren.first;
    var wechselgeld = false;
    final preis = geldCent(textIn(find.byKey(Key('preis_$ware'))));
    expect(preis, isNotNull, reason: 'Die Ware „$ware“ trägt ein Preisschild.');
    await tester.tap(find.byKey(Key('ware_$ware')));
    await tester.pumpAndSettle();

    for (var zug = 0; zug < 30 && !sichtbar('belohnung'); zug++) {
      if (sichtbar('phase_wechselgeld')) {
        wechselgeld = true;
        final rest =
            geldCent(textIn(find.byKey(const Key('wechselgeld_rest')))) ?? 0;
        final schublade = schluesselMitPraefix(
          'schublade',
        ).map(int.parse).toList()..sort((a, b) => b.compareTo(a));
        final passt = schublade.where((c) => c <= rest);
        expect(
          passt,
          isNotEmpty,
          reason:
              'Für das offene Wechselgeld ($rest ct) liegt eine passende '
              'Münze in der Schublade ($schublade).',
        );
        await ziehe(
          find.byKey(Key('schublade_${passt.first}')),
          find.byKey(const Key('wechselgeld_fach')),
        );
        continue;
      }
      final bezahlt =
          geldCent(textIn(find.byKey(const Key('kasse_bezahlt')))) ?? 0;
      final beutel = schluesselMitPraefix('geldstueck').map(int.parse).toList()
        ..sort((a, b) => b.compareTo(a));
      expect(beutel, isNotEmpty, reason: 'Der Beutel hat noch Münzen.');
      final offen = preis! - bezahlt;
      final passt = beutel.where((c) => c <= offen);
      // Passt nichts genau, die kleinste Münze – zu viel gezahlt heißt:
      // Wechselgeld holen.
      final muenze = passt.isEmpty ? beutel.last : passt.first;
      await ziehe(
        find.byKey(Key('geldstueck_$muenze')),
        find.byKey(const Key('kasse')),
      );
    }
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Der Einkauf ist bezahlt – die Belohnung erscheint.',
    );
    return wechselgeld;
  }

  /// Löst das offene Sparabenteuer, wie ein Kind es ohne Lesen spielt: die
  /// kleinste Münze, die in den offenen Rest passt, ins Sparschwein ziehen –
  /// bis das Sparziel voll ist und die Belohnung erscheint. Die Ablenk-Münze
  /// über dem Ziel wird nie geworfen.
  Future<void> sparabenteuerLoesen() async {
    for (var wurf = 0; wurf < 30 && !sichtbar('belohnung'); wurf++) {
      final rest =
          geldCent(textIn(find.byKey(const Key('sparziel_rest')))) ?? 0;
      if (rest <= 0) break;
      final muenzen = schluesselMitPraefix('geldstueck').map(int.parse).toList()
        ..sort((a, b) => a.compareTo(b));
      final passt = muenzen.where((c) => c <= rest);
      expect(
        passt,
        isNotEmpty,
        reason: 'Für den offenen Rest ($rest ct) passt eine Münze ($muenzen).',
      );
      await ziehe(
        find.byKey(Key('geldstueck_${passt.first}')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
    }
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Das Sparziel ist voll – die Belohnung erscheint.',
    );
  }

  /// Schließt die Belohnung („Weiter“) und den Ort und kehrt in die
  /// Übersicht zurück.
  Future<void> zurueckInDieUebersicht() async {
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Eine vollständige Runde endet in der Belohnung.',
    );
    await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Das Kind steht wieder in der Übersicht.',
    );
  }

  /// Steht eine Level-Feier in der Übersicht, tippt das Kind „Weiter“, bis
  /// sie weg ist, und wartet, dass die App den gefeierten Aufstieg gesichert
  /// hat. Steht keine, passiert nichts.
  Future<void> levelFeierWegWennDa() async {
    var versuch = 0;
    while (sichtbar('levelup_feier') && versuch < 3) {
      await tester.tap(find.byKey(const Key('levelup_weiter')));
      await tester.pumpAndSettle();
      versuch++;
    }
    if (versuch == 0) return;
    await warteAufDatei(
      (d) => d['levelAufstiegAusstehend'] == false,
      'Der gefeierte Level-Aufstieg',
    );
  }
}
