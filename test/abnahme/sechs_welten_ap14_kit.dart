import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;
import 'package:muenzrakete/ui/widgets/entscheid_knopf.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/sparschwein.dart';
import 'package:muenzrakete/ui/theme.dart' show AppSpacing;
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../ui/helpers/ui_checks.dart' show kantenToleranz, ueberlappenSichtbar;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart' show SechsWeltenAp6Schritte, assetNameVon;
import 'sechs_welten_ap13_kit.dart';
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP14 (Issue „Sechs neue Welten mit 18
/// Minispielen“): „Leihen kostet etwas“ auf der Zinsinsel – das Kind leiht
/// von Kosmo Geld, gibt die Stücke und dazu die rote Münze aus seinem
/// eigenen Beutel zurück und erkennt ohne Lesen, dass Leihen kostet.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]), betreten die Zinsinsel wie in AP13
/// ([SechsWeltenAp13Schritte.zinsinselBetreten]) und öffnen den Ort über seine
/// Kachel ([SechsWeltenAp14Schritte.leihOeffnen]). Alles, was das Kind
/// entscheidet, lesen die Tests vom Bildschirm – nicht aus dem Spielzustand:
///
/// - [leihWerteJeStufe]: geliehener und zurückzugebender Betrag je
///   Altersstufe aus Tabelle 1 der Spezifikation (Spalten 1–3 auf die drei
///   Altersstufen der App), dazu die Stücke, in denen das Kind das Geld sieht.
/// - Das Geld auf Kosmos Hand ([SechsWeltenAp14Schritte.leihAngebotStuecke]),
///   die Stücke beim Kind ([SechsWeltenAp14Schritte.leihGelieheneBeimKind])
///   und in der Rückgabe-Leiste
///   ([SechsWeltenAp14Schritte.leihSlotGold]) als Münzen – so, wie das Kind
///   sie zählt; die rote Münze ([SechsWeltenAp14Schritte.leihSlotRot],
///   [SechsWeltenAp14Schritte.leihRoteTippbar]) als eigenes Bild.
/// - [SechsWeltenAp14Schritte.leihFortschritt]: die Sterne und die rote
///   Münze im Kopf-Chip.
/// - [SechsWeltenAp14Schritte.leihFertigOhneRote]: der Fehlversuch – die
///   Leiste wackelt, Kosmo erklärt, nichts ist geschafft.
/// - [SechsWeltenAp14Schritte.pruefeLeihOhneLesen]: keine Tastatur, jeder
///   Knopf trägt ein Bild, alle Beträge sind Münzen, Kosmo, Hand, Beutel und
///   rote Münze sind Bilder; kein Rechenausdruck.
/// - [SechsWeltenAp14Schritte.pruefeLeihLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt – abgeschaltete Flächen (unter einem
///   `IgnorePointer`: der gedämpfte „Fertig“-Knopf, solange noch Stücke beim
///   Kind liegen) sind keine Touch-Ziele und müssen nur untreffbar sein;
///   dazu die Karten der Szene gegen die Rahmen-Deko
///   ([SechsWeltenAp14Schritte.pruefeLeihKarten]): Kosmos Figur überlappt
///   seine Angebots-Karte nicht (mindestens 12 dp dazwischen – mit der
///   40-sp-Ziffer ab Stufe 3 wächst die Karte nach oben) und hält 12 dp zur
///   Kopfzeile; Angebot, Rückgabe-Leiste, „Dein Geld“ und Knopf-Zeile
///   überlappen einander nicht.
///
/// Die Member tragen den Vorsatz `leih`, weil andere Kits (AP13: `bank…`)
/// Extensionen auf demselben [Ap5Lauf] sind.

/// Die Werte von „Leihen kostet etwas“ je Altersstufe aus Tabelle 1 der
/// Spezifikation (Zeile „Leihen kostet etwas“, Spalten 1–3 auf die drei
/// Altersstufen der App: 6–7, 8–9, 10 Jahre): „5 € leihen, 6 € zurück“ /
/// „5 €, 6 €“ / „10 €, 12 €“.
typedef LeihStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Was Kosmo leiht (Cent): 5 / 5 / 10 €.
  int geliehenCent,

  /// Was das Kind zurückgeben muss (Cent): 6 / 6 / 12 €.
  int zurueckCent,

  /// Wert eines Stücks (Cent): Kosmo leiht fünf gleich große Stücke – bis
  /// Stufe 2 fünf 1-€-Stücke, ab Stufe 3 fünf 2-€-Stücke; die rote Münze ist
  /// genauso groß wie ein Stück (der Mehrpreis: 1 / 1 / 2 €).
  int stueckCent,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen; bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<LeihStufeWerte> leihWerteJeStufe = [
  (
    alter: 7,
    geliehenCent: 500,
    zurueckCent: 600,
    stueckCent: 100,
    mitZiffer: false,
  ),
  (
    alter: 9,
    geliehenCent: 500,
    zurueckCent: 600,
    stueckCent: 100,
    mitZiffer: false,
  ),
  (
    alter: 10,
    geliehenCent: 1000,
    zurueckCent: 1200,
    stueckCent: 200,
    mitZiffer: true,
  ),
];

/// Was das Leihen kostet (Cent): zurückzugebender minus geliehener Betrag.
int leihKostenCent(LeihStufeWerte stufe) =>
    stufe.zurueckCent - stufe.geliehenCent;

/// Zahl der Stücke, die Kosmo leiht (fünf gelbe und eine rote Münze –
/// Entwurf: „5 gelbe + 1 rote Münze“).
const int leihStueckZahl = 5;

/// Die Stücke, in denen das Kind das geliehene Geld sieht (Cent, fünf gleich
/// große).
List<int> leihStuecke(LeihStufeWerte stufe) =>
    List.filled(leihStueckZahl, stufe.stueckCent);

/// Ein Geldbetrag in Worten, wie Kosmo ihn sagt: ganze Euro als „6 Euro“.
String leihWorte(int cent) => '${cent ~/ 100} Euro';

/// Bild-Name der roten Münze (Datei ohne Pfad und Endung) – wie
/// [assetNameVon] ihn liest.
const String leihRoteMuenzeName = 'muenze_rot';

/// Bild-Name der Hand mit dem Geld (Kachel, Knopf „Geld nehmen“, Demo,
/// Abzeichen der Belohnung).
const String leihHandName = 'leihen_hand';

/// Rechenausdruck, der auf dem Bildschirm nichts zu suchen hat: Das Kind
/// legt Münzen zurück – es rechnet nicht.
final RegExp leihRechenAusdruck = RegExp(
  r'[×÷=]|\bmal\b|geteilt|\d\s*(plus|minus)\s*\d',
  caseSensitive: false,
);

/// Ist [element] für das Kind abgeschaltet – liegt unter einem aktiven
/// [IgnorePointer] (oder [AbsorbPointer])? Dann reagiert es auf keinen Tipp.
bool _istAbgeschaltet(Element element) {
  var abgeschaltet = false;
  element.visitAncestorElements((vorfahre) {
    final w = vorfahre.widget;
    if ((w is IgnorePointer && w.ignoring) ||
        (w is AbsorbPointer && w.absorbing)) {
      abgeschaltet = true;
      return false;
    }
    return true;
  });
  return abgeschaltet;
}

/// Die Schritte und Lesungen der AP14-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp14Schritte on Ap5Lauf {
  /// Der Eintrag von „Leihen kostet etwas“ in der Datei auf dem „Gerät“
  /// (`null`, solange der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiLeihen() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.zinsinsel.name];
    if (eintraege is! Map) return null;
    final leihen = eintraege['leihen'];
    return leihen is Map ? Map<String, Object?>.from(leihen) : null;
  }

  // -------------------------------------------------------------------------
  // Die Kachel auf der Zinsinsel
  // -------------------------------------------------------------------------

  /// Die Bilder (Bild-Namen ohne Pfad und Endung) auf der Grafik-Fläche der
  /// Orts-Kachel [ort].
  Set<String> leihKachelBilder(String ort) => {
    for (final e
        in find
            .descendant(
              of: find.descendant(
                of: ortKachel(ort),
                matching: find.byKey(const Key('kachel_grafik')),
              ),
              matching: find.byType(Image),
            )
            .evaluate())
      if ((e.widget as Image).image is AssetImage) assetNameVon(e.widget as Image),
  };

  /// Die Zeichen auf der Grafik-Fläche der Orts-Kachel [ort], wie das Kind
  /// sie ohne Lesen sieht: Bilder, Symbole und Figuren.
  Set<String> leihKachelZeichen(String ort) => {
    for (final e
        in find
            .descendant(
              of: find.descendant(
                of: ortKachel(ort),
                matching: find.byKey(const Key('kachel_grafik')),
              ),
              matching: find.byWidgetPredicate(
                (w) => w is Image || w is SymbolBild || w is Sparschwein,
              ),
            )
            .evaluate())
      switch (e.widget) {
        final Image bild => 'bild:${(bild.image as AssetImage?)?.assetName ?? ''}',
        final SymbolBild symbol => 'symbol:${symbol.symbol.name}',
        _ => 'figur:${e.widget.runtimeType}',
      },
  }..remove('bild:');

  /// Deckkraft der Kachel [ort]: unter 1 heißt abgedunkelt (gesperrt).
  double leihAbdunklung(String ort) => tester
      .widget<Opacity>(
        find
            .descendant(of: ortKachel(ort), matching: find.byType(Opacity))
            .first,
      )
      .opacity;

  /// Trägt die Kachel [ort] das Schloss (noch zu)?
  bool leihGesperrt(String ort) => find
      .descendant(
        of: ortKachel(ort),
        matching: find.byKey(const Key('ort_schloss')),
      )
      .evaluate()
      .isNotEmpty;

  /// Öffnet „Leihen kostet etwas“ wie ein Kind über seine Kachel: Die
  /// Kachel steht ohne Schloss und ohne Abdunkelung (offen – spielbar), ist
  /// treffbar und ≥ 48 dp; ein Tipp öffnet den Screen `ort_screen_leihen`.
  Future<void> leihOeffnen({required String wo}) async {
    final kachel = ortKachel('leihen');
    expect(kachel, findsOneWidget, reason: '$wo: Die Kachel „Leihen kostet etwas“ steht auf dem Bildschirm.');
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason: '$wo: Die Kachel „Leihen kostet etwas“ trägt kein Schloss – das Spiel ist offen.',
    );
    expect(
      leihAbdunklung('leihen'),
      1.0,
      reason: '$wo: Die Kachel „Leihen kostet etwas“ ist nicht abgedunkelt – ohne Lesen erkennbar spielbar.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kachel „Leihen kostet etwas“ ist treffbar.',
    );
    expect(
      tester.getSize(kachel).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Kachel „Leihen kostet etwas“ ist ein Touch-Ziel ≥ 48 dp.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_leihen')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Kachel öffnet „Leihen kostet etwas“.',
    );
  }

  // -------------------------------------------------------------------------
  // Lesungen: Knöpfe, Angebot, Stücke beim Kind, Rückgabe, Fortschritt, Ziffern
  // -------------------------------------------------------------------------

  /// Das Wort am Knopf mit dem Schlüssel [schluessel] (`null`, wenn keiner steht).
  String? leihKnopfLabel(String schluessel) {
    final knopf = find.byKey(Key(schluessel));
    if (knopf.evaluate().isEmpty) return null;
    final w = tester.widget(knopf);
    if (w is PrimaryCtaButton) return w.label;
    if (w is EntscheidKnopf) return w.label;
    return null;
  }

  /// Lässt sich der Knopf mit dem Schlüssel [schluessel] antippen – trägt er
  /// einen Tipp-Detektor und steht nicht unter einem `IgnorePointer`? Der
  /// gedämpfte „Fertig“-Knopf (solange noch Stücke beim Kind liegen) ist
  /// abgeschaltet und nicht treffbar.
  bool leihKnopfAktiv(String schluessel) {
    final knopf = find.byKey(Key(schluessel));
    if (knopf.evaluate().isEmpty) return false;
    final element = knopf.evaluate().single;
    if (_istAbgeschaltet(element)) return false;
    return find
        .descendant(of: knopf, matching: find.byType(GestureDetector))
        .evaluate()
        .isNotEmpty;
  }

  /// Die Stücke auf Kosmos Hand (Cent, in Reihenfolge), wie das Kind sie
  /// zählt – leer, wenn Kosmo das Geld nicht mehr hält.
  List<int> leihAngebotStuecke() {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.byKey(Key('leihen_angebot_muenze_$i'));
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    return stuecke;
  }

  /// Hält Kosmo die leere Hand (Platzhalter-Stern) – das Geld liegt beim Kind?
  bool leihAngebotLeer() => sichtbar('leihen_angebot_leer');

  /// Die tippbaren Stücke beim Kind (Cent, in Tipp-Reihenfolge) – nur in der
  /// Rückgabe-Phase, solange noch geliehene Stücke beim Kind liegen.
  List<int> leihGelieheneBeimKind() {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.byKey(Key('leihen_geliehene_muenze_$i'));
      if (muenze.evaluate().isEmpty) break;
      expect(
        tester.widget(muenze),
        isA<InkWell>().having((w) => w.onTap, 'onTap', isNotNull),
        reason: 'Das Stück $i beim Kind ist ein Knopf – ein Tipp legt es in die Rückgabe.',
      );
      stuecke.add(
        tester
            .widget<GeldStueckWidget>(
              find.descendant(of: muenze, matching: find.byType(GeldStueckWidget)),
            )
            .cent,
      );
    }
    return stuecke;
  }

  /// Zeigt der Bereich der geliehenen Stücke das Häkchen – alle sind zurück?
  bool leihGelieheneLeer() => sichtbar('leihen_geliehene_leer');

  /// Steht der Platzhalter (noch kein Geld beim Kind)?
  bool leihPlatzhalterDa() => sichtbar('leihen_geliehene_platzhalter');

  /// Liegt die rote Münze noch im eigenen Beutel des Kindes – als Knopf
  /// (tippbar, in der Rückgabe-Phase)?
  bool leihRoteTippbar() {
    final rote = find.byKey(const Key('leihen_rote_muenze'));
    if (rote.evaluate().isEmpty) return false;
    final w = tester.widget(rote);
    return w is InkWell && w.onTap != null && !_istAbgeschaltet(rote.evaluate().single);
  }

  /// Ist die rote Münze im Beutel gedämpft (Platzhalter – noch nicht da bzw.
  /// schon zurück)?
  bool leihRoteGedaempft() => find
      .descendant(
        of: find.byKey(const Key('leihen_rote_muenze')),
        matching: find.byType(Opacity),
      )
      .evaluate()
      .isNotEmpty;

  /// Die Größe des Tipp-Ziels der roten Münze (dp), `null` ohne Knopf.
  Size? leihRoteKnopfGroesse() {
    final rote = find.byKey(const Key('leihen_rote_muenze'));
    if (rote.evaluate().isEmpty) return null;
    return tester.getSize(rote);
  }

  /// Zahl der Fächer in der Rückgabe-Leiste (fünf goldene und eine rote).
  int leihSlotZahl() {
    var n = 0;
    while (sichtbar('leihen_slot_$n')) {
      n++;
    }
    return n;
  }

  /// Das Stück im goldenen Fach [i] (Cent; `null`, wenn das Fach leer ist).
  int? leihSlotGold(int i) {
    final muenze = find.byKey(Key('leihen_slot_muenze_$i'));
    if (muenze.evaluate().isEmpty) return null;
    return tester.widget<GeldStueckWidget>(muenze).cent;
  }

  /// Liegt die rote Münze im roten Fach [i]?
  bool leihSlotRot(int i) => assetNamenIn(find.byKey(Key('leihen_slot_$i')))
      .contains(leihRoteMuenzeName);

  /// Die Größe des Fachs [i] (dp).
  Size leihSlotGroesse(int i) => tester.getSize(find.byKey(Key('leihen_slot_$i')));

  /// Der Fortschritts-Chip im Kopf: volle Sterne (zurückgelegte Stücke) und
  /// ob die rote Münze schon voll (nicht gedämpft) steht.
  ({int sterne, bool rote}) leihFortschritt() {
    var sterne = 0;
    for (var i = 0; ; i++) {
      final symbol = find.byKey(Key('leihen_fortschritt_$i'));
      if (symbol.evaluate().isEmpty) break;
      if (tester.widget<SymbolBild>(symbol).symbol == Symbol.stern) sterne++;
    }
    final roteGedaempft = find
        .descendant(
          of: find.byKey(const Key('leihen_fortschritt_rote')),
          matching: find.byType(Opacity),
        )
        .evaluate()
        .isNotEmpty;
    return (sterne: sterne, rote: !roteGedaempft);
  }

  /// Die Ziffer mit dem Schlüssel [schluessel] (`null`, wenn keine steht).
  String? leihZiffer(String schluessel) {
    final ziffer = find.byKey(Key(schluessel));
    if (ziffer.evaluate().isEmpty) return null;
    return tester.widget<Text>(ziffer).data;
  }

  /// Die Schriftgröße der Ziffer mit dem Schlüssel [schluessel] (sp; `null`
  /// ohne Ziffer).
  double? leihZifferGroesse(String schluessel) {
    final ziffer = find.byKey(Key(schluessel));
    if (ziffer.evaluate().isEmpty) return null;
    return tester.widget<Text>(ziffer).style?.fontSize;
  }

  /// Der Titel der Belohnung, die gerade steht.
  String leihBelohnungsTitel() =>
      tester.widget<Text>(find.byKey(const Key('belohnung_titel'))).data!;

  /// Der Bild-Name des Abzeichens in der Belohnung – das Bild trägt den
  /// Schlüssel selbst.
  String leihAbzeichenBild() {
    final w = tester.widget(find.byKey(const Key('leihen_abzeichen')));
    expect(w, isA<Image>(), reason: '„leihen_abzeichen“ ist ein Bild.');
    return assetNameVon(w as Image);
  }

  /// Der Bild-Name des Asset-Bilds, das den Schlüssel [schluessel] selbst
  /// trägt (`null`, wenn dort kein Bild steht) – für Kosmo und den Beutel.
  String? leihBildName(String schluessel) {
    final w = find.byKey(Key(schluessel)).evaluate();
    if (w.isEmpty || w.single.widget is! Image) return null;
    return assetNameVon(w.single.widget as Image);
  }

  // -------------------------------------------------------------------------
  // Prüfungen: Intro, ohne Lesen, Layout
  // -------------------------------------------------------------------------

  /// Das Intro von „Leihen kostet etwas“ mit den Werten der Stufe: Kosmo sagt
  /// die Regel per Sprachausgabe (gesprochen wie in der Blase, kindgerecht,
  /// nennt die rote Münze und dass Leihen kostet); auf Kosmos Hand liegen
  /// die fünf gleich großen Stücke der Stufe (Summe = geliehener Betrag), die
  /// Rückgabe-Leiste zeigt sechs leere Fächer (fünf goldene, eine rote), beim
  /// Kind liegt noch nichts (Platzhalter, nichts tippbar), die rote Münze im
  /// eigenen Beutel ist gedämpft und nicht tippbar, der Fortschritts-Chip
  /// zeigt fünf leere Sterne und die gedämpfte rote Münze, die Bild-Demo
  /// (Hand → Stück → rote Münze → Haken) kommt ohne Text aus, „Los!“ mit
  /// Bild; Ziffern erst ab Stufe 3. Liefert Kosmos Satz.
  String pruefeLeihIntro(LeihStufeWerte stufe, {required String wo}) {
    expect(
      sichtbar('ort_screen_leihen'),
      isTrue,
      reason: '$wo: „Leihen kostet etwas“ steht auf dem Bildschirm.',
    );
    final satz = blasenText();
    expect(
      zuletztGesprochen(),
      satz,
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
    );
    expect(
      satz,
      KosmoTexte.leihenAnleitung,
      reason: '$wo: Kosmo erklärt das Leihen („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('rote münze'),
      reason: '$wo: Kosmo kündigt die rote Münze an – der Preis des Leihens („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('leihen kostet'),
      reason: '$wo: Kosmo sagt, dass Leihen kostet („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    expect(
      sprache.hatGesprochen(satz),
      isTrue,
      reason: '$wo: Der Satz ist an die Sprachausgabe gegangen.',
    );
    pruefeBlaseVollstaendig(wo);

    expect(leihKnopfLabel('leihen_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    for (final schluessel in const ['leihen_nehmen', 'leihen_fertig', 'leihen_fertig_wartet']) {
      expect(
        sichtbar(schluessel),
        isFalse,
        reason: '$wo: Im Intro steht kein „$schluessel“ – das Spiel beginnt mit „Los!“.',
      );
    }
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung.');

    // Kosmos Hand: die fünf Stücke der Stufe.
    final stuecke = leihAngebotStuecke();
    expect(
      stuecke,
      leihStuecke(stufe),
      reason:
          '$wo: Auf Kosmos Hand liegen $leihStueckZahl gleich große Stücke '
          'von ${MuenzReihe.kurz(stufe.stueckCent)} – ${MuenzReihe.kurz(stufe.geliehenCent)} '
          'geliehen, ohne Lesen zählbar (Tabelle 1).',
    );
    expect(
      stuecke.fold(0, (a, b) => a + b),
      stufe.geliehenCent,
      reason: '$wo: Die Stücke auf Kosmos Hand sind zusammen ${MuenzReihe.kurz(stufe.geliehenCent)} (Tabelle 1: geliehener Betrag).',
    );
    expect(leihAngebotLeer(), isFalse, reason: '$wo: Kosmo hält das Geld.');
    expect(
      leihZiffer('leihen_angebot_ziffer'),
      stufe.mitZiffer ? MuenzReihe.kurz(stufe.geliehenCent) : null,
      reason:
          '$wo: ${stufe.mitZiffer ? 'Ab Stufe 3 steht die Ziffer des geliehenen Betrags neben der Hand.' : 'Bis Stufe 2 steht keine Ziffer – nur Münzen.'}',
    );
    if (stufe.mitZiffer) {
      expect(
        leihZifferGroesse('leihen_angebot_ziffer'),
        40,
        reason: '$wo: Die Ziffer ab Stufe 3 steht in 40 sp (Entwurf: Zahlen 40–56 sp).',
      );
    }

    // Rückgabe-Leiste: sechs leere Fächer, fünf goldene und eine rote.
    expect(
      leihSlotZahl(),
      leihStueckZahl + 1,
      reason: '$wo: Die Rückgabe-Leiste zeigt $leihStueckZahl Fächer für die Stücke und eines für die rote Münze.',
    );
    for (var i = 0; i < leihStueckZahl; i++) {
      expect(leihSlotGold(i), isNull, reason: '$wo: Das Fach $i ist leer.');
    }
    expect(leihSlotRot(leihStueckZahl), isFalse, reason: '$wo: Das rote Fach ist leer.');
    expect(
      leihZiffer('leihen_rueckgabe_ziffer'),
      stufe.mitZiffer ? '0 €' : null,
      reason: '$wo: ${stufe.mitZiffer ? 'Die Rückgabe-Ziffer steht auf „0 €“.' : 'Bis Stufe 2 keine Rückgabe-Ziffer.'}',
    );

    // Beim Kind liegt noch nichts; die rote Münze im Beutel ist gedämpft.
    expect(leihGelieheneBeimKind(), isEmpty, reason: '$wo: Beim Kind liegt noch kein Stück.');
    expect(leihPlatzhalterDa(), isTrue, reason: '$wo: Der Platzhalter zeigt, wo das Geld liegen wird.');
    expect(leihGelieheneLeer(), isFalse, reason: '$wo: Noch kein Häkchen.');
    expect(leihRoteTippbar(), isFalse, reason: '$wo: Im Intro lässt sich die rote Münze nicht antippen.');
    expect(leihRoteGedaempft(), isTrue, reason: '$wo: Die rote Münze im Beutel ist gedämpft – sie kommt erst ins Spiel.');
    expect(
      leihZiffer('leihen_rote_ziffer'),
      stufe.mitZiffer ? MuenzReihe.kurz(leihKostenCent(stufe)) : null,
      reason:
          '$wo: ${stufe.mitZiffer ? 'Die Ziffer unter der roten Münze nennt den Preis des Leihens.' : 'Bis Stufe 2 keine Ziffer an der roten Münze.'}',
    );

    // Fortschritts-Chip: fünf leere Sterne, rote Münze gedämpft.
    final fortschritt = leihFortschritt();
    expect(fortschritt.sterne, 0, reason: '$wo: Noch ist kein Stück zurück.');
    expect(fortschritt.rote, isFalse, reason: '$wo: Die rote Münze im Chip ist noch gedämpft.');

    // Die Demo und die Figuren sind Bilder.
    final demo = assetNamenIn(find.byKey(const Key('leihen_demo')));
    for (final bild in const [leihHandName, leihRoteMuenzeName]) {
      expect(
        demo,
        contains(bild),
        reason: '$wo: Die Bild-Demo zeigt „$bild“ (gelesen: $demo).',
      );
    }
    expect(
      leihBildName('leihen_kosmo'),
      'kosmo',
      reason: '$wo: Kosmo ist ein Bild.',
    );
    expect(
      leihBildName('leihen_eigener_beutel'),
      'geldsack',
      reason: '$wo: Der eigene Geldbeutel ist ein Bild.',
    );
    return satz;
  }

  /// Prüft, dass „Leihen kostet etwas“ ohne Lesen spielbar ist: keine
  /// Tastatur; jeder Knopf, der gerade steht, trägt ein Bild; das Geld auf
  /// Kosmos Hand, beim Kind und in der Rückgabe steht als Münzen (oder als
  /// Platzhalter/Häkchen) da; Kosmo, Hand, Beutel und die rote Münze sind
  /// Bilder; Szene und Demo kommen bis Stufe 2 ganz ohne Text aus, ab Stufe 3
  /// stehen dort nur Ziffern; auf dem ganzen Bildschirm steht kein
  /// Rechenausdruck.
  void pruefeLeihOhneLesen({required LeihStufeWerte stufe, required String wo}) {
    expect(
      find.byType(TextField),
      findsNothing,
      reason: '$wo: Kein Textfeld – das Kind tippt nur.',
    );
    expect(
      find.byType(EditableText),
      findsNothing,
      reason: '$wo: Kein Eingabefeld – keine Tastatur.',
    );
    expect(
      tester.testTextInput.hasAnyClients,
      isFalse,
      reason: '$wo: Keine Tastatur angemeldet.',
    );
    var knoepfe = 0;
    for (final schluessel in const [
      'leihen_los',
      'leihen_nehmen',
      'leihen_fertig',
      'leihen_fertig_gedaempft',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      if (!sichtbar(schluessel)) continue;
      knoepfe++;
      expect(
        find
            .descendant(
              of: find.byKey(Key(schluessel)),
              matching: find.byWidgetPredicate(
                (w) => w is Image || w is SymbolBild || w is Icon,
              ),
            )
            .evaluate(),
        isNotEmpty,
        reason: '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    // Beträge als Münzen, Platzhalter oder Häkchen – nie als Text (bis Stufe 2).
    for (final schluessel in const [
      'leihen_angebot',
      'leihen_geliehene_bereich',
      'leihen_rueckgabe',
    ]) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      expect(
        find
            .descendant(
              of: bereich,
              matching: find.byWidgetPredicate(
                (w) => w is GeldStueckWidget || w is SymbolBild || w.key == const Key('leihen_rote_muenze'),
              ),
            )
            .evaluate(),
        isNotEmpty,
        reason: '$wo: „$schluessel“ steht als Münzen, Platzhalter oder Häkchen da – ohne Text.',
      );
    }
    // Kosmo, Beutel und die Demo sind Bilder; die rote Münze, sobald sie da ist.
    expect(leihBildName('leihen_kosmo'), 'kosmo', reason: '$wo: Kosmo ist ein Bild.');
    expect(
      leihBildName('leihen_eigener_beutel'),
      'geldsack',
      reason: '$wo: Der eigene Geldbeutel ist ein Bild.',
    );
    expect(
      assetNamenIn(find.byKey(const Key('leihen_demo'))),
      isNotEmpty,
      reason: '$wo: „leihen_demo“ besteht aus Bildern.',
    );
    expect(
      assetNamenIn(find.byKey(const Key('leihen_rote_muenze'))),
      contains(leihRoteMuenzeName),
      reason: '$wo: Die rote Münze im Beutel ist ein Bild.',
    );
    if (sichtbar('belohnung')) {
      expect(
        leihAbzeichenBild(),
        leihHandName,
        reason: '$wo: Das Abzeichen der Belohnung ist die Hand mit dem Geld als Bild.',
      );
    }
    // Szene und Demo: ohne Text (bis Stufe 2), nur Ziffern (ab Stufe 3).
    for (final schluessel in const ['leihen_szene', 'leihen_demo']) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      final texte = find
          .descendant(of: bereich, matching: find.byType(Text))
          .evaluate();
      if (!stufe.mitZiffer) {
        expect(
          texte,
          isEmpty,
          reason: '$wo: „$schluessel“ kommt ohne Text aus – nur Bilder, Münzen und Symbole (bis Stufe 2).',
        );
      } else {
        for (final e in texte) {
          final daten = (e.widget as Text).data ?? '';
          expect(
            RegExp(r'^[\d.,\s€]+$').hasMatch(daten),
            isTrue,
            reason: '$wo: Auf „$schluessel“ stehen ab Stufe 3 nur Ziffern – kein Text („$daten“).',
          );
        }
      }
    }
    for (final e
        in find
            .descendant(
              of: find.byKey(const Key('ort_screen_leihen')),
              matching: find.byType(Text),
            )
            .evaluate()) {
      final text = (e.widget as Text).data ?? '';
      expect(
        leihRechenAusdruck.hasMatch(text),
        isFalse,
        reason: '$wo: Auf dem Bildschirm steht kein Rechenausdruck („$text“).',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich]
  /// (die Prüfung aus dem AP13-Kit, für die Screens dieses Pakets) – und
  /// dazu die nicht interaktiven Karten der Szene gegen die Rahmen-Deko
  /// ([pruefeLeihKarten]).
  void pruefeLeihLayout(String wo, {Finder? bereich}) {
    pruefeBankLayout(wo, bereich: bereich);
    pruefeLeihKarten(wo);
  }

  /// Die Karten der Szene überlappen nichts, was keine Tipp-Fläche ist: Die
  /// Angebots-Karte („leihen_angebot“) schneidet Kosmos Raketenfigur
  /// („leihen_kosmo“) nicht und beginnt mindestens 12 dp unter ihr – mit der
  /// 40-sp-Ziffer ab Stufe 3 wächst die Karte nach oben, auf dem Fire HD 10
  /// (1280×800 dp) stand sie bei 10 Jahren an der Flamme (Sichtprüfung zu
  /// PR #53, Foto ap14-0-7); Kosmo beginnt mindestens 12 dp unter der
  /// Kopfzeile; Angebot, Rückgabe-Leiste und „Dein Geld“ überlappen einander
  /// nicht, „Dein Geld“ nicht die Knopf-Zeile. Nur gemessen, solange der
  /// Leihen-Screen und seine Karten stehen (nicht auf dem Welt-Screen).
  void pruefeLeihKarten(String wo) {
    if (find.byKey(const Key('ort_screen_leihen')).evaluate().isEmpty) return;
    final kosmoFinder = find.byKey(const Key('leihen_kosmo'));
    final angebotFinder = find.byKey(const Key('leihen_angebot'));
    if (kosmoFinder.evaluate().isEmpty || angebotFinder.evaluate().isEmpty) {
      return;
    }
    final kosmo = tester.getRect(kosmoFinder);
    final angebot = tester.getRect(angebotFinder);
    expect(
      ueberlappenSichtbar(kosmo, angebot),
      isFalse,
      reason: '$wo: Die Angebots-Karte überlappt Kosmos Figur nicht ($angebot in $kosmo).',
    );
    expect(
      kosmo.bottom,
      lessThanOrEqualTo(angebot.top - AppSpacing.s12 + kantenToleranz),
      reason:
          '$wo: Mindestens 12 dp zwischen Kosmos Flamme und der Angebots-Karte – '
          'die Karte beginnt ${angebot.top - kosmo.bottom} dp unter der Figur.',
    );
    final kopfFinder = find.byKey(const Key('spiel-kopf'));
    if (kopfFinder.evaluate().isNotEmpty) {
      final kopf = tester.getRect(kopfFinder);
      expect(
        ueberlappenSichtbar(kopf, kosmo),
        isFalse,
        reason: '$wo: Kosmos Figur überlappt die Kopfzeile nicht ($kosmo in $kopf).',
      );
      expect(
        kosmo.top,
        greaterThanOrEqualTo(kopf.bottom + AppSpacing.s12 - kantenToleranz),
        reason:
            '$wo: Mindestens 12 dp zwischen der Kopfzeile und Kosmo '
            '(${kosmo.top - kopf.bottom} dp).',
      );
    }
    final rueckgabeFinder = find.byKey(const Key('leihen_rueckgabe'));
    final deinGeldFinder = find.byKey(const Key('leihen_dein_geld'));
    final knoepfeFinder = find.byKey(const Key('leihen_knoepfe'));
    final rueckgabe =
        rueckgabeFinder.evaluate().isEmpty ? null : tester.getRect(rueckgabeFinder);
    final deinGeld =
        deinGeldFinder.evaluate().isEmpty ? null : tester.getRect(deinGeldFinder);
    final knoepfe =
        knoepfeFinder.evaluate().isEmpty ? null : tester.getRect(knoepfeFinder);
    final bloecke = <String, Rect>{
      'Angebots-Karte': angebot,
      'Rückgabe-Leiste': ?rueckgabe,
      '„Dein Geld“': ?deinGeld,
      'Knopf-Zeile': ?knoepfe,
    };
    final eintraege = bloecke.entries.toList();
    for (var i = 0; i < eintraege.length; i++) {
      for (var j = i + 1; j < eintraege.length; j++) {
        expect(
          ueberlappenSichtbar(eintraege[i].value, eintraege[j].value),
          isFalse,
          reason:
              '$wo: ${eintraege[i].key} und ${eintraege[j].key} überlappen nicht '
              '(${eintraege[i].value} und ${eintraege[j].value}).',
        );
      }
    }
  }

  // -------------------------------------------------------------------------
  // Schritte: Los, Geld nehmen, Stück zurück, Fertig ohne die rote Münze,
  //           rote Münze, Nochmal, Weiter
  // -------------------------------------------------------------------------

  /// Das Kind tippt „Los!“: Kosmo hält das Geld hin – „Geld nehmen“ (mit der
  /// Hand als Bild) steht da, „Los!“ ist weg; bei Kind liegt weiter nichts,
  /// Kosmo ruft zum Nehmen auf.
  Future<void> leihLosTippen({required String wo}) async {
    expect(leihKnopfLabel('leihen_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    final zuvor = gesprochen.length;
    await tippen('leihen_los');
    expect(sichtbar('leihen_los'), isFalse, reason: '$wo: „Los!“ ist weg.');
    expect(leihKnopfLabel('leihen_nehmen'), 'Geld nehmen', reason: '$wo: „Geld nehmen“ steht da.');
    expect(leihKnopfAktiv('leihen_nehmen'), isTrue, reason: '$wo: „Geld nehmen“ ist tippbar.');
    pruefeKosmoSpricht(zuvor, wo: wo);
    expect(
      zuletztGesprochen(),
      KosmoTexte.leihenNehmen,
      reason: '$wo: Kosmo ruft zum Nehmen auf („${zuletztGesprochen()}“).',
    );
    expect(leihAngebotLeer(), isFalse, reason: '$wo: Kosmo hält das Geld weiter.');
    expect(leihGelieheneBeimKind(), isEmpty, reason: '$wo: Bei Kind liegt noch nichts.');
    expect(leihPlatzhalterDa(), isTrue, reason: '$wo: Der Platzhalter bleibt.');
    expect(leihRoteTippbar(), isFalse, reason: '$wo: Die rote Münze ist noch nicht tippbar.');
    expect(sichtbar('leihen_fertig_wartet'), isFalse, reason: '$wo: „Fertig“ steht noch nicht da.');
  }

  /// Das Kind nimmt das Geld: Die fünf Stücke liegen bei ihm – tippbar,
  /// ≥ 48 dp –, Kosmo hält die leere Hand, Kosmo sagt den Betrag und die
  /// rote Münze per Sprachausgabe, die rote Münze im Beutel ist jetzt
  /// tippbar (nicht gedämpft), „Fertig“ steht gedämpft und ist nicht
  /// treffbar; Rückgabe und Fortschritt leer.
  Future<void> leihGeldNehmen(LeihStufeWerte stufe, {required String wo}) async {
    expect(leihKnopfLabel('leihen_nehmen'), 'Geld nehmen', reason: '$wo: „Geld nehmen“ steht da.');
    final zuvor = gesprochen.length;
    await tippen('leihen_nehmen');
    expect(sichtbar('leihen_nehmen'), isFalse, reason: '$wo: „Geld nehmen“ ist weg.');
    expect(
      leihGelieheneBeimKind(),
      leihStuecke(stufe),
      reason: '$wo: Bei Kind liegen die $leihStueckZahl Stücke von ${MuenzReihe.kurz(stufe.stueckCent)} – ${MuenzReihe.kurz(stufe.geliehenCent)} geliehen (Tabelle 1).',
    );
    final groesse = tester.getSize(find.byKey(const Key('leihen_geliehene_muenze_0')));
    expect(
      groesse.shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Jedes Stück beim Kind ist ein Touch-Ziel ≥ 48 dp ($groesse).',
    );
    expect(leihAngebotLeer(), isTrue, reason: '$wo: Kosmo hält die leere Hand.');
    expect(leihPlatzhalterDa(), isFalse, reason: '$wo: Der Platzhalter ist weg.');
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      satz,
      KosmoTexte.leihenGeliehen(stufe.geliehenCent),
      reason: '$wo: Kosmo sagt den geliehenen Betrag und die rote Münze („$satz“).',
    );
    expect(
      satz,
      contains(leihWorte(stufe.geliehenCent)),
      reason: '$wo: Kosmo nennt den geliehenen Betrag in Worten („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('rote münze'),
      reason: '$wo: Kosmo fordert die rote Münze aus dem eigenen Beutel („$satz“).',
    );
    expect(hinweisIstSauber(satz), isTrue, reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).');
    expect(leihRoteTippbar(), isTrue, reason: '$wo: Die rote Münze im eigenen Beutel ist jetzt tippbar.');
    expect(leihRoteGedaempft(), isFalse, reason: '$wo: Die rote Münze ist nicht mehr gedämpft.');
    expect(
      leihRoteKnopfGroesse()!.shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die rote Münze ist ein Touch-Ziel ≥ 48 dp.',
    );
    expect(leihKnopfLabel('leihen_fertig_gedaempft'), 'Fertig', reason: '$wo: „Fertig“ steht gedämpft da.');
    expect(sichtbar('leihen_fertig_wartet'), isTrue, reason: '$wo: „Fertig“ wartet – noch liegen Stücke beim Kind.');
    expect(leihKnopfAktiv('leihen_fertig_gedaempft'), isFalse, reason: '$wo: Der gedämpfte „Fertig“-Knopf ist nicht tippbar.');
    expect(find.byKey(const Key('leihen_fertig_gedaempft')).hitTestable(), findsNothing, reason: '$wo: Ein Tap trifft den gedämpften „Fertig“-Knopf nicht.');
    expect(leihKnopfAktiv('leihen_fertig'), isFalse, reason: '$wo: Kein aktives „Fertig“.');
    for (var i = 0; i < leihStueckZahl; i++) {
      expect(leihSlotGold(i), isNull, reason: '$wo: Das Fach $i ist leer.');
    }
    final fortschritt = leihFortschritt();
    expect(fortschritt.sterne, 0, reason: '$wo: Noch kein Stern im Chip.');
    expect(fortschritt.rote, isFalse, reason: '$wo: Die rote Münze im Chip ist gedämpft.');
    expect(
      leihZiffer('leihen_angebot_ziffer'),
      stufe.mitZiffer ? MuenzReihe.kurz(stufe.geliehenCent) : null,
      reason: '$wo: Die Ziffer an der Hand nennt weiter den geliehenen Betrag (ab Stufe 3).',
    );
    expect(
      leihZiffer('leihen_rueckgabe_ziffer'),
      stufe.mitZiffer ? '0 €' : null,
      reason: '$wo: Die Rückgabe-Ziffer steht auf „0 €“ (ab Stufe 3).',
    );
  }

  /// Das Kind legt das [nr]. Stück (1-basiert) in die Rückgabe: Es
  /// verschwindet bei ihm, das Fach [nr]−1 der Leiste füllt sich mit dem
  /// Stück, der Chip zählt, Kosmo zählt mit; mit dem fünften Stück: Häkchen
  /// bei Kind, „Fertig“ wird aktiv, Kosmo sagt, dass nur die rote Münze
  /// fehlt – die weiter im Beutel liegt (tippbar), das rote Fach leer ist.
  Future<void> leihStueckZurueck(
    LeihStufeWerte stufe, {
    required int nr,
    required String wo,
  }) async {
    expect(nr, inInclusiveRange(1, leihStueckZahl), reason: '$wo: Stück $nr von $leihStueckZahl.');
    expect(
      leihGelieheneBeimKind().length,
      leihStueckZahl - nr + 1,
      reason: '$wo: Vor dem Tipp liegen noch ${leihStueckZahl - nr + 1} Stück(e) beim Kind.',
    );
    expect(leihSlotGold(nr - 1), isNull, reason: '$wo: Das Fach ${nr - 1} ist noch leer.');
    final zuvor = gesprochen.length;
    await tippen('leihen_geliehene_muenze_0');
    expect(
      leihGelieheneBeimKind().length,
      leihStueckZahl - nr,
      reason: '$wo: Nach dem Tipp liegen noch ${leihStueckZahl - nr} Stück(e) beim Kind.',
    );
    for (var i = 0; i < leihStueckZahl; i++) {
      expect(
        leihSlotGold(i),
        i < nr ? stufe.stueckCent : null,
        reason: '$wo: Fach $i ${i < nr ? 'hält das Stück' : 'ist leer'} – $nr von $leihStueckZahl zurück.',
      );
    }
    expect(leihSlotRot(leihStueckZahl), isFalse, reason: '$wo: Das rote Fach ist noch leer.');
    final fortschritt = leihFortschritt();
    expect(fortschritt.sterne, nr, reason: '$wo: Der Chip zeigt $nr volle Stern(e).');
    expect(fortschritt.rote, isFalse, reason: '$wo: Die rote Münze im Chip bleibt gedämpft.');
    expect(
      leihZiffer('leihen_rueckgabe_ziffer'),
      stufe.mitZiffer ? MuenzReihe.kurz(nr * stufe.stueckCent) : null,
      reason: '$wo: Die Rückgabe-Ziffer zählt mit (ab Stufe 3).',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(hinweisIstSauber(satz), isTrue, reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).');
    expect(leihRoteTippbar(), isTrue, reason: '$wo: Die rote Münze liegt weiter im Beutel – tippbar.');
    if (nr < leihStueckZahl) {
      expect(
        satz,
        KosmoTexte.leihenStueckZurueck(nr, leihStueckZahl),
        reason: '$wo: Kosmo zählt mit („$satz“).',
      );
      expect(leihGelieheneLeer(), isFalse, reason: '$wo: Noch kein Häkchen.');
      expect(leihPlatzhalterDa(), isFalse, reason: '$wo: Kein Platzhalter.');
      expect(sichtbar('leihen_fertig_wartet'), isTrue, reason: '$wo: „Fertig“ bleibt gedämpft.');
      expect(leihKnopfAktiv('leihen_fertig'), isFalse, reason: '$wo: „Fertig“ ist noch nicht aktiv.');
    } else {
      expect(
        satz,
        KosmoTexte.leihenStueckZurueck(nr, leihStueckZahl),
        reason: '$wo: Kosmo sagt, dass nur die rote Münze fehlt („$satz“).',
      );
      expect(
        satz.toLowerCase(),
        contains('rote münze'),
        reason: '$wo: Kosmo weist auf die rote Münze („$satz“).',
      );
      expect(leihGelieheneLeer(), isTrue, reason: '$wo: Bei Kind bleibt das Häkchen – alle Stücke zurück.');
      expect(leihGelieheneBeimKind(), isEmpty, reason: '$wo: Kein Stück mehr beim Kind.');
      expect(sichtbar('leihen_fertig_wartet'), isFalse, reason: '$wo: Der gedämpfte „Fertig“-Knopf ist weg.');
      expect(leihKnopfLabel('leihen_fertig'), 'Fertig', reason: '$wo: „Fertig“ steht aktiv da.');
      expect(leihKnopfAktiv('leihen_fertig'), isTrue, reason: '$wo: „Fertig“ ist tippbar.');
    }
  }

  /// Das Kind tippt „Fertig“, ohne die rote Münze zurückgegeben zu haben: Die
  /// Rückgabe-Leiste wackelt (eine freundliche Bewegung), Kosmo erklärt per
  /// Sprachausgabe, dass die rote Münze aus dem eigenen Beutel fehlt und
  /// Geliehenes teurer zurückkommt – kindgerecht, ohne Vorwurf; keine
  /// Belohnung, nichts in der Datei, die rote Münze liegt weiter im Beutel,
  /// „Fertig“ bleibt aktiv.
  Future<void> leihFertigOhneRote({required String wo}) async {
    expect(leihKnopfAktiv('leihen_fertig'), isTrue, reason: '$wo: „Fertig“ ist aktiv.');
    expect(leihRoteTippbar(), isTrue, reason: '$wo: Die rote Münze liegt noch im Beutel.');
    expect(leihSlotRot(leihStueckZahl), isFalse, reason: '$wo: Das rote Fach ist leer.');
    final leiste = find.byKey(const Key('leihen_rueckgabe'));
    final vorher = tester.getRect(leiste);
    final zuvor = gesprochen.length;
    await tester.tap(find.byKey(const Key('leihen_fertig')));
    await tester.pump();
    var wackelt = false;
    for (var frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 60));
      final rect = tester.getRect(leiste);
      if ((rect.left - vorher.left).abs() > 0.5) wackelt = true;
    }
    await tester.pumpAndSettle();
    expect(
      wackelt,
      isTrue,
      reason: '$wo: Die Rückgabe-Leiste wackelt – ohne Lesen sieht das Kind: hier fehlt noch etwas.',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      satz,
      KosmoTexte.leihenRoteFehlt,
      reason: '$wo: Kosmo erklärt den Fehlversuch („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('rote münze'),
      reason: '$wo: Kosmo nennt die rote Münze („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('teurer'), contains('kostet')),
      reason: '$wo: Kosmo sagt, dass Leihen kostet („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht, ohne Vorwurf („$satz“).',
    );
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: „Fertig“ ohne die rote Münze bringt keine Belohnung.');
    expect(leihRoteTippbar(), isTrue, reason: '$wo: Die rote Münze liegt weiter im Beutel.');
    expect(leihSlotRot(leihStueckZahl), isFalse, reason: '$wo: Das rote Fach bleibt leer.');
    expect(leihGelieheneLeer(), isTrue, reason: '$wo: Die Stücke bleiben in der Leiste.');
    expect(leihFortschritt().rote, isFalse, reason: '$wo: Die rote Münze im Chip bleibt gedämpft.');
    expect(leihKnopfAktiv('leihen_fertig'), isTrue, reason: '$wo: „Fertig“ bleibt aktiv – der nächste Versuch.');
    expect(dateiLeihen(), isNull, reason: '$wo: Nichts ist in den Spielstand geschrieben – der Ort ist nicht geschafft.');
  }

  /// Das Kind legt die rote Münze aus seinem eigenen Beutel in die
  /// Rückgabe: Mit ihr ist alles zurück – die Belohnung erscheint.
  Future<void> leihRoteZurueck({required String wo}) async {
    expect(leihRoteTippbar(), isTrue, reason: '$wo: Die rote Münze im Beutel ist tippbar.');
    await tippen('leihen_rote_muenze');
    expect(
      sichtbar('belohnung'),
      isTrue,
      reason: '$wo: Mit der roten Münze ist alles zurück – die Belohnung steht.',
    );
    expect(leihSlotRot(leihStueckZahl), isTrue, reason: '$wo: Die rote Münze liegt im roten Fach.');
    expect(leihRoteTippbar(), isFalse, reason: '$wo: Die rote Münze ist nicht mehr im Beutel.');
    expect(leihFortschritt().rote, isTrue, reason: '$wo: Die rote Münze im Chip ist voll.');
  }

  /// Die Belohnung von „Leihen kostet etwas“: Titel „Alles zurückgegeben!“,
  /// [sterne] volle Sterne, die Hand mit dem Geld als Abzeichen, Kosmo sagt
  /// per Sprachausgabe den zurückgegebenen und den geliehenen Betrag und den
  /// Preis des Leihens (Tabelle 1) – kindgerecht; unter der Belohnung lässt
  /// sich nichts antippen; der Ort steht mit [sterne] Sternen in der Datei.
  Future<void> pruefeLeihBelohnung(
    LeihStufeWerte stufe, {
    required int sterne,
    required String wo,
  }) async {
    expect(sichtbar('belohnung'), isTrue, reason: '$wo: Die Belohnung steht.');
    expect(
      leihBelohnungsTitel(),
      'Alles zurückgegeben!',
      reason: '$wo: Die Belohnung heißt „Alles zurückgegeben!“.',
    );
    expect(
      belohnungsSterne(),
      sterne,
      reason: '$wo: Die Belohnung zeigt $sterne volle Stern(e).',
    );
    expect(
      leihAbzeichenBild(),
      leihHandName,
      reason: '$wo: Das Abzeichen der Belohnung ist die Hand mit dem Geld – auch in der Feier ohne Lesen erkennbar.',
    );
    for (final schluessel in const ['leihen_nehmen', 'leihen_fertig']) {
      expect(
        leihKnopfAktiv(schluessel),
        isFalse,
        reason: '$wo: Unter der Belohnung lässt sich „$schluessel“ nicht antippen.',
      );
    }
    expect(leihRoteTippbar(), isFalse, reason: '$wo: Unter der Belohnung lässt sich keine Münze antippen.');
    final satz = KosmoTexte.leihenFertig(
      stufe.geliehenCent,
      stufe.zurueckCent,
      leihKostenCent(stufe),
    );
    expect(
      zuletztGesprochen(),
      satz,
      reason: '$wo: Kosmo sagt den Satz der Belohnung („$satz“).',
    );
    expect(
      sprache.hatGesprochen(satz),
      isTrue,
      reason: '$wo: Der Satz ist an die Sprachausgabe gegangen.',
    );
    expect(
      satz,
      contains(leihWorte(stufe.zurueckCent)),
      reason: '$wo: Kosmo nennt den zurückgegebenen Betrag in Worten („$satz“).',
    );
    expect(
      satz,
      contains(leihWorte(stufe.geliehenCent)),
      reason: '$wo: Kosmo nennt den geliehenen Betrag in Worten („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('leihen kostet'),
      reason: '$wo: Kosmo sagt, dass Leihen kostet („$satz“).',
    );
    expect(
      satz,
      contains(leihWorte(leihKostenCent(stufe))),
      reason: '$wo: Kosmo nennt den Preis des Leihens in Worten („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    pruefeBlaseVollstaendig(wo);
    expect(
      leihZiffer('leihen_rueckgabe_ziffer'),
      stufe.mitZiffer ? MuenzReihe.kurz(stufe.zurueckCent) : null,
      reason: '$wo: Die Rückgabe-Ziffer nennt den zurückgegebenen Betrag (ab Stufe 3).',
    );
    await warteAufDatei(
      (d) => dateiLeihen()?['geschafft'] == true && dateiLeihen()?['sterne'] == sterne,
      'Der geschaffte Fortschritt von „Leihen kostet etwas“',
    );
    expect(
      dateiLeihen(),
      {'geschafft': true, 'sterne': sterne},
      reason: '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
  }

  /// „Nochmal“ in der Belohnung: eine frische Sitzung – Kosmo hält wieder
  /// die fünf Stücke, bei Kind liegt nichts (Platzhalter), die Leiste ist
  /// leer, der Chip zählt neu, die rote Münze im Beutel gedämpft; „Geld
  /// nehmen“ steht da (kein „Los!“); Kosmo sagt den Neustart.
  Future<void> leihBelohnungNochmal(LeihStufeWerte stufe, {required String wo}) async {
    final zuvor = gesprochen.length;
    await tippen('belohnung_nochmal_button');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: „Nochmal“ schließt die Belohnung.');
    expect(
      leihAngebotStuecke(),
      leihStuecke(stufe),
      reason: '$wo: Kosmo hält wieder die $leihStueckZahl Stücke – alles auf Anfang.',
    );
    expect(leihAngebotLeer(), isFalse, reason: '$wo: Die Hand ist nicht leer.');
    expect(leihKnopfLabel('leihen_nehmen'), 'Geld nehmen', reason: '$wo: „Geld nehmen“ steht da – die neue Runde beginnt mit dem Nehmen.');
    expect(sichtbar('leihen_los'), isFalse, reason: '$wo: Kein „Los!“ – die neue Runde beginnt direkt.');
    expect(leihGelieheneBeimKind(), isEmpty, reason: '$wo: Bei Kind liegt nichts.');
    expect(leihPlatzhalterDa(), isTrue, reason: '$wo: Der Platzhalter steht wieder.');
    expect(leihGelieheneLeer(), isFalse, reason: '$wo: Kein Häkchen.');
    expect(leihRoteTippbar(), isFalse, reason: '$wo: Die rote Münze ist noch nicht tippbar.');
    expect(leihRoteGedaempft(), isTrue, reason: '$wo: Die rote Münze im Beutel ist wieder gedämpft.');
    for (var i = 0; i < leihStueckZahl; i++) {
      expect(leihSlotGold(i), isNull, reason: '$wo: Das Fach $i ist leer.');
    }
    expect(leihSlotRot(leihStueckZahl), isFalse, reason: '$wo: Das rote Fach ist leer.');
    final fortschritt = leihFortschritt();
    expect(fortschritt.sterne, 0, reason: '$wo: Kein Stern im Chip.');
    expect(fortschritt.rote, isFalse, reason: '$wo: Die rote Münze im Chip ist gedämpft.');
    pruefeKosmoSpricht(zuvor, wo: wo);
    expect(
      zuletztGesprochen(),
      KosmoTexte.leihenNochmal,
      reason: '$wo: Kosmo ruft zum neuen Durchlauf.',
    );
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf der
  /// Zinsinsel steht, die Kachel „Leihen kostet etwas“ Häkchen und [sterne]
  /// Sterne trägt, das HUD die Sterne zählt ([weitereSterne] früherer Erfolge
  /// dieser Sitzung), der Fortschritt in der Datei auf dem Gerät steht, „Erst
  /// sparen oder gleich leihen“ noch gesperrt ist und der Herzstern gesperrt
  /// bleibt (die Zinsinsel ist noch nicht abgeschlossen).
  Future<void> leihWeiterZurKachel({
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_leihen')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt „Leihen kostet etwas“.',
    );
    expect(
      find.text('Zinsinsel'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf die Zinsinsel.',
    );
    await levelFeierWegWennDa();
    expect(
      hakenDerKachel('leihen'),
      isTrue,
      reason: '$wo: Die Kachel „Leihen kostet etwas“ trägt das Häkchen (Ort geschafft).',
    );
    expect(
      sterneDerKachel('leihen'),
      sterne,
      reason: '$wo: Die Kachel „Leihen kostet etwas“ zeigt $sterne Sterne.',
    );
    expect(
      hudSterne(),
      hudSterneDavor + sterne + weitereSterne,
      reason:
          '$wo: Das HUD zählt die $sterne neuen Sterne'
          '${weitereSterne > 0 ? ' und die $weitereSterne vom ersten Erfolg' : ''}.',
    );
    await warteAufDatei(
      (d) => dateiLeihen()?['geschafft'] == true && dateiLeihen()?['sterne'] == sterne,
      'Der geschaffte Fortschritt von „Leihen kostet etwas“',
    );
    expect(
      dateiLeihen(),
      {'geschafft': true, 'sterne': sterne},
      reason: '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    expect(
      dateiGeschaffteOrte(WeltId.zinsinsel),
      {'leihen'},
      reason: '$wo: In der Datei ist auf der Zinsinsel nur „Leihen kostet etwas“ geschafft.',
    );
    expect(
      leihGesperrt('sparenOderLeihen'),
      isTrue,
      reason: '$wo: „Erst sparen oder gleich leihen“ trägt weiter das Schloss (AP15).',
    );
    expect(
      schlossAn(7),
      findsOneWidget,
      reason: '$wo: Der Herzstern bleibt gesperrt – die Zinsinsel ist noch nicht abgeschlossen.',
    );
    pruefeLeihLayout('$wo (Zinsinsel nach dem Spiel)');
  }
}
