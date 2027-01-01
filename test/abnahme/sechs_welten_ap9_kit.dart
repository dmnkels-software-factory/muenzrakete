import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/ui/widgets/wackler.dart';

import 'ui_kit.dart' show sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart'
    show SechsWeltenAp6Schritte, sterneFuerFehler;
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP9 (Issue „Sechs neue Welten mit 18
/// Minispielen“): „Angebots-Detektiv“ auf dem Schnäppchen-Stern.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]), betreten den Schnäppchen-Stern wie in
/// AP7 (`schnaepchenSternBetreten`) und öffnen den Ort über seine Kachel
/// ([SechsWeltenAp9Schritte.detektivOeffnen]). Alles, was
/// das Kind entscheidet, lesen die Tests vom Bildschirm – nicht aus dem
/// Spielzustand:
///
/// - [detektivWerteJeStufe]: Zahl der Fälle je Altersstufe aus Tabelle 1 der
///   Spezifikation (Spalten 1–3 auf die drei Altersstufen der App), dazu die
///   Betragsgrenzen der Begründung (bis Stufe 2 ganze Euro unter 10 €, ab
///   Stufe 3 bis 20 € und feinere Unterschiede – wie bei „Zwei Läden“, deren
///   Preisbereich der Detektiv teilt) und die Stücke, in denen das Kind die
///   Preise sieht.
/// - [SechsWeltenAp9Schritte.detektivPreisAn]: was das Kind am normalen Preis
///   (Glas-Karte mit dem Laden-Symbol) bzw. hinter dem roten Prozent-Schild
///   sieht – die Münzen in Reihenfolge und (ab Stufe 3) die Ziffer daneben;
///   [SechsWeltenAp9Schritte.detektivArt]: ob hinter dem Schild **weniger**
///   Münzen liegen (wirklich billiger) oder nicht (Schwindel) – so, wie das
///   Kind es erkennt (Münzreihen vergleichen, nicht rechnen);
///   [SechsWeltenAp9Schritte.detektivRichtigeWahl] /
///   [SechsWeltenAp9Schritte.detektivFalscheWahl]: „Billiger!“ (Lupe mit
///   Haken) oder „Schwindel!“ (rotes X).
/// - [SechsWeltenAp9Schritte.detektivWahlWaehlbar]: lässt sich der Urteils-
///   Knopf antippen (im Spiel, vor dem Urteil) oder steht er nur da (Intro,
///   nach dem Urteil)?
/// - [SechsWeltenAp9Schritte.detektivPreisHervorgehoben]: trägt die innere
///   Preis-Karte den goldenen Rand (Rückmeldung nach einem Fehlversuch –
///   Entwurf: „Aufklärung per Münzvergleich“)?
/// - [SechsWeltenAp9Schritte.detektivFalschTippen]: das Kind urteilt falsch –
///   der getippte Knopf wackelt, beide Preis-Karten bekommen die goldene Kante,
///   derselbe Fall bleibt, Kosmo ruft ohne Vorwurf zum Zählen auf;
///   [SechsWeltenAp9Schritte.detektivRichtigTippen]: das Kind urteilt richtig –
///   der Detektiv-Stempel springt auf, Fortschritt, Kosmo lobt je nach Art des
///   Angebots, „Weiter!“/„Fertig!“;
///   [SechsWeltenAp9Schritte.detektivWeiterTippen]: „Weiter!“ bringt den
///   nächsten Fall (neue Ware, Kosmo schweigt), „Fertig!“ die Belohnung
///   „Detektiv-Ehre!“; [SechsWeltenAp9Schritte.detektivNochmalTippen]:
///   „Nochmal“ legt ein neues Spiel auf, gleich im Spiel.
/// - [SechsWeltenAp9Schritte.pruefeDetektivOhneLesen]: keine Tastatur, jeder
///   Knopf trägt ein Bild, Ware, Prozent-Schild und Preise sind Bilder bzw.
///   Münzen, kein Rechenausdruck auf dem Bildschirm; die Worte an den Urteils-
///   Knöpfen ([SechsWeltenAp9Schritte.pruefeDetektivUrteilsLabels]) stehen in
///   jeder Phase vollständig in einer Zeile im Knopf.
/// - [SechsWeltenAp9Schritte.pruefeDetektivLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt – abgeschaltete Knöpfe (unter einem
///   `IgnorePointer`: im Intro, nach dem Urteil) sind keine Touch-Ziele und
///   müssen nur untreffbar sein.

/// Die beiden Preis-Karten nach ihrer Seite: der normale Preis links (Glas-
/// Karte `detektiv_normalpreis` mit Laden-Symbol und Ware), das Angebot rechts
/// (das rote Prozent-Schild `detektiv_schild`).
const List<String> detektivSeiten = ['normal', 'angebot'];

/// Der Schlüssel der Karte der [seite] (über `detektivSeiten`).
const Map<String, String> detektivKartenSchluessel = {
  'normal': 'detektiv_normalpreis',
  'angebot': 'detektiv_schild',
};

/// Der Schlüssel der inneren Preis-Karte der [seite] – sie trägt die goldene
/// Kante nach einem Fehlversuch.
const Map<String, String> detektivPreisKartenSchluessel = {
  'normal': 'detektiv_normalpreis_karte',
  'angebot': 'detektiv_angebotspreis_karte',
};

/// Die beiden Urteils-Knöpfe nach ihrem Namen (Schlüssel der Tippfläche
/// `detektiv_wahl_<name>`, Bild `detektiv_<name>.png`).
const List<String> detektivWahlen = ['billig', 'schwindel'];

/// Das Wort an jedem Urteils-Knopf (`detektiv_wahl_<name>`): „Billiger!“ (Lupe
/// mit Haken) und „Schwindel!“ (rotes X). Das Wort ist nie die einzige
/// Information (das Bild bleibt daneben), aber es muss auf dem Fire HD 10
/// vollständig in einer Zeile stehen – „Wirklich billiger!“ wurde dort mit
/// Ellipse abgeschnitten (Sichtprüfung zu PR #47); den ganzen Satz sagt Kosmo.
const Map<String, String> detektivWahlWoerter = {
  'billig': 'Billiger!',
  'schwindel': 'Schwindel!',
};

/// Die Werte von „Angebots-Detektiv“ je Altersstufe aus Tabelle 1 der
/// Spezifikation (Spalten 1–3 auf die drei Altersstufen der App: 6–7, 8–9,
/// 10 Jahre): „3 Fälle“ / „4 Fälle“ / „5 Fälle“. Tabelle 1 nennt für den
/// Detektiv nur die Zahl der Fälle; die Beträge füllt die Begründung („bis
/// Stufe 2 alle Beträge unter 10 € in ganzen Euro, gezählt, nicht gerechnet;
/// ab Stufe 3 größere Beträge und feinere Unterschiede“) – wie bei „Zwei
/// Läden“, dessen Preisbereich der Detektiv teilt: Preise 1–5 € / 1–10 € /
/// 1–20 €, ein echtes Angebot mindestens 1 € / 1 € / 50 ct billiger.
typedef DetektivStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Zahl der Fälle je Spiel (Tabelle 1).
  int faelle,

  /// Kleinster vorkommender Preis (Cent): 1 €.
  int minCent,

  /// Größter vorkommender Preis (Cent): 5 / 10 / 20 €.
  int maxCent,

  /// Kleinster Preisvorteil eines echten Angebots (Cent): 1 / 1 / 0,50 €.
  int minUnterschiedCent,

  /// Die Stücke, in denen das Kind die Preise sieht: bis Stufe 2 zählbare
  /// 1-€-Stücke (Tabelle 1, Begründung: „gezählt, nicht gerechnet“), ab
  /// Stufe 3 die Standard-Stückelung im 50-ct-Schritt.
  bool einEuroStuecke,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen (Spezifikation: „Preise
  /// werden als Münzreihen und Piktogramme gezeigt, ab Stufe 3 zusätzlich als
  /// Ziffern“); bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<DetektivStufeWerte> detektivWerteJeStufe = [
  (
    alter: 7,
    faelle: 3,
    minCent: 100,
    maxCent: 500,
    minUnterschiedCent: 100,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 9,
    faelle: 4,
    minCent: 100,
    maxCent: 1000,
    minUnterschiedCent: 100,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 10,
    faelle: 5,
    minCent: 100,
    maxCent: 2000,
    minUnterschiedCent: 50,
    einEuroStuecke: false,
    mitZiffer: true,
  ),
];

/// Was das Kind an einer der beiden Preis-Karten sieht: die Münzen des
/// Betrags in Reihenfolge (Cent) und – ab Stufe 3 – die Ziffer daneben.
typedef DetektivPreis = ({List<int> stuecke, String? ziffer, int cent});

/// Ein Geldstück, wie es das Kind in einer Preis-Karte sieht: sein Wert, ob
/// es die halbe Münze ist ([GeldStueckWidget.halb]), sein Rechteck auf dem
/// Bildschirm und sein Finder.
typedef DetektivStueck = ({int cent, bool halb, Rect rect, Finder finder});

/// Die halbe Münze ([GeldStueckWidget.halb], Schlüssel des Beschnitts).
const Key detektivHalbeMuenzeSchluessel = Key('muenz_haelfte');

/// Das Bild der 50-ct-Münze (`assets/images/muenze_c50.png`) – Kurzname wie
/// ihn [SechsWeltenAp6Schritte.assetNamenIn] liest.
const String detektivMuenzC50Bild = 'muenze_c50';

/// Wie das Kind das Angebot erkennt: Hinter dem Prozent-Schild liegen
/// **weniger** Münzen als auf der normalen Preis-Karte → wirklich billiger;
/// gleich viele oder mehr → Schwindel.
const String detektivArtBilliger = 'billiger';
const String detektivArtSchwindel = 'schwindel';

/// Rechenausdruck, der auf dem Bildschirm nichts zu suchen hat: das Kind
/// vergleicht nur Bilder (Münzreihen), es rechnet nicht.
final RegExp detektivRechenAusdruck = RegExp(
  r'[×÷=]|\bmal\b|geteilt|plus|minus',
  caseSensitive: false,
);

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

/// Ist [element] für das Kind abgeschaltet – liegt unter einem aktiven
/// [IgnorePointer] (oder [AbsorbPointer])? Dann reagiert es auf keinen Tipp
/// und ist kein Touch-Ziel: Im Intro und nach dem Urteil stehen die
/// Urteils-Knöpfe des Detektivs nur da ([SechsWeltenAp9Schritte.detektivWahlWaehlbar]
/// liest dasselbe am Baustein des Knopfs).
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

/// Die Schritte und Lesungen der AP9-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp9Schritte on Ap5Lauf {
  /// Der Eintrag von „Angebots-Detektiv“ in der Datei auf dem „Gerät“ (`null`,
  /// solange der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiDetektiv() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.schnaepchenStern.name];
    if (eintraege is! Map) return null;
    final detektiv = eintraege['angebotsDetektiv'];
    return detektiv is Map ? Map<String, Object?>.from(detektiv) : null;
  }

  /// Öffnet „Angebots-Detektiv“ über seine Kachel: Die Kachel ist offen (kein
  /// Schloss) und ein Tipp öffnet das Spiel.
  Future<void> detektivOeffnen({required String wo}) async {
    final kachel = ortKachel('angebotsDetektiv');
    expect(
      kachel,
      findsOneWidget,
      reason:
          '$wo: Die Kachel „Angebots-Detektiv“ steht auf dem Bildschirm.',
    );
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason:
          '$wo: Die Kachel „Angebots-Detektiv“ ist offen – kein Schloss, das '
          'Spiel ist spielbar.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kachel ist treffbar.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_angebotsDetektiv')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Kachel öffnet „Angebots-Detektiv“.',
    );
  }

  // -------------------------------------------------------------------------
  // Lesungen: Fächer, Ware, Preise, Fortschritt, Stempel
  // -------------------------------------------------------------------------

  /// Die Preis-Karte der [seite] (`detektiv_normalpreis` bzw. `detektiv_schild`).
  Finder detektivKarte(String seite) =>
      find.byKey(Key(detektivKartenSchluessel[seite]!));

  /// Die innere Preis-Karte der [seite] (`detektiv_normalpreis_karte` bzw.
  /// `detektiv_angebotspreis_karte`) – sie trägt die goldene Kante nach einem
  /// Fehlversuch.
  Finder detektivPreisKarte(String seite) =>
      find.byKey(Key(detektivPreisKartenSchluessel[seite]!));

  /// Was das Kind an der Preis-Karte der [seite] sieht: die Münzen in
  /// Reihenfolge (`muenz_0`, `muenz_1`, …, jedes in Cent) und – ab Stufe 3 –
  /// die Ziffer daneben.
  DetektivPreis detektivPreisAn(String seite) {
    final karte = detektivKarte(seite);
    expect(karte, findsOneWidget, reason: 'Die Karte „$seite“ steht da.');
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
      reason:
          'Der Preis auf der Karte „$seite“ steht als Münzen da – das Kind '
          'vergleicht sie, statt zu lesen.',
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

  /// Die Art des Angebots im laufenden Fall – so, wie das Kind sie am Bild
  /// erkennt: Hinter dem Prozent-Schild liegen weniger Münzen (Cent) als auf
  /// der normalen Preis-Karte → [detektivArtBilliger]; gleich viele oder
  /// mehr → [detektivArtSchwindel].
  String detektivArt() {
    final normal = detektivPreisAn('normal').cent;
    final angebot = detektivPreisAn('angebot').cent;
    expect(
      normal,
      greaterThanOrEqualTo(100),
      reason:
          'Der normale Preis liegt bei mindestens 1 € (gelesen: $normal Cent) '
          '– das Prozent-Schild allein sagt nichts, die Münzen entscheiden.',
    );
    return angebot < normal ? detektivArtBilliger : detektivArtSchwindel;
  }

  /// Der Unterschied der beiden Preise (Cent, positiv).
  int detektivUnterschied() =>
      (detektivPreisAn('normal').cent - detektivPreisAn('angebot').cent).abs();

  /// Das richtige Urteil im laufenden Fall: „Billiger!“ (die Lupe mit Haken),
  /// wenn hinter dem Schild weniger Münzen liegen, sonst „Schwindel!“.
  String detektivRichtigeWahl() =>
      detektivArt() == detektivArtBilliger ? 'billig' : 'schwindel';

  /// Das falsche Urteil im laufenden Fall.
  String detektivFalscheWahl() =>
      detektivRichtigeWahl() == 'billig' ? 'schwindel' : 'billig';

  /// Der Bild-Name der Ware im laufenden Fall (`detektiv_ware` auf der
  /// Normalpreis-Karte).
  String detektivWare() {
    final bilder = assetNamenIn(find.byKey(const Key('detektiv_ware')));
    expect(
      bilder,
      hasLength(1),
      reason:
          'Auf der Normalpreis-Karte steht genau eine Ware als Bild (gelesen: '
          '$bilder).',
    );
    return bilder.single;
  }

  /// Zahl der Fächer der Fälle-Reihe (eins je Fall: `detektiv_fall_<i>`).
  int detektivFaecher() {
    var n = 0;
    while (sichtbar('detektiv_fall_$n')) {
      n++;
    }
    return n;
  }

  /// Der Bild-Name der Ware im Fach [i] (0-basiert) der Fälle-Reihe.
  String detektivWareImFach(int i) {
    final bilder = assetNamenIn(find.byKey(Key('detektiv_fall_bild_$i')));
    expect(
      bilder,
      hasLength(1),
      reason:
          'Im Fach $i der Fälle-Reihe steht genau eine Ware als Bild (gelesen: '
          '$bilder).',
    );
    return bilder.single;
  }

  /// Zeigt das Fach [i] der Fälle-Reihe den Stern (Fall gelöst)?
  bool detektivFachMitStern(int i) => sichtbar('detektiv_fall_stern_$i');

  /// Zahl der Sterne im Fortschritts-Chip der Kopfzeile (einer je Fall:
  /// `detektiv_fortschritt_<i>` unter `detektiv_fortschritt`).
  int detektivFortschrittSterne() {
    final chip = find.byKey(const Key('detektiv_fortschritt'));
    var n = 0;
    while (find
        .descendant(
          of: chip,
          matching: find.byKey(Key('detektiv_fortschritt_$n')),
        )
        .evaluate()
        .isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Zahl der vollen Sterne im Fortschritts-Chip (gelöste Fälle).
  int detektivFortschrittVoll() {
    final chip = find.byKey(const Key('detektiv_fortschritt'));
    var voll = 0;
    for (var i = 0; ; i++) {
      final stern = find.descendant(
        of: chip,
        matching: find.byKey(Key('detektiv_fortschritt_$i')),
      );
      if (stern.evaluate().isEmpty) break;
      if (tester.widget<SymbolBild>(stern).symbol == Symbol.stern) voll++;
    }
    return voll;
  }

  /// Steht der Detektiv-Stempel zwischen den Karten (Fall richtig gelöst)?
  bool detektivStempelDa() => sichtbar('detektiv_stempel');

  /// Steht die Lupe zwischen den Karten (der Detektiv schaut noch hin)?
  bool detektivLupeDa() => sichtbar('detektiv_lupe');

  /// Der Bild-Name des Stempels (`detektiv_stempel`).
  Set<String> detektivStempelBild() =>
      assetNamenIn(find.byKey(const Key('detektiv_stempel')));

  /// Der Bild-Name des Prozent-Symbols auf dem Schild (`detektiv_schild_prozent`).
  Set<String> detektivProzentBild() =>
      assetNamenIn(find.byKey(const Key('detektiv_schild_prozent')));

  /// Der Bild-Name des Bilds auf dem Urteils-Knopf [name]
  /// (`detektiv_wahl_bild_<name>`).
  Set<String> detektivWahlBild(String name) =>
      assetNamenIn(find.byKey(Key('detektiv_wahl_bild_$name')));

  /// Lässt sich der Urteils-Knopf [name] gerade antippen (im Spiel, vor dem
  /// Urteil – die Tippfläche), oder steht er nur da (Intro, nach dem Urteil)?
  bool detektivWahlWaehlbar(String name) =>
      tester.widget(find.byKey(Key('detektiv_wahl_$name'))) is Wackler;

  /// Deckkraft des Urteils-Knopfs [name]: nach dem Urteil bleibt die gewählte
  /// Wahl hell, die andere wird gedämpft; im Spiel (Tippfläche) steht nichts
  /// gedämpft da (1,0).
  double detektivWahlDeckkraft(String name) {
    final opas = find
        .descendant(
          of: find.byKey(Key('detektiv_wahl_$name')),
          matching: find.byType(Opacity),
        )
        .evaluate();
    return opas.isEmpty ? 1.0 : (opas.first.widget as Opacity).opacity;
  }

  /// Trägt die innere Preis-Karte der [seite] (`detektiv_<seite>preis_karte`)
  /// den goldenen Rand? Nach einem Fehlversuch hebt das Spiel beide Preise
  /// hervor (Entwurf: „Aufklärung per Münzvergleich“), damit das Kind die
  /// Münzreihen noch einmal vergleicht.
  bool detektivPreisHervorgehoben(String seite) {
    final bereich = detektivPreisKarte(seite);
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

  /// Der Wortlaut des Knopfs `detektiv_weiter` („Weiter!“ oder „Fertig!“);
  /// `null`, wenn kein Knopf steht.
  String? detektivWeiterLabel() {
    final knopf = find.byKey(const Key('detektiv_weiter'));
    if (knopf.evaluate().isEmpty) return null;
    return tester.widget<PrimaryCtaButton>(knopf).label;
  }

  /// Der Bild-Name des Abzeichens der Belohnung (`detektiv_abzeichen`).
  String detektivAbzeichenBild() {
    final bilder = assetNamenIn(find.byKey(const Key('detektiv_abzeichen')));
    expect(bilder, hasLength(1), reason: 'Die Belohnung trägt ihr Bild.');
    return bilder.single;
  }

  /// Trägt der Knopf mit dem Schlüssel [schluessel] ein Bild oder Symbol
  /// (ohne Lesen erkennbar)?
  bool detektivKnopfTraegtBild(String schluessel) => find
      .descendant(
        of: find.byKey(Key(schluessel)),
        matching: find.byWidgetPredicate((w) => w is Image || w is SymbolBild),
      )
      .evaluate()
      .isNotEmpty;

  /// Das Wort an jedem Urteils-Knopf steht in einer Zeile vollständig da –
  /// nicht mit Ellipse abgekürzt, ohne „…“, vollständig in der Knopf-Fläche
  /// und mit Raum zum Knopfrand (weniger als die halbe Knopfbreite): Auf dem
  /// Fire HD 10 (halbe Spielfeldbreite je Knopf) wurde „Wirklich billig…“
  /// abgeschnitten (Review zu PR #47). Das Bild (Lupe mit Haken, rotes X)
  /// sagt dasselbe – das Wort muss lesbar sein, wo es steht.
  void pruefeDetektivUrteilsLabels({required String wo}) {
    for (final eintrag in detektivWahlWoerter.entries) {
      final knopf = find.byKey(Key('detektiv_wahl_${eintrag.key}'));
      expect(
        knopf,
        findsOneWidget,
        reason:
            '$wo: Der Urteils-Knopf „${eintrag.key}“ steht auf dem Bildschirm.',
      );
      final text = find.descendant(of: knopf, matching: find.byType(RichText));
      expect(
        text,
        findsOneWidget,
        reason: '$wo: Der Urteils-Knopf „${eintrag.key}“ trägt genau ein Wort.',
      );
      final absatz = tester.renderObject<RenderParagraph>(text);
      final gelesen = absatz.text.toPlainText(includeSemanticsLabels: false);
      expect(
        gelesen,
        eintrag.value,
        reason: '$wo: Der Urteils-Knopf „${eintrag.key}“ heißt „${eintrag.value}“.',
      );
      expect(
        absatz.didExceedMaxLines,
        isFalse,
        reason:
            '$wo: Das Wort „$gelesen“ am Urteils-Knopf „${eintrag.key}“ ist '
            'nicht mit Ellipse abgekürzt.',
      );
      expect(
        gelesen.endsWith('…'),
        isFalse,
        reason: '$wo: Am Urteils-Knopf „${eintrag.key}“ steht kein „…“.',
      );
      expect(
        absatz.getMaxIntrinsicWidth(double.infinity) * 2,
        lessThan(tester.getSize(knopf).width),
        reason:
            '$wo: Das Wort „$gelesen“ lässt reichlich Raum im Urteils-Knopf '
            '„${eintrag.key}“ (${tester.getSize(knopf).width} dp breit) – auch '
            'eine breitere Schrift als die Test-Schrift passt neben das Bild.',
      );
      final knopfRect = tester.getRect(knopf);
      final textRect = tester.getRect(text);
      expect(
        _liegtIn(textRect, knopfRect),
        isTrue,
        reason:
            '$wo: Das Wort „$gelesen“ liegt vollständig im Urteils-Knopf '
            '„${eintrag.key}“ ($textRect in $knopfRect).',
      );
    }
  }

  // -------------------------------------------------------------------------
  // Die halbe Münze: 50 ct als halbe Münze (Entwurf Abschnitt 2)
  // -------------------------------------------------------------------------

  /// Die Geldstücke der Preis-Karte [bereich] in Reihenfolge (`muenz_0`,
  /// `muenz_1`, …): Wert, halbe Münze ja/nein und Rechteck auf dem Bildschirm.
  List<DetektivStueck> detektivStueckeInKarte(Finder bereich) {
    final stuecke = <DetektivStueck>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      final stueck = tester.widget<GeldStueckWidget>(muenze);
      stuecke.add((
        cent: stueck.cent,
        halb: stueck.halb,
        rect: tester.getRect(muenze),
        finder: muenze,
      ));
    }
    return stuecke;
  }

  /// Prüft beide Preis-Karten (Normalpreis und Angebot) auf die halbe Münze
  /// und darauf, dass jedes Stück vollständig in seiner Karte liegt: Jedes
  /// 50-ct-Stück ist die **halbe Münze** – [GeldStueckWidget.halb], der
  /// Beschnitt `muenz_haelfte` ([ClipRect]) darunter, das Bild der
  /// 50-ct-Münze, etwa halb so breit wie hoch –; jedes andere Stück ist ganz
  /// (quadratisch). So sehen nicht lesende Kinder auch im feinsten Fall der
  /// Stufe 3 (50 ct Unterschied) am Angebot „weniger Münze“.
  void pruefeDetektivHalbeMuenze({required String wo}) {
    for (final seite in detektivSeiten) {
      final karte = detektivKarte(seite);
      final stuecke = detektivStueckeInKarte(karte);
      expect(
        stuecke,
        isNotEmpty,
        reason: '$wo: Auf der Karte „$seite“ liegen Münzen.',
      );
      final kartenRect = tester.getRect(karte);
      for (final stueck in stuecke) {
        final clip = find.descendant(
          of: stueck.finder,
          matching: find.byKey(detektivHalbeMuenzeSchluessel),
        );
        final bild = assetNamenIn(stueck.finder);
        expect(
          _liegtIn(stueck.rect, kartenRect),
          isTrue,
          reason:
              '$wo: Das ${stueck.cent}-ct-Stück auf der Karte „$seite“ liegt '
              'vollständig in seiner Karte (${stueck.rect} in $kartenRect).',
        );
        if (stueck.cent == 50) {
          expect(
            stueck.halb,
            isTrue,
            reason:
                '$wo: Das 50-ct-Stück auf der Karte „$seite“ ist die halbe '
                'Münze (Darstellung, nicht nur der Cent-Wert) – Entwurf: „50 ct '
                'als halbe Münze“.',
          );
          expect(
            clip,
            findsOneWidget,
            reason: '$wo: Die halbe Münze ist beschnitten (`muenz_haelfte`).',
          );
          expect(
            tester.widget(clip),
            isA<ClipRect>(),
            reason: '$wo: Der Beschnitt der halben Münze ist ein ClipRect.',
          );
          expect(
            bild,
            {detektivMuenzC50Bild},
            reason: '$wo: Die halbe Münze zeigt das Bild der 50-ct-Münze.',
          );
          expect(
            stueck.rect.width,
            lessThan(stueck.rect.height * 0.6),
            reason:
                '$wo: Die halbe Münze ist etwa halb so breit wie hoch '
                '(${stueck.rect.width} × ${stueck.rect.height} dp) – neben einem '
                'ganzen Stück „weniger Münze“, nicht eine andere Münze.',
          );
          expect(
            stueck.rect.width,
            greaterThan(stueck.rect.height * 0.3),
            reason:
                '$wo: Die halbe Münze ist ein Halbkreis, kein schmaler Splitter '
                '(${stueck.rect.width} × ${stueck.rect.height} dp).',
          );
          continue;
        }
        expect(
          stueck.halb,
          isFalse,
          reason:
              '$wo: Das ${stueck.cent}-ct-Stück auf der Karte „$seite“ ist ganz – '
              'nur 50 ct sind die halbe Münze.',
        );
        expect(
          clip,
          findsNothing,
          reason: '$wo: Das ${stueck.cent}-ct-Stück ist nicht beschnitten.',
        );
        expect(
          stueck.rect.width,
          greaterThanOrEqualTo(stueck.rect.height * 0.9),
          reason:
              '$wo: Das ${stueck.cent}-ct-Stück ist quadratisch wie die ganze '
              'Münze (${stueck.rect.width} × ${stueck.rect.height} dp).',
        );
      }
    }
  }

  // -------------------------------------------------------------------------
  // Schritte: urteilen, weiter, nochmal
  // -------------------------------------------------------------------------

  /// Das Kind tippt den Urteils-Knopf [name] an: Die Tippfläche ist ≥ 48 dp
  /// und treffbar. Liefert, wie weit der Knopf in den Frames nach dem Tipp
  /// seitlich ausschlägt (dp) – das Wackeln nach einem Fehlversuch –, und
  /// wartet, bis der Bildschirm ruhig steht.
  Future<double> _detektivTippAufWahl(String name, {required String wo}) async {
    final flaeche = find.byKey(Key('detektiv_wahl_$name'));
    expect(
      flaeche,
      findsOneWidget,
      reason: '$wo: Der Urteils-Knopf „$name“ steht auf dem Bildschirm.',
    );
    expect(
      detektivWahlWaehlbar(name),
      isTrue,
      reason: '$wo: Der Urteils-Knopf „$name“ lässt sich antippen.',
    );
    expect(
      flaeche.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Urteils-Knopf „$name“ ist treffbar.',
    );
    expect(
      tester.getSize(flaeche).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Tippfläche des Urteils-Knopfs „$name“ ist ≥ 48 dp.',
    );
    // Das Wackeln (Transform.translate im Wackler) verschiebt nur den Inhalt
    // der Tippfläche – gemessen am Material des Knopfs darunter.
    final innen = find.descendant(of: flaeche, matching: find.byType(Material)).first;
    final start = tester.getRect(innen).left;
    await tester.tap(flaeche);
    // Die Rückmeldung startet im darauffolgenden Frame; das Wackeln (450 ms)
    // in Frames je 60 ms messen.
    await tester.pump();
    var hoechste = 0.0;
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      if (innen.evaluate().isEmpty) break;
      final abweichung = (tester.getRect(innen).left - start).abs();
      if (abweichung > hoechste) hoechste = abweichung;
    }
    await tester.pumpAndSettle();
    return hoechste;
  }

  /// Das Kind urteilt falsch – ein Fehlversuch: Der getippte Knopf wackelt
  /// (eine freundliche Bewegung, kein Vorwurf), beide Preis-Karten tragen die
  /// goldene Kante, die Lupe bleibt (kein Stempel), kein Stern im Fach, kein
  /// Weiter, derselbe Fall bleibt (dieselbe Ware, dieselben Preise), der
  /// Fortschritts-Chip zählt nicht, Kosmo ruft mit einem kindgerechten Satz
  /// zum Zählen der Münzen auf, beide Knöpfe bleiben wählbar.
  Future<void> detektivFalschTippen({required String wo}) async {
    final falsch = detektivFalscheWahl();
    final stueckeDavor = {
      for (final s in detektivSeiten) s: detektivPreisAn(s).stuecke,
    };
    final wareDavor = detektivWare();
    final vollDavor = detektivFortschrittVoll();
    final zuvor = gesprochen.length;
    final ausschlag = await _detektivTippAufWahl(falsch, wo: wo);

    expect(
      ausschlag,
      greaterThan(1),
      reason:
          '$wo: Der getippte Knopf „$falsch“ wackelt – die Rückmeldung ohne '
          'Vorwurf (größter Ausschlag $ausschlag dp).',
    );
    for (final s in detektivSeiten) {
      expect(
        detektivPreisHervorgehoben(s),
        isTrue,
        reason:
            '$wo: Die Preis-Karte „$s“ ist hervorgehoben (goldene Kante um die '
            'Münzen): Das Kind vergleicht die Münzreihen noch einmal (Entwurf: '
            '„Aufklärung per Münzvergleich“).',
      );
      expect(
        detektivPreisAn(s).stuecke,
        stueckeDavor[s],
        reason: '$wo: Der Preis „$s“ ist unverändert – derselbe Fall.',
      );
    }
    expect(
      detektivWare(),
      wareDavor,
      reason: '$wo: Dieselbe Ware steht auf der Karte – derselbe Fall.',
    );
    expect(
      detektivStempelDa(),
      isFalse,
      reason: '$wo: Kein Stempel – noch nicht gelöst.',
    );
    expect(
      detektivLupeDa(),
      isTrue,
      reason: '$wo: Die Lupe bleibt – der Detektiv schaut noch einmal hin.',
    );
    expect(
      detektivFortschrittVoll(),
      vollDavor,
      reason: '$wo: Der Fortschritts-Chip zählt den Fehlversuch nicht als gelöst.',
    );
    expect(
      sichtbar('detektiv_weiter'),
      isFalse,
      reason: '$wo: Nach dem Fehlversuch gibt es kein Weiter.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Keine Belohnung nach dem Fehlversuch.',
    );
    for (final w in detektivWahlen) {
      expect(
        detektivWahlWaehlbar(w),
        isTrue,
        reason: '$wo: Der Knopf „$w“ bleibt wählbar – das Kind versucht es noch einmal.',
      );
    }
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

  /// Das Kind urteilt richtig – der Fall [fall] (1-basiert) ist gelöst: Der
  /// Stempel springt zwischen den Karten auf (die Lupe weicht), das Fach des
  /// Falls zeigt den Stern, der Fortschritts-Chip zählt [fall] volle Sterne,
  /// Kosmo lobt mit genau einem Satz – passend zur Art des Angebots (weniger
  /// Münzen hinter dem Schild: wirklich billiger; sonst: Schwindel entlarvt) –,
  /// „Weiter!“ bzw. „Fertig!“ steht da, die Knöpfe lassen sich nicht mehr
  /// antippen (die gewählte bleibt hell, die andere wird gedämpft), keine
  /// goldene Kante mehr, keine Belohnung vor „Weiter“. Liefert die Art des
  /// Angebots ([detektivArtBilliger] oder [detektivArtSchwindel]).
  Future<String> detektivRichtigTippen({
    required int fall,
    required String wo,
  }) async {
    final art = detektivArt();
    final richtig = detektivRichtigeWahl();
    final andere = detektivFalscheWahl();
    expect(
      detektivStempelDa(),
      isFalse,
      reason: '$wo: Vor dem Urteil steht kein Stempel.',
    );
    final zuvor = gesprochen.length;
    final ausschlag = await _detektivTippAufWahl(richtig, wo: wo);
    expect(
      ausschlag,
      lessThan(1),
      reason: '$wo: Der richtig getroffene Knopf wackelt nicht.',
    );

    expect(
      detektivStempelDa(),
      isTrue,
      reason: '$wo: Der Detektiv-Stempel springt zwischen den Karten auf – '
          'richtig, ohne Lesen zu sehen.',
    );
    expect(
      detektivStempelBild(),
      {'detektiv_stempel'},
      reason: '$wo: Der Stempel zeigt sein Bild.',
    );
    expect(
      detektivLupeDa(),
      isFalse,
      reason: '$wo: Die Lupe ist dem Stempel gewichen.',
    );
    expect(
      detektivFachMitStern(fall - 1),
      isTrue,
      reason: '$wo: Das Fach ${fall - 1} der Fälle-Reihe zeigt den Stern.',
    );
    expect(
      detektivFortschrittVoll(),
      fall,
      reason:
          '$wo: Der Fortschritts-Chip zählt $fall vollen Stern(e) – Fall $fall '
          'gelöst.',
    );
    expect(
      sichtbar('detektiv_weiter'),
      isTrue,
      reason: '$wo: Nach dem richtigen Urteil steht der Weiter-Knopf.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason:
          '$wo: Erst „Weiter!“/„Fertig!“ bringt den nächsten Fall oder die '
          'Belohnung.',
    );
    for (final w in detektivWahlen) {
      expect(
        detektivWahlWaehlbar(w),
        isFalse,
        reason: '$wo: Der Knopf „$w“ lässt sich nach dem Urteil nicht mehr antippen.',
      );
    }
    for (final s in detektivSeiten) {
      expect(
        detektivPreisHervorgehoben(s),
        isFalse,
        reason: '$wo: Die Preis-Karte „$s“ trägt keine goldene Kante mehr.',
      );
    }
    expect(
      detektivWahlDeckkraft(richtig),
      greaterThan(0.9),
      reason: '$wo: Die gewählte Wahl „$richtig“ bleibt hell.',
    );
    expect(
      detektivWahlDeckkraft(andere),
      lessThan(0.9),
      reason: '$wo: Die andere Wahl „$andere“ ist gedämpft.',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('stimmt'),
      reason: '$wo: Kosmo lobt das Urteil („$satz“).',
    );
    if (art == detektivArtBilliger) {
      expect(
        satz.toLowerCase(),
        contains('weniger'),
        reason:
            '$wo: Hinter dem Schild lagen weniger Münzen – Kosmo sagt: wirklich '
            'billiger („$satz“).',
      );
      expect(
        satz.toLowerCase(),
        isNot(contains('schwindel')),
        reason: '$wo: Ein echtes Angebot ist kein Schwindel („$satz“).',
      );
    } else {
      expect(
        satz.toLowerCase(),
        contains('schwindel'),
        reason:
            '$wo: Hinter dem Schild lagen nicht weniger Münzen – Kosmo sagt: das '
            'war ein Schwindel („$satz“).',
      );
    }
    return art;
  }

  /// Das Kind tippt „Weiter!“ (nicht der letzte Fall) bzw. „Fertig!“ (der
  /// letzte): „Weiter!“ bringt den nächsten Fall – eine andere Ware auf der
  /// Karte und im Fach, frische Preise ohne goldene Kante, die Lupe statt des
  /// Stempels, kein Stern im neuen Fach, kein Weiter, beide Knöpfe wählbar und
  /// hell, der Chip zeigt die gelösten Sterne, Kosmo schweigt; „Fertig!“ bringt
  /// die Belohnung „Detektiv-Ehre!“ mit [sterne] Sternen, dem Stempel-Bild und
  /// Kosmos Jubel, alle Sterne des Chips voll.
  Future<void> detektivWeiterTippen({
    required int fall,
    required int faelle,
    required String wo,
    int sterne = 0,
  }) async {
    final knopf = find.byKey(const Key('detektiv_weiter'));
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
    final letzte = fall >= faelle;
    expect(
      detektivWeiterLabel(),
      letzte ? 'Fertig!' : 'Weiter!',
      reason:
          '$wo: In ${letzte ? 'dem letzten Fall heißt der Knopf „Fertig!“' : 'Fall $fall heißt der Knopf „Weiter!“'}.',
    );
    // Ohne Lesen unterscheidet das Kind die Knöpfe am Symbol.
    expect(
      symboleAuf('detektiv_weiter'),
      letzte ? {'haken'} : {'pfeilRechtsAktion'},
      reason:
          '$wo: „${letzte ? 'Fertig!' : 'Weiter!'}“ trägt '
          '${letzte ? 'den Haken' : 'den Pfeil'} – ohne Lesen vom anderen Knopf '
          'zu unterscheiden.',
    );
    final wareDavor = detektivWare();
    final zuvor = gesprochen.length;
    await tester.tap(knopf);
    await tester.pumpAndSettle();

    if (!letzte) {
      expect(
        gesprochen.length,
        zuvor,
        reason: '$wo: Der nächste Fall hat keinen eigenen Satz – Kosmo schweigt.',
      );
      final neueWare = detektivWare();
      expect(
        neueWare,
        isNot(wareDavor),
        reason:
            '$wo: Der nächste Fall zeigt eine andere Ware ($neueWare statt '
            '$wareDavor).',
      );
      expect(
        detektivWareImFach(fall),
        neueWare,
        reason: '$wo: Im Fach $fall steht dieselbe Ware wie auf der Karte.',
      );
      expect(
        detektivStempelDa(),
        isFalse,
        reason: '$wo: Kein Stempel – der neue Fall ist offen.',
      );
      expect(
        detektivLupeDa(),
        isTrue,
        reason: '$wo: Die Lupe steht wieder zwischen den Karten.',
      );
      for (final s in detektivSeiten) {
        expect(
          detektivPreisHervorgehoben(s),
          isFalse,
          reason: '$wo: Die Preis-Karte „$s“ trägt keine goldene Kante.',
        );
      }
      for (final w in detektivWahlen) {
        expect(
          detektivWahlWaehlbar(w),
          isTrue,
          reason: '$wo: Der Knopf „$w“ ist wieder wählbar.',
        );
        expect(
          detektivWahlDeckkraft(w),
          greaterThan(0.9),
          reason: '$wo: Der Knopf „$w“ ist wieder hell.',
        );
      }
      expect(
        detektivFachMitStern(fall - 1),
        isTrue,
        reason: '$wo: Das Fach des gelösten Falls zeigt weiter den Stern.',
      );
      expect(
        detektivFachMitStern(fall),
        isFalse,
        reason: '$wo: Das Fach des neuen Falls hat keinen Stern.',
      );
      expect(
        detektivFortschrittSterne(),
        faelle,
        reason: '$wo: Der Fortschritts-Chip zeigt weiter $faelle Sterne.',
      );
      expect(
        detektivFortschrittVoll(),
        fall,
        reason: '$wo: Der Fortschritts-Chip zählt $fall vollen Stern(e).',
      );
      expect(
        sichtbar('detektiv_weiter'),
        isFalse,
        reason: '$wo: Vor dem nächsten Urteil gibt es kein Weiter.',
      );
      expect(
        sichtbar('belohnung'),
        isFalse,
        reason: '$wo: Noch keine Belohnung – Fall ${fall + 1} von $faelle.',
      );
      return;
    }

    // Der letzte Fall: „Fertig!“ bringt die Belohnung.
    expect(
      sichtbar('belohnung'),
      isTrue,
      reason: '$wo: „Fertig!“ bringt die Belohnung.',
    );
    expect(
      find.text('Detektiv-Ehre!'),
      findsOneWidget,
      reason: '$wo: Die Belohnung feiert den Detektiv.',
    );
    expect(
      belohnungsSterne(),
      sterne,
      reason:
          '$wo: Die Belohnung zeigt $sterne volle Stern(e) – Sterne nach der '
          'Regel des Spielstands (0 Fehler → 3, 1–2 Fehler → 2, ab 3 → 1).',
    );
    expect(
      detektivAbzeichenBild(),
      'detektiv_stempel',
      reason: '$wo: Das Abzeichen der Belohnung zeigt den Stempel als Bild.',
    );
    expect(
      detektivFortschrittVoll(),
      faelle,
      reason: '$wo: Alle $faelle Sterne des Fortschritts-Chips sind voll.',
    );
    expect(
      sichtbar('detektiv_weiter'),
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

  /// „Nochmal“ aus der Belohnung: ein neues Spiel mit frischen Fällen, gleich
  /// im Spiel (kein „Los!“) – alle Sterne des Chips leer, kein Fach mit Stern,
  /// die Lupe statt des Stempels, keine goldene Kante, kein Weiter, beide
  /// Knöpfe wählbar, Kosmo sagt die Regel ([satzIntro] – derselbe Satz wie im
  /// Intro).
  Future<void> detektivNochmalTippen({
    required int faelle,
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
      sichtbar('detektiv_los'),
      isFalse,
      reason: '$wo: Kein neues Intro – das Spiel ist gleich im Spiel.',
    );
    expect(
      detektivFaecher(),
      faelle,
      reason: '$wo: Die Fälle-Reihe zeigt $faelle Fächer.',
    );
    expect(
      detektivFortschrittSterne(),
      faelle,
      reason: '$wo: Der Fortschritts-Chip zeigt $faelle Sterne.',
    );
    expect(
      detektivFortschrittVoll(),
      0,
      reason: '$wo: Alle Sterne des Chips sind leer – ein neues Spiel.',
    );
    for (var i = 0; i < faelle; i++) {
      expect(
        detektivFachMitStern(i),
        isFalse,
        reason: '$wo: Das Fach $i der Fälle-Reihe hat keinen Stern.',
      );
    }
    expect(
      detektivStempelDa(),
      isFalse,
      reason: '$wo: Kein Stempel – der erste Fall ist offen.',
    );
    expect(
      detektivLupeDa(),
      isTrue,
      reason: '$wo: Die Lupe steht zwischen den Karten.',
    );
    for (final s in detektivSeiten) {
      expect(
        detektivPreisHervorgehoben(s),
        isFalse,
        reason: '$wo: Die Preis-Karte „$s“ trägt keine goldene Kante.',
      );
    }
    for (final w in detektivWahlen) {
      expect(
        detektivWahlWaehlbar(w),
        isTrue,
        reason: '$wo: Der Knopf „$w“ ist gleich wählbar.',
      );
    }
    expect(
      sichtbar('detektiv_weiter'),
      isFalse,
      reason: '$wo: Vor dem ersten Urteil gibt es kein Weiter.',
    );
    pruefeKosmoSpricht(zuvor, wo: '$wo (Nochmal)');
    expect(
      zuletztGesprochen(),
      satzIntro,
      reason: '$wo: Kosmo sagt die Regel („$satzIntro“).',
    );
  }

  // -------------------------------------------------------------------------
  // Prüfungen: Werte je Stufe, ohne Lesen, Layout
  // -------------------------------------------------------------------------

  /// Prüft den laufenden Fall – gelesen als die beiden Münz-Reihen – gegen
  /// die Werte der Stufe: Beide Preise liegen zwischen 1 € und
  /// [DetektivStufeWerte.maxCent] und im Schritt der Stufe (bis Stufe 2 ganze
  /// Euro, ab Stufe 3 50 ct); ein echtes Angebot (weniger Münzen hinter dem
  /// Schild) ist um mindestens [DetektivStufeWerte.minUnterschiedCent]
  /// billiger, ein Schwindel (gleich viele oder mehr Münzen) höchstens teurer
  /// als der Normalpreis; bis Stufe 2 lauter 1-€-Stücke ohne Ziffer, ab
  /// Stufe 3 die Standard-Stückelung mit der Ziffer des Betrags daneben; jedes
  /// 50-ct-Stück die halbe Münze, jedes Stück vollständig in seiner Karte.
  /// Liefert die Art des Angebots ([detektivArtBilliger] oder
  /// [detektivArtSchwindel]).
  String pruefeDetektivFall(DetektivStufeWerte stufe, {required String wo}) {
    final preis = {for (final s in detektivSeiten) s: detektivPreisAn(s)};
    pruefeDetektivHalbeMuenze(wo: wo);
    for (final s in detektivSeiten) {
      final p = preis[s]!;
      expect(
        p.cent,
        greaterThanOrEqualTo(stufe.minCent),
        reason:
            '$wo: Der Preis „$s“ liegt bei mindestens ${stufe.minCent ~/ 100} € '
            '(gelesen: ${p.stuecke}).',
      );
      expect(
        p.cent,
        lessThanOrEqualTo(stufe.maxCent),
        reason:
            '$wo: Der Preis „$s“ liegt bei höchstens ${stufe.maxCent ~/ 100} € '
            '(Tabelle 1, Begründung, ${stufe.alter} Jahre; gelesen: ${p.stuecke}).',
      );
      for (final cent in p.stuecke) {
        expect(
          cent % 50,
          0,
          reason:
              '$wo: Das Stück zu $cent Cent auf der Karte „$s“ ist eine Münze der '
              'App – ganze Euro oder die halbe Münze (gelesen: ${p.stuecke}).',
        );
      }
      if (stufe.einEuroStuecke) {
        expect(
          p.stuecke.where((c) => c == 50).length,
          lessThanOrEqualTo(1),
          reason:
              '$wo: Der Preis „$s“ besteht aus 1-€-Stücken und höchstens einer '
              'halben Münze – das Kind zählt sie (Tabelle 1: bis Stufe 2 ganze '
              'Euro, gezählt; gelesen: ${p.stuecke}).',
        );
        expect(
          p.stuecke.every((c) => c == 100 || c == 50),
          isTrue,
          reason:
              '$wo: Der Preis „$s“ besteht nur aus 1-€-Stücken und höchstens '
              'einer halben Münze (gelesen: ${p.stuecke}).',
        );
        expect(
          p.ziffer,
          isNull,
          reason:
              '$wo: Neben den Münzen des Preises „$s“ steht keine Ziffer – bis '
              'Stufe 2 wird gezählt, nicht gelesen (gelesen: ${p.ziffer}).',
        );
      } else {
        expect(
          p.ziffer,
          MuenzReihe.kurz(p.cent),
          reason:
              '$wo: Ab Stufe 3 steht die Ziffer „${MuenzReihe.kurz(p.cent)}“ neben '
              'den Münzen des Preises „$s“ (gelesen: ${p.ziffer}).',
        );
      }
    }
    final normal = preis['normal']!.cent;
    final angebot = preis['angebot']!.cent;
    final art = detektivArt();
    if (art == detektivArtBilliger) {
      expect(
        normal - angebot,
        greaterThanOrEqualTo(stufe.minUnterschiedCent),
        reason:
            '$wo: Das echte Angebot ist mindestens ${stufe.minUnterschiedCent} Cent '
            'billiger als der normale Preis (Tabelle 1, Begründung; gelesen: '
            '$normal → $angebot Cent).',
      );
    } else {
      expect(
        angebot - normal,
        greaterThanOrEqualTo(0),
        reason:
            '$wo: Der Schwindel kostet nicht weniger als der normale Preis '
            '(gelesen: $normal → $angebot Cent).',
      );
    }
    return art;
  }

  /// Prüft, dass „Angebots-Detektiv“ ohne Lesen und ohne Rechnen spielbar
  /// ist: keine Tastatur; jeder Knopf, der gerade steht, trägt ein Bild; die
  /// zwei Urteils-Knöpfe tragen verschiedene Bilder (Lupe mit Haken, rotes X);
  /// die Ware ist ein Bild; der normale Preis ist am Laden-Symbol erkennbar,
  /// das Angebot am Prozent-Symbol als Bild auf der roten Karte; beide Preise
  /// stehen als Münzen da – bis Stufe 2 ohne jeden Text in den Karten, ab
  /// Stufe 3 nur die Ziffern daneben; der Fortschritts-Chip zeigt nur Sterne;
  /// die Fälle-Reihe und die Bild-Demo neben Kosmo kommen ohne Text aus; auf
  /// dem ganzen Bildschirm steht kein Rechenausdruck.
  void pruefeDetektivOhneLesen({
    required DetektivStufeWerte stufe,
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
      'detektiv_los',
      'detektiv_weiter',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      if (!sichtbar(schluessel)) continue;
      knoepfe++;
      expect(
        detektivKnopfTraegtBild(schluessel),
        isTrue,
        reason:
            '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    final wahlBilder = {for (final w in detektivWahlen) w: detektivWahlBild(w)};
    for (final w in detektivWahlen) {
      expect(
        wahlBilder[w],
        isNotEmpty,
        reason:
            '$wo: Der Urteils-Knopf „$w“ trägt sein Bild – das Kind erkennt '
            '„Billiger!“ an der Lupe mit Haken und „Schwindel!“ am X, '
            'ohne zu lesen.',
      );
    }
    expect(
      wahlBilder['billig'],
      isNot(equals(wahlBilder['schwindel'])),
      reason:
          '$wo: Die beiden Urteils-Knöpfe tragen verschiedene Bilder – ohne '
          'Lesen zu unterscheiden (gelesen: $wahlBilder).',
    );
    pruefeDetektivUrteilsLabels(wo: wo);
    final fall = find.byKey(const Key('detektiv_fall'));
    expect(fall, findsOneWidget, reason: '$wo: Der Fall steht auf dem Bildschirm.');
    final ware = assetNamenIn(find.byKey(const Key('detektiv_ware')));
    expect(
      ware,
      hasLength(1),
      reason: '$wo: Auf der Normalpreis-Karte steht genau eine Ware als Bild '
          '(gelesen: $ware).',
    );
    final normalpreis = find.byKey(const Key('detektiv_normalpreis'));
    expect(
      find.descendant(
        of: normalpreis,
        matching: find.byWidgetPredicate(
          (w) => w is SymbolBild && w.symbol == Symbol.laden,
        ),
      ),
      findsOneWidget,
      reason:
          '$wo: Über der Ware steht das Laden-Symbol – so viel kostet es sonst, '
          'ohne Lesen erkennbar.',
    );
    expect(
      detektivProzentBild(),
      isNotEmpty,
      reason:
          '$wo: Auf dem Sonderangebots-Schild steht das Prozent-Symbol als Bild – '
          'ohne Lesen als das Angebot erkennbar.',
    );
    for (final s in detektivSeiten) {
      expect(
        find.descendant(
          of: detektivKarte(s),
          matching: find.byType(GeldStueckWidget),
        ),
        findsWidgets,
        reason:
            '$wo: Der Preis „$s“ steht als Münzen da – das Kind vergleicht sie, '
            'statt zu lesen oder zu rechnen.',
      );
    }
    final texte = find
        .descendant(of: fall, matching: find.byType(Text))
        .evaluate()
        .length;
    expect(
      texte,
      stufe.mitZiffer ? 2 : 0,
      reason: stufe.mitZiffer
          ? '$wo: In den Karten des Falls steht nur die Ziffer der zwei Preise – '
                'sonst nichts zu lesen.'
          : '$wo: In den Karten des Falls steht kein Text – Ware, Schild und '
                'Münzen sagen alles.',
    );
    for (var i = 0; i < detektivFortschrittSterne(); i++) {
      expect(
        tester
            .widget<SymbolBild>(find.byKey(Key('detektiv_fortschritt_$i')))
            .symbol,
        anyOf(Symbol.stern, Symbol.sternLeer),
        reason:
            '$wo: Der Fortschritts-Chip zeigt im Fach $i einen Stern – voll '
            'oder leer, ohne Text.',
      );
    }
    for (var i = 0; i < detektivFaecher(); i++) {
      expect(
        detektivWareImFach(i),
        isNotEmpty,
        reason: '$wo: Das Fach $i der Fälle-Reihe zeigt seine Ware als Bild.',
      );
    }
    for (final schluessel in const [
      'detektiv_fortschritt',
      'detektiv_faelle',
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
    final demo = find.byKey(const Key('detektiv_demo'));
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
        reason:
            '$wo: Die Bild-Demo zeigt Bilder (Prozent-Schild → Angebot → '
            'normaler Preis → Lupe).',
      );
    }
    // Kein Rechenausdruck auf dem ganzen Bildschirm (auch Kosmos Satz und die
    // Knöpfe nicht): Das Kind vergleicht nur Bilder.
    for (final e
        in find
            .descendant(
              of: find.byKey(const Key('ort_screen_angebotsDetektiv')),
              matching: find.byType(Text),
            )
            .evaluate()) {
      final text = (e.widget as Text).data ?? '';
      expect(
        detektivRechenAusdruck.hasMatch(text),
        isFalse,
        reason: '$wo: Auf dem Bildschirm steht kein Rechenausdruck („$text“).',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Was unter einem aktiven `IgnorePointer` steht (die Urteils-Knöpfe im
  /// Intro und nach dem Urteil), ist abgeschaltet und kein Touch-Ziel – es
  /// muss nur untreffbar sein; alles andere muss vollständig auf dem
  /// Bildschirm liegen, an der Mitte treffbar sein und ≥ 48 dp messen.
  ///
  /// Überlappung nur erlaubt, wenn das eine Element im anderen liegt (Vorfahre
  /// und Nachfahre) und vollständig enthalten ist; jede andere – Teilüberlappung
  /// oder zwei fremde Elemente – scheitert.
  void pruefeDetektivLayout(String wo, {Finder? bereich}) {
    final logisch = tester.view.physicalSize / tester.view.devicePixelRatio;
    final alle = sammleInteraktive(tester, bereich: bereich);
    final elemente = [
      for (final e in alle)
        if (!_istAbgeschaltet(e.element)) e,
    ];
    expect(
      elemente,
      isNotEmpty,
      reason: '$wo: Es gibt erreichbare Touch-Ziele.',
    );
    for (final e in alle.where((e) => _istAbgeschaltet(e.element))) {
      expect(
        e.finder.hitTestable(),
        findsNothing,
        reason:
            '$wo: ${e.name} ist abgeschaltet – ein Tap trifft es nicht.',
      );
    }
    for (final element in elemente) {
      final box = element.rect;
      expect(
        box.left >= -0.5 &&
            box.top >= -0.5 &&
            box.right <= logisch.width + 0.5 &&
            box.bottom <= logisch.height + 0.5,
        isTrue,
        reason:
            '$wo: ${element.name} ragt über den Screen hinaus: $box '
            '(Screen: $logisch).',
      );
      expect(
        element.finder.hitTestable(),
        findsOneWidget,
        reason:
            '$wo: ${element.name} ist an seiner Mitte verdeckt oder außerhalb '
            'des Screens – ein Tap träfe es nicht.',
      );
      expect(
        box.width,
        greaterThanOrEqualTo(48),
        reason:
            '$wo: ${element.name} ist nur ${box.width} dp breit – Minimum '
            '48 dp.',
      );
      expect(
        box.height,
        greaterThanOrEqualTo(48),
        reason:
            '$wo: ${element.name} ist nur ${box.height} dp hoch – Minimum '
            '48 dp.',
      );
    }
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
