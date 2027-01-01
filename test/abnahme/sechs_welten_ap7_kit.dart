import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show pruefeBedienbarkeit, sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap2_kit.dart' show SechsWeltenAp2Schritte;
import 'sechs_welten_ap6_kit.dart' show SechsWeltenAp6Schritte;
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP7 (Issue „Sechs neue Welten mit 18
/// Minispielen“): Schnäppchen-Stern betreten und zwei Läden vergleichen.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]) und betreten den Schnäppchen-Stern wie
/// in AP4 den Brauchwas ([SechsWeltenAp7Schritte.schnaepchenSternBetreten]).
/// Dazu kommen die Schritte und Lesungen von „Zwei Läden“ – alles vom
/// Bildschirm gelesen, nicht aus dem Spielzustand:
///
/// - [zweiLaedenWerteJeStufe]: Zahl der Vergleiche, Preisbereich und
///   Mindest-Unterschied je Altersstufe – aus Tabelle 1 der Spezifikation
///   (Spalten 1–3 auf die drei Altersstufen der App) –, dazu die Stücke, in
///   denen das Kind die Preise sieht (bis Stufe 2 zählbare 1-€-Stücke ohne
///   Ziffer, ab Stufe 3 die Standard-Stückelung mit Ziffer).
/// - [SechsWeltenAp7Schritte.zweiLaedenOeffnen]: Die Kachel ist offen (kein
///   Schloss) und öffnet das Spiel.
/// - [SechsWeltenAp7Schritte.preisAn]: was das Kind am Laden „rot“ oder
///   „blau“ sieht – die Münzen seines Preises in Reihenfolge und (ab Stufe 3)
///   die Ziffer daneben; [SechsWeltenAp7Schritte.guenstigeSeite] und
///   [SechsWeltenAp7Schritte.teureSeite]: wo weniger Münzen liegen – so, wie
///   das Kind den günstigeren Laden findet (zählen, nicht rechnen).
/// - [SechsWeltenAp7Schritte.wareImLaden],
///   [SechsWeltenAp7Schritte.wareImFach], [SechsWeltenAp7Schritte.warenFaecher]:
///   die Ware in den Läden und in der Waren-Reihe als Bild.
/// - [SechsWeltenAp7Schritte.fortschrittSterne] /
///   [SechsWeltenAp7Schritte.fortschrittVoll]: der Fortschritts-Chip der
///   Kopfzeile (je Vergleich ein Stern);
///   [SechsWeltenAp7Schritte.sternAufLaden],
///   [SechsWeltenAp7Schritte.fachMitStern]: die Stern-Rückmeldung.
/// - [SechsWeltenAp7Schritte.ladenWaehlbar]: lässt sich der Laden antippen
///   (im Spiel, vor der richtigen Wahl) oder steht er nur da (Intro, gelöst)?
/// - [SechsWeltenAp7Schritte.ladenHervorgehoben]: tragen beide Preiskarten
///   der Läden (`zweiLaeden_preis_…`) den goldenen Rand (Rückmeldung nach
///   einem Fehlversuch – der Entwurf: „beide Preise werden noch einmal
///   hervorgehoben“)?
/// - [SechsWeltenAp7Schritte.falschTippen]: das Kind tippt den teureren Laden
///   an – er wackelt, beide Preise werden hervorgehoben, derselbe Vergleich
///   bleibt, Kosmo ruft ohne Vorwurf zum Zählen der Münzen auf;
///   [SechsWeltenAp7Schritte.richtigTippen]: das Kind tippt den günstigeren
///   Laden an – Stern, Fortschritt, Kosmo lobt, „Weiter!“/„Fertig!“;
///   [SechsWeltenAp7Schritte.weiterTippen]: „Weiter!“ bringt den nächsten
///   Vergleich (neue Ware, Kosmo schweigt), „Fertig!“ die Belohnung
///   „Schnäppchen gefunden!“;
///   [SechsWeltenAp7Schritte.nochmalTippen]: „Nochmal“ legt ein neues Spiel
///   auf, gleich im Spiel.
/// - [SechsWeltenAp7Schritte.pruefeZweiLaedenOhneLesen]: keine Tastatur,
///   jeder Knopf trägt ein Bild, die Läden sind Bilder, die Ware ist ein Bild,
///   die Preise sind Münzen (bis Stufe 2 ohne jeden Text), Fortschritt,
///   Waren-Reihe und Demo kommen ohne Text aus.
/// - [SechsWeltenAp7Schritte.pruefeZweiLaedenLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt.

/// Orts-IDs des Schnäppchen-Sterns in Anzeige-Reihenfolge (Welt-Katalog:
/// Zwei Läden, Große oder kleine Packung, Angebots-Detektiv).
const List<String> schnaepchenSternOrte = [
  'zweiLaeden',
  'packung',
  'angebotsDetektiv',
];

/// Die beiden Läden nach ihrer Seite (Schlüssel der Kacheln
/// `zweiLaeden_laden_<seite>`, Bild `laden_<seite>.png`): der rote links,
/// der blaue rechts. Welcher der günstigere ist, steht im Zufall – für die
/// Abnahme über die Münz-Summen der Preiskarten gelesen.
const List<String> ladenSeiten = ['rot', 'blau'];

/// Die Werte von „Zwei Läden“ je Altersstufe aus Tabelle 1 der Spezifikation
/// (Spalten 1–3 auf die drei Altersstufen der App: 6–7, 8–9, 10 Jahre):
/// „3 Vergleiche, 1–5 €, Unterschied ≥ 1 €“ / „4 Vergleiche, 1–10 €, ≥ 1 €“ /
/// „4 Vergleiche, 1–20 €, ≥ 50 ct“.
typedef ZweiLaedenStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Zahl der Vergleiche je Spiel (je Vergleich eine Ware in zwei Läden).
  int vergleiche,

  /// Kleinster vorkommender Preis (Cent).
  int minCent,

  /// Größter vorkommender Preis (Cent) – im teureren Laden.
  int maxCent,

  /// Kleinster Preisunterschied der beiden Läden (Cent).
  int minUnterschiedCent,

  /// Die Stücke, in denen das Kind die Preise sieht: bis Stufe 2 zählbare
  /// 1-€-Stücke (Tabelle 1, Begründung: „gezählt, nicht gerechnet“), ab
  /// Stufe 3 die Standard-Stückelung.
  bool einEuroStuecke,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen (Spezifikation: „Preise
  /// werden als Münzreihen und Piktogramme gezeigt, ab Stufe 3 zusätzlich als
  /// Ziffern“); bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<ZweiLaedenStufeWerte> zweiLaedenWerteJeStufe = [
  (
    alter: 7,
    vergleiche: 3,
    minCent: 100,
    maxCent: 500,
    minUnterschiedCent: 100,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 9,
    vergleiche: 4,
    minCent: 100,
    maxCent: 1000,
    minUnterschiedCent: 100,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 10,
    vergleiche: 4,
    minCent: 100,
    maxCent: 2000,
    minUnterschiedCent: 50,
    einEuroStuecke: false,
    mitZiffer: true,
  ),
];

/// Was das Kind am Laden einer Seite sieht: die Münzen seines Preises in
/// Reihenfolge (Cent) und – ab Stufe 3 – die Ziffer daneben.
typedef LadenPreis = ({List<int> stuecke, String? ziffer, int cent});

/// Ist [knoten] ein Nachfahre von [vorfahre] im Element-Baum?
bool _istNachfahreVon(Element knoten, Element vorfahre) {
  var gefunden = false;
  knoten.visitAncestorElements((element) {
    if (identical(element, vorfahre)) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

/// Liegt [innen] vollständig in [aussen] (mit 0,5 dp Toleranz an den Kanten)?
bool _liegtIn(Rect innen, Rect aussen) =>
    innen.left >= aussen.left - 0.5 &&
    innen.top >= aussen.top - 0.5 &&
    innen.right <= aussen.right + 0.5 &&
    innen.bottom <= aussen.bottom + 0.5;

/// Die Schritte und Lesungen der AP7-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp7Schritte on Ap5Lauf {
  /// Der Eintrag von „Zwei Läden“ in der Datei auf dem „Gerät“ (`null`,
  /// solange der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiZweiLaeden() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.schnaepchenStern.name];
    if (eintraege is! Map) return null;
    final laeden = eintraege['zweiLaeden'];
    return laeden is Map ? Map<String, Object?>.from(laeden) : null;
  }

  /// Betritt den Schnäppchen-Stern wie ein Kind: Der Planet an Stelle 4 trägt
  /// kein Schloss (freigeschaltet – der Brauchwas ist geschafft), die drei
  /// Planeten dahinter bleiben gesperrt; das Kind tippt ihn an, Kosmo
  /// antwortet mit einem Satz, unter der Leiste steht „Schnäppchen-Stern“,
  /// und die drei Orte stehen als Kacheln da. Liefert Kosmos Satz.
  Future<String> schnaepchenSternBetreten({required String wo}) async {
    expect(
      schlossAn(4),
      findsNothing,
      reason: '$wo: Der Schnäppchen-Stern ist freigeschaltet – kein Schloss.',
    );
    for (var stelle = 5; stelle <= 7; stelle++) {
      expect(
        schlossAn(stelle),
        findsOneWidget,
        reason: '$wo: Der Planet an Stelle $stelle bleibt gesperrt.',
      );
    }
    final zuvor = gesprochen.length;
    await planetAntippen(4);
    final satz = blasenText();
    expect(
      gesprochen.length,
      zuvor + 1,
      reason: '$wo: Kosmo antwortet auf das Antippen mit einem Satz.',
    );
    expect(
      zuletztGesprochen(),
      satz,
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
    );
    expect(
      find.text('Schnäppchen-Stern'),
      findsOneWidget,
      reason:
          '$wo: Unter der Planeten-Reihe steht der Name „Schnäppchen-Stern“ – '
          'der Planet ist betreten.',
    );
    for (final ort in schnaepchenSternOrte) {
      expect(
        ortKachel(ort),
        findsOneWidget,
        reason: '$wo: Der Schnäppchen-Stern zeigt den Ort „$ort“.',
      );
    }
    return satz;
  }

  /// Öffnet „Zwei Läden“ über seine Kachel: Die Kachel ist offen (kein
  /// Schloss) und ein Tipp öffnet das Spiel.
  Future<void> zweiLaedenOeffnen({required String wo}) async {
    final kachel = ortKachel('zweiLaeden');
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Kachel „Zwei Läden“ steht auf dem Bildschirm.',
    );
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason:
          '$wo: Die Kachel „Zwei Läden“ ist offen – kein Schloss, das Spiel '
          'ist spielbar.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kachel ist treffbar.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_zweiLaeden')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Kachel öffnet „Zwei Läden“.',
    );
  }

  // -------------------------------------------------------------------------
  // Lesungen: Läden, Preise, Ware, Fortschritt
  // -------------------------------------------------------------------------

  /// Der Laden der [seite] – im Spiel die Tippfläche (`zweiLaeden_laden_…`),
  /// im Intro und nach der richtigen Wahl die stehende Karte.
  Finder laden(String seite) => find.byKey(Key('zweiLaeden_laden_$seite'));

  /// Die Preiskarte des Ladens der [seite] (`zweiLaeden_preis_…`).
  Finder preisKarte(String seite) => find.byKey(Key('zweiLaeden_preis_$seite'));

  /// Was das Kind am Laden der [seite] sieht: die Münzen seines Preises in
  /// Reihenfolge (`muenz_0`, `muenz_1`, …, jedes in Cent) und – ab Stufe 3 –
  /// die Ziffer daneben.
  LadenPreis preisAn(String seite) {
    final karte = preisKarte(seite);
    expect(
      karte,
      findsOneWidget,
      reason: 'Die Preiskarte des ${seite}en Ladens steht da.',
    );
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: karte,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    expect(
      stuecke,
      isNotEmpty,
      reason: 'Der Preis im ${seite}en Laden steht als Münzen da.',
    );
    final ziffer = find.descendant(
      of: karte,
      matching: find.byKey(const Key('muenz_reihe_ziffer')),
    );
    return (
      stuecke: stuecke,
      ziffer: ziffer.evaluate().isEmpty
          ? null
          : tester.widget<Text>(ziffer).data,
      cent: stuecke.fold(0, (summe, cent) => summe + cent),
    );
  }

  /// Die Seite des günstigeren Ladens – dort, wo weniger Münzen liegen (die
  /// kleinere Münzsumme): so, wie das Kind den Laden findet.
  String guenstigeSeite() {
    final rot = preisAn('rot').cent;
    final blau = preisAn('blau').cent;
    expect(
      rot,
      isNot(blau),
      reason:
          'Die beiden Läden verlangen verschiedene Preise (gelesen: rot $rot, '
          'blau $blau Cent) – das Kind muss vergleichen.',
    );
    return rot < blau ? 'rot' : 'blau';
  }

  /// Die Seite des teureren Ladens (die größere Münzsumme).
  String teureSeite() => guenstigeSeite() == 'rot' ? 'blau' : 'rot';

  /// Die Bild-Namen der Ware im Laden der [seite] (ohne Doppelte) – das Bild
  /// unter `zweiLaeden_ware_<seite>`.
  Set<String> wareImLaden(String seite) => assetNamenIn(
    find.byKey(Key('zweiLaeden_ware_$seite')),
  );

  /// Zahl der Fächer der Waren-Reihe (eins je Vergleich: `zweiLaeden_ware_<i>`).
  int warenFaecher() {
    var n = 0;
    while (sichtbar('zweiLaeden_ware_$n')) {
      n++;
    }
    return n;
  }

  /// Der Bild-Name der Ware im Fach [i] (0-basiert) der Waren-Reihe.
  String wareImFach(int i) {
    final bilder = assetNamenIn(find.byKey(Key('zweiLaeden_ware_bild_$i')));
    expect(
      bilder,
      hasLength(1),
      reason:
          'Im Fach $i der Waren-Reihe steht genau eine Ware als Bild '
          '(gelesen: $bilder).',
    );
    return bilder.single;
  }

  /// Zeigt das Fach [i] der Waren-Reihe den Stern (Vergleich gelöst)?
  bool fachMitStern(int i) => sichtbar('zweiLaeden_ware_stern_$i');

  /// Zahl der Sterne im Fortschritts-Chip der Kopfzeile (einer je Vergleich:
  /// `zweiLaeden_fortschritt_<i>` unter `zweiLaeden_fortschritt`).
  int fortschrittSterne() {
    final chip = find.byKey(const Key('zweiLaeden_fortschritt'));
    var n = 0;
    while (find
        .descendant(
          of: chip,
          matching: find.byKey(Key('zweiLaeden_fortschritt_$n')),
        )
        .evaluate()
        .isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Zahl der vollen Sterne im Fortschritts-Chip (gelöste Vergleiche).
  int fortschrittVoll() {
    final chip = find.byKey(const Key('zweiLaeden_fortschritt'));
    var voll = 0;
    for (var i = 0; ; i++) {
      final stern = find.descendant(
        of: chip,
        matching: find.byKey(Key('zweiLaeden_fortschritt_$i')),
      );
      if (stern.evaluate().isEmpty) break;
      if (tester.widget<SymbolBild>(stern).symbol == Symbol.stern) voll++;
    }
    return voll;
  }

  /// Zeigt der Laden der [seite] den Stern der richtigen Wahl
  /// (`zweiLaeden_stern_<seite>`)?
  bool sternAufLaden(String seite) => sichtbar('zweiLaeden_stern_$seite');

  /// Lässt sich der Laden der [seite] gerade antippen (im Spiel, bevor der
  /// Vergleich gelöst ist – die Tippfläche), oder steht er nur da (Intro,
  /// nach der richtigen Wahl)?
  bool ladenWaehlbar(String seite) =>
      tester.widget(laden(seite)) is InkWell;

  /// Trägt die Preiskarte des Ladens der [seite]
  /// (`zweiLaeden_preis_<seite>`) den goldenen Rand? Nach einem Fehlversuch
  /// hebt das Spiel beide Preise hervor (Entwurf: „beide Preise werden noch
  /// einmal hervorgehoben“), damit das Kind die Münzen noch einmal zählt –
  /// ein Rand nur um die ganze Laden-Karte würde die Ware mit hervor-
  /// heben, nicht den Preis.
  bool ladenHervorgehoben(String seite) {
    final bereich = find.byKey(Key('zweiLaeden_preis_$seite'));
    if (bereich.evaluate().isEmpty) return false;
    final karten = find
        .descendant(of: bereich, matching: find.byType(DecoratedBox))
        .evaluate();
    for (final e in karten) {
      final deko = (e.widget as DecoratedBox).decoration;
      if (deko is! BoxDecoration) continue;
      final rand = deko.border;
      if (rand is Border && rand.top.color == AppColors.gold) return true;
    }
    return false;
  }

  /// Der Wortlaut des Knopfs `zweiLaeden_weiter` („Weiter!“ oder „Fertig!“);
  /// `null`, wenn kein Knopf steht.
  String? weiterLabel() {
    final knopf = find.byKey(const Key('zweiLaeden_weiter'));
    if (knopf.evaluate().isEmpty) return null;
    return tester.widget<PrimaryCtaButton>(knopf).label;
  }

  /// Der Bild-Name des Abzeichens der Belohnung (`zweiLaeden_abzeichen`):
  /// der blaue Laden.
  String abzeichenBild() {
    final bilder = assetNamenIn(find.byKey(const Key('zweiLaeden_abzeichen')));
    expect(bilder, hasLength(1), reason: 'Die Belohnung trägt ihr Bild.');
    return bilder.single;
  }

  // -------------------------------------------------------------------------
  // Schritte: tippen, wählen, weiter, nochmal
  // -------------------------------------------------------------------------

  /// Das Kind tippt den Laden der [seite] an: Die Tippfläche ist ≥ 48 dp und
  /// treffbar. Liefert, wie weit der Laden in den Frames nach dem Tipp
  /// seitlich ausschlägt (dp) – das Wackeln nach einem Fehlversuch –, und
  /// wartet, bis der Bildschirm ruhig steht.
  Future<double> _tippAufLaden(String seite, {required String wo}) async {
    final kachel = laden(seite);
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Der $seite Laden steht auf dem Bildschirm.',
    );
    expect(
      ladenWaehlbar(seite),
      isTrue,
      reason: '$wo: Der $seite Laden lässt sich antippen.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der $seite Laden ist treffbar.',
    );
    expect(
      tester.getSize(kachel).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Tippfläche des $seite Ladens ist ≥ 48 dp.',
    );
    final start = tester.getRect(kachel).left;
    await tester.tap(kachel);
    // Die Rückmeldung startet im darauffolgenden Frame; das Wackeln (450 ms)
    // in Frames je 60 ms messen.
    await tester.pump();
    var hoechste = 0.0;
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      if (kachel.evaluate().isEmpty) break;
      final abweichung = (tester.getRect(kachel).left - start).abs();
      if (abweichung > hoechste) hoechste = abweichung;
    }
    await tester.pumpAndSettle();
    return hoechste;
  }

  /// Das Kind tippt den teureren Laden an – ein Fehlversuch: Der Laden
  /// wackelt (eine freundliche Bewegung, kein Vorwurf), beide Preise tragen
  /// den goldenen Rand, kein Stern, kein Weiter, derselbe Vergleich bleibt
  /// (dieselbe Ware, dieselben Preise), der Fortschritts-Chip zählt nicht,
  /// Kosmo ruft mit einem kindgerechten Satz zum Zählen der Münzen auf, beide
  /// Läden bleiben wählbar.
  Future<void> falschTippen({required String wo}) async {
    final teuer = teureSeite();
    final stueckeDavor = {for (final s in ladenSeiten) s: preisAn(s).stuecke};
    final wareDavor = wareImLaden('rot');
    final vollDavor = fortschrittVoll();
    final zuvor = gesprochen.length;
    final ausschlag = await _tippAufLaden(teuer, wo: wo);

    expect(
      ausschlag,
      greaterThan(1),
      reason:
          '$wo: Der getippte ($teuer) Laden wackelt – die Rückmeldung ohne '
          'Vorwurf (größter Ausschlag $ausschlag dp).',
    );
    for (final s in ladenSeiten) {
      expect(
        ladenHervorgehoben(s),
        isTrue,
        reason:
            '$wo: Die Preiskarte des $s Laden ist hervorgehoben (goldener Rand '
            'um die Münzen): Das Kind schaut noch einmal auf beide Preise '
            '(Entwurf: „beide Preise werden noch einmal hervorgehoben“).',
      );
      expect(
        preisAn(s).stuecke,
        stueckeDavor[s],
        reason: '$wo: Der Preis im $s Laden ist unverändert – derselbe Vergleich.',
      );
      expect(
        sternAufLaden(s),
        isFalse,
        reason: '$wo: Kein Stern auf dem $s Laden – noch nicht gelöst.',
      );
      expect(
        ladenWaehlbar(s),
        isTrue,
        reason: '$wo: Der $s Laden bleibt wählbar – das Kind versucht es noch einmal.',
      );
    }
    expect(
      wareImLaden('rot'),
      wareDavor,
      reason: '$wo: Dieselbe Ware steht in den Läden – derselbe Vergleich.',
    );
    expect(
      fortschrittVoll(),
      vollDavor,
      reason: '$wo: Der Fortschritts-Chip zählt den Fehlversuch nicht als gelöst.',
    );
    expect(
      sichtbar('zweiLaeden_weiter'),
      isFalse,
      reason: '$wo: Nach dem Fehlversuch gibt es kein Weiter.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Keine Belohnung nach dem Fehlversuch.',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist ohne Vorwurf („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('münz'),
      reason: '$wo: Kosmo ruft zum Zählen der Münzen auf („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('fast'), contains('zähl')),
      reason: '$wo: Kosmo sagt: fast – zähl die Münzen („$satz“).',
    );
  }

  /// Das Kind tippt den günstigeren Laden an – der Vergleich [vergleich]
  /// (1-basiert) ist gelöst: Ein Stern springt auf den Laden (nicht auf den
  /// anderen), der Fortschritts-Chip zählt [vergleich] volle Sterne, das Fach
  /// der Waren-Reihe zeigt den Stern, Kosmo lobt mit genau einem Satz,
  /// „Weiter!“ bzw. „Fertig!“ steht da, die Läden lassen sich nicht mehr
  /// antippen, keine Belohnung vor „Weiter“.
  Future<void> richtigTippen({
    required int vergleich,
    required String wo,
  }) async {
    final guenstig = guenstigeSeite();
    final teuer = teureSeite();
    expect(
      sternAufLaden(guenstig) || sternAufLaden(teuer),
      isFalse,
      reason: '$wo: Vor der Wahl trägt kein Laden einen Stern.',
    );
    final zuvor = gesprochen.length;
    await _tippAufLaden(guenstig, wo: wo);

    expect(
      sternAufLaden(guenstig),
      isTrue,
      reason:
          '$wo: Auf dem $guenstig Laden (weniger Münzen) springt der Stern – '
          'richtig, ohne Lesen zu sehen.',
    );
    expect(
      sternAufLaden(teuer),
      isFalse,
      reason: '$wo: Der $teuer Laden trägt keinen Stern.',
    );
    expect(
      fortschrittVoll(),
      vergleich,
      reason:
          '$wo: Der Fortschritts-Chip zählt $vergleich vollen Stern(e) – '
          'Vergleich $vergleich gelöst.',
    );
    expect(
      fachMitStern(vergleich - 1),
      isTrue,
      reason: '$wo: Das Fach ${vergleich - 1} der Waren-Reihe zeigt den Stern.',
    );
    expect(
      sichtbar('zweiLaeden_weiter'),
      isTrue,
      reason: '$wo: Nach der richtigen Wahl steht der Weiter-Knopf.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Erst „Weiter!“/„Fertig!“ bringt den nächsten Vergleich oder '
          'die Belohnung.',
    );
    for (final s in ladenSeiten) {
      expect(
        ladenWaehlbar(s),
        isFalse,
        reason: '$wo: Der $s Laden lässt sich nach der Lösung nicht mehr antippen.',
      );
    }
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('stimmt'), contains('schnäppchen'), contains('richtig')),
      reason: '$wo: Kosmo lobt die Wahl („$satz“).',
    );
  }

  /// Das Kind tippt „Weiter!“ (nicht der letzte Vergleich) bzw. „Fertig!“
  /// (der letzte): „Weiter!“ bringt den nächsten Vergleich – eine andere
  /// Ware in beiden Läden und in der Waren-Reihe, frische Preise ohne
  /// Hervorhebung, kein Stern, kein Weiter, beide Läden wählbar, der Chip
  /// zeigt die gelösten Sterne, Kosmo schweigt; „Fertig!“ bringt die
  /// Belohnung „Schnäppchen gefunden!“ mit [sterne] Sternen, dem Laden-Bild
  /// und Kosmos Jubel, alle Sterne des Chips voll.
  Future<void> weiterTippen({
    required int vergleich,
    required int vergleiche,
    required String wo,
    int sterne = 0,
  }) async {
    final knopf = find.byKey(const Key('zweiLaeden_weiter'));
    expect(
      knopf,
      findsOneWidget,
      reason: '$wo: Der Weiter-Knopf steht auf dem Bildschirm.',
    );
    expect(
      knopf.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Weiter-Knopf ist treffbar.',
    );
    expect(
      tester.getSize(knopf).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Der Weiter-Knopf ist ≥ 48 dp.',
    );
    final letzte = vergleich >= vergleiche;
    expect(
      weiterLabel(),
      letzte ? 'Fertig!' : 'Weiter!',
      reason:
          '$wo: In ${letzte ? 'dem letzten Vergleich heißt der Knopf „Fertig!“' : 'dem Vergleich $vergleich heißt der Knopf „Weiter!“'}.',
    );
    // Ohne Lesen unterscheidet das Kind die Knöpfe am Symbol.
    expect(
      symboleAuf('zweiLaeden_weiter'),
      letzte ? {'haken'} : {'pfeilRechtsAktion'},
      reason:
          '$wo: „${letzte ? 'Fertig!' : 'Weiter!'}“ trägt '
          '${letzte ? 'den Haken' : 'den Pfeil'} – ohne Lesen vom anderen Knopf '
          'zu unterscheiden.',
    );
    final wareDavor = wareImFach(vergleich - 1);
    final zuvor = gesprochen.length;
    await tester.tap(knopf);
    await tester.pumpAndSettle();

    if (!letzte) {
      expect(
        gesprochen.length,
        zuvor,
        reason: '$wo: Der nächste Vergleich hat keinen eigenen Satz – Kosmo schweigt.',
      );
      final neueWare = wareImFach(vergleich);
      expect(
        neueWare,
        isNot(wareDavor),
        reason:
            '$wo: Der nächste Vergleich zeigt eine andere Ware ($neueWare statt '
            '$wareDavor).',
      );
      for (final s in ladenSeiten) {
        expect(
          wareImLaden(s),
          {neueWare},
          reason: '$wo: Im $s Laden steht die neue Ware als Bild – in beiden '
              'Läden dieselbe.',
        );
        expect(
          sternAufLaden(s),
          isFalse,
          reason: '$wo: Kein Stern auf dem $s Laden – der neue Vergleich ist offen.',
        );
        expect(
          ladenHervorgehoben(s),
          isFalse,
          reason: '$wo: Die Preiskarte des $s Laden ist nicht mehr hervorgehoben.',
        );
        expect(
          ladenWaehlbar(s),
          isTrue,
          reason: '$wo: Der $s Laden ist wieder wählbar.',
        );
      }
      expect(
        fachMitStern(vergleich - 1),
        isTrue,
        reason: '$wo: Das Fach des gelösten Vergleichs zeigt weiter den Stern.',
      );
      expect(
        fachMitStern(vergleich),
        isFalse,
        reason: '$wo: Das Fach des neuen Vergleichs hat keinen Stern.',
      );
      expect(
        fortschrittSterne(),
        vergleiche,
        reason: '$wo: Der Fortschritts-Chip zeigt weiter $vergleiche Sterne.',
      );
      expect(
        fortschrittVoll(),
        vergleich,
        reason: '$wo: Der Fortschritts-Chip zählt $vergleich vollen Stern(e).',
      );
      expect(
        sichtbar('zweiLaeden_weiter'),
        isFalse,
        reason: '$wo: Vor der nächsten Wahl gibt es kein Weiter.',
      );
      expect(
        sichtbar('belohnung'),
        isFalse,
        reason: '$wo: Noch keine Belohnung – Vergleich ${vergleich + 1} von $vergleiche.',
      );
      return;
    }

    // Der letzte Vergleich: „Fertig!“ bringt die Belohnung.
    expect(
      sichtbar('belohnung'),
      isTrue,
      reason: '$wo: „Fertig!“ bringt die Belohnung.',
    );
    expect(
      find.text('Schnäppchen gefunden!'),
      findsOneWidget,
      reason: '$wo: Die Belohnung feiert das gefundene Schnäppchen.',
    );
    expect(
      belohnungsSterne(),
      sterne,
      reason:
          '$wo: Die Belohnung zeigt $sterne volle Stern(e) – Sterne nach der '
          'Regel des Spielstands (0 Fehler → 3, 1–2 Fehler → 2, ab 3 → 1).',
    );
    expect(
      abzeichenBild(),
      'laden_blau',
      reason: '$wo: Das Abzeichen der Belohnung zeigt den Laden als Bild.',
    );
    expect(
      fortschrittVoll(),
      vergleiche,
      reason: '$wo: Alle $vergleiche Sterne des Fortschritts-Chips sind voll.',
    );
    expect(
      sichtbar('zweiLaeden_weiter'),
      isFalse,
      reason: '$wo: Der Fertig-Knopf ist weg.',
    );
    pruefeKosmoSpricht(zuvor, wo: '$wo (Fertig)');
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('juhu'),
      reason: '$wo: Kosmo jubelt („$satz“).',
    );
  }

  /// „Nochmal“ aus der Belohnung: ein neues Spiel mit frischen Vergleichen,
  /// gleich im Spiel (kein „Los!“) – alle Sterne des Chips leer, kein Stern
  /// auf den Läden, keine Hervorhebung, kein Weiter, beide Läden wählbar,
  /// kein Fach mit Stern, Kosmo sagt die Regel ([satzIntro] – derselbe Satz
  /// wie im Intro).
  Future<void> nochmalTippen({
    required int vergleiche,
    required String satzIntro,
    required String wo,
  }) async {
    final zuvor = gesprochen.length;
    await tippen('belohnung_nochmal_button');
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: „Nochmal“ schließt die Belohnung.',
    );
    expect(
      sichtbar('zweiLaeden_los'),
      isFalse,
      reason: '$wo: Kein neues Intro – das Spiel ist gleich im Spiel.',
    );
    expect(
      fortschrittSterne(),
      vergleiche,
      reason: '$wo: Der Fortschritts-Chip zeigt $vergleiche Sterne.',
    );
    expect(
      fortschrittVoll(),
      0,
      reason: '$wo: Alle Sterne des Chips sind leer – ein neues Spiel.',
    );
    for (var i = 0; i < vergleiche; i++) {
      expect(
        fachMitStern(i),
        isFalse,
        reason: '$wo: Das Fach $i der Waren-Reihe hat keinen Stern.',
      );
    }
    for (final s in ladenSeiten) {
      expect(
        sternAufLaden(s),
        isFalse,
        reason: '$wo: Kein Stern auf dem $s Laden.',
      );
      expect(
        ladenHervorgehoben(s),
        isFalse,
        reason: '$wo: Die Karte des $s Laden ist nicht hervorgehoben.',
      );
      expect(
        ladenWaehlbar(s),
        isTrue,
        reason: '$wo: Der $s Laden ist gleich wählbar.',
      );
    }
    expect(
      sichtbar('zweiLaeden_weiter'),
      isFalse,
      reason: '$wo: Vor der ersten Wahl gibt es kein Weiter.',
    );
    pruefeKosmoSpricht(zuvor, wo: '$wo (Nochmal)');
    expect(
      zuletztGesprochen(),
      satzIntro,
      reason: '$wo: Kosmo sagt die Regel („$satzIntro“).',
    );
  }

  /// Prüft, dass „Zwei Läden“ ohne Lesen spielbar ist: keine Tastatur; jeder
  /// Knopf, der gerade steht, trägt ein Bild; die Läden sind Bilder (rot und
  /// blau – verschiedene); die Ware ist in beiden Läden dasselbe Bild; die
  /// Preise stehen als Münzen da – bis Stufe 2 ohne jeden Text in der
  /// Preiskarte, ab Stufe 3 nur die Ziffer daneben; der Fortschritts-Chip
  /// zeigt nur Sterne (voll oder leer); Waren-Reihe und die Bild-Demo neben
  /// Kosmo kommen ohne Text aus.
  void pruefeZweiLaedenOhneLesen({
    required ZweiLaedenStufeWerte stufe,
    required String wo,
  }) {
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
      'zweiLaeden_los',
      'zweiLaeden_weiter',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      if (!sichtbar(schluessel)) continue;
      knoepfe++;
      expect(
        bilderAuf(schluessel),
        isNotEmpty,
        reason:
            '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen '
            'erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    final ladenBilder = <String, Set<String>>{};
    for (final s in ladenSeiten) {
      ladenBilder[s] = assetNamenIn(
        find.byKey(Key('zweiLaeden_laden_bild_$s')),
      );
      expect(
        ladenBilder[s],
        contains('laden_$s'),
        reason:
            '$wo: Der $s Laden zeigt seine Ladenfront als Bild – ohne Lesen '
            'als der rote bzw. blaue Laden zu erkennen.',
      );
    }
    expect(
      ladenBilder['rot'],
      isNot(equals(ladenBilder['blau'])),
      reason:
          '$wo: Die beiden Läden zeigen verschiedene Bilder – das Kind '
          'unterscheidet sie ohne Lesen.',
    );
    final wareRot = wareImLaden('rot');
    expect(
      wareRot,
      hasLength(1),
      reason: '$wo: Im roten Laden steht genau eine Ware als Bild.',
    );
    expect(
      wareImLaden('blau'),
      wareRot,
      reason:
          '$wo: Im blauen Laden steht dieselbe Ware als Bild – beide Läden '
          'verkaufen dasselbe.',
    );
    for (final s in ladenSeiten) {
      final karte = preisKarte(s);
      expect(
        find.descendant(of: karte, matching: find.byType(GeldStueckWidget)),
        findsWidgets,
        reason:
            '$wo: Der Preis im $s Laden steht als Münzen da – das Kind zählt '
            'sie, statt zu lesen.',
      );
      final texte = find
          .descendant(of: karte, matching: find.byType(Text))
          .evaluate()
          .length;
      expect(
        texte,
        stufe.mitZiffer ? 1 : 0,
        reason: stufe.mitZiffer
            ? '$wo: In der Preiskarte des $s Laden steht neben den Münzen nur '
                'die Ziffer (ab Stufe 3).'
            : '$wo: In der Preiskarte des $s Laden steht kein Text – bis '
                'Stufe 2 wird gezählt, nicht gelesen.',
      );
    }
    for (var i = 0; i < fortschrittSterne(); i++) {
      expect(
        tester.widget<SymbolBild>(find.byKey(Key('zweiLaeden_fortschritt_$i'))).symbol,
        anyOf(Symbol.stern, Symbol.sternLeer),
        reason: '$wo: Der Fortschritts-Chip zeigt im Fach $i einen Stern – voll '
            'oder leer, ohne Text.',
      );
    }
    for (final schluessel in const [
      'zweiLaeden_fortschritt',
      'zweiLaeden_warenreihe',
    ]) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      expect(
        find.descendant(of: bereich, matching: find.byType(Text)),
        findsNothing,
        reason:
            '$wo: „$schluessel“ kommt ohne Text aus – nur Bilder und Symbole.',
      );
    }
    final reihe = find.byKey(const Key('zweiLaeden_laeden'));
    if (reihe.evaluate().isNotEmpty) {
      final texte = find
          .descendant(of: reihe, matching: find.byType(Text))
          .evaluate()
          .length;
      expect(
        texte,
        stufe.mitZiffer ? ladenSeiten.length : 0,
        reason: stufe.mitZiffer
            ? '$wo: In der Läden-Zeile steht nur die Ziffer der Preise – '
                'sonst nichts zu lesen.'
            : '$wo: In der Läden-Zeile steht kein Text – Läden, Ware und '
                'Münzen sagen alles.',
      );
    }
    final demo = find.byKey(const Key('zweiLaeden_demo'));
    if (demo.evaluate().isNotEmpty) {
      expect(
        find.descendant(of: demo, matching: find.byType(Text)),
        findsNothing,
        reason: '$wo: Die Bild-Demo neben Kosmo kommt ohne Text aus.',
      );
      expect(
        find.descendant(
          of: demo,
          matching: find.byWidgetPredicate(
            (w) => w is Image || w is SymbolBild || w is GeldStueckWidget,
          ),
        ),
        findsWidgets,
        reason: '$wo: Die Bild-Demo zeigt Bilder (Ware → weniger Münzen → Stern).',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Überlappung nur erlaubt, wenn das eine Element im anderen liegt (Vorfahre
  /// und Nachfahre) und vollständig enthalten ist; jede andere – Teilüberlappung
  /// oder zwei fremde Elemente – scheitert.
  void pruefeZweiLaedenLayout(String wo, {Finder? bereich}) {
    pruefeBedienbarkeit(tester, bereich: bereich);
    final elemente = sammleInteraktive(tester, bereich: bereich);
    for (var i = 0; i < elemente.length; i++) {
      for (var j = i + 1; j < elemente.length; j++) {
        final a = elemente[i];
        final b = elemente[j];
        final schnitt = a.rect.intersect(b.rect);
        final ueberlappend =
            !schnitt.isEmpty && schnitt.width > 0.5 && schnitt.height > 0.5;
        if (!ueberlappend) continue;
        final ineinander =
            _istNachfahreVon(a.element, b.element) ||
            _istNachfahreVon(b.element, a.element);
        final enthalten = _liegtIn(a.rect, b.rect) || _liegtIn(b.rect, a.rect);
        expect(
          ineinander && enthalten,
          isTrue,
          reason:
              '$wo: ${a.name} und ${b.name} überlappen sich: $schnitt '
              '(${a.rect} / ${b.rect}).',
        );
      }
    }
  }
}
