import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/theme.dart' show AppText;
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart';
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP12 (Issue „Sechs neue Welten mit 18
/// Minispielen“): Limonadenstand auf dem Fleißstern – einkaufen, Preis
/// festlegen, verkaufen; Gewinn oder Verlust ohne Lesen erkennbar.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]), betreten den Fleißstern wie in AP10
/// ([SechsWeltenAp10Schritte.fleissSternBetreten]) und öffnen den Ort über
/// seine Kachel ([SechsWeltenAp12Schritte.limoOeffnen]). Alles, was das Kind
/// entscheidet, lesen die Tests vom Bildschirm – nicht aus dem Spielzustand:
///
/// - [limoWerteJeStufe]: Startkapital, Krugpreis, Preisspanne und Kundenzahl
///   je Altersstufe aus Tabelle 1 der Spezifikation (Spalten 1–3 auf die drei
///   Altersstufen der App).
/// - Geld-Beutel ([SechsWeltenAp12Schritte.limoRestgeld]), Kasse
///   ([SechsWeltenAp12Schritte.limoEinnahmen]), Krugpreis ([SechsWeltenAp12Schritte.limoKrugPreis]),
///   Becherpreis ([SechsWeltenAp12Schritte.limoBecherPreis]), das Geld eines
///   Kunden ([SechsWeltenAp12Schritte.limoKundeGeld]) und der Gewinn der
///   Ergebnis-Karte ([SechsWeltenAp12Schritte.limoErgebnisBetrag]) als
///   Münz-Reihen; die gekauften Krüge ([SechsWeltenAp12Schritte.limoKruege])
///   und der Becher-Vorrat ([SechsWeltenAp12Schritte.limoBecherGesamt] /
///   [SechsWeltenAp12Schritte.limoBecherVoll]) als zählbare Bilder.
/// - [SechsWeltenAp12Schritte.limoKundeLeuchtet]: leuchtet der Kunde beim
///   Preis festlegen (kann bezahlen)? [SechsWeltenAp12Schritte.limoKundeAusgang]:
///   wie ist er gegangen (Haken, rotes X, leerer Becher)?
/// - [SechsWeltenAp12Schritte.limoErgebnisBild]: das Bild der Ergebnis-Karte
///   (grüner Pfeil, Waage, roter Pfeil).
/// - [SechsWeltenAp12Schritte.limoKundeBedienen]: einen Kunden bedienen – der
///   Ausgang erscheint, die Kasse klingelt, Kosmo meldet es.
/// - [SechsWeltenAp12Schritte.pruefeLimoOhneLesen]: keine Tastatur, jeder
///   Knopf trägt ein Bild, alle Beträge sind Münzen, Kunden, Krüge, Becher und
///   das Ergebnis sind Bilder; kein Rechenausdruck.
/// - [SechsWeltenAp12Schritte.pruefeLimoLayout]: Touch-Ziele ≥ 48 dp, treffbar,
///   nichts überlappt – abgeschaltete Flächen (unter einem `IgnorePointer`:
///   Kunden, die nicht an der Reihe sind, gesperrte Plus-/Minus-Knöpfe) sind
///   keine Touch-Ziele und müssen nur untreffbar sein.
/// - [SechsWeltenAp12Schritte.pruefeLimoZiffern] (von der Layout-Prüfung in
///   jeder Phase aufgerufen, ab Stufe 3): Jede Ziffer in 40 sp
///   ([AppText.zahl], Entwurf Abschnitt 5), vollständig in ihrer Karte, kein
///   Münz-Stück und keine andere Ziffer überlappend; in den Reihen mit der
///   Ziffer daneben oder unter den Münzen eine unverkleinerte 52-dp-Zeile
///   (nur die Kunden-Ziffer darf auf die Kartenbreite schrumpfen).
///
/// Die Schlange der Kunden zieht der Screen aus dem Zufall (kein Seed) – die
/// Tests lesen das Geld der Kunden vom Bildschirm, bevor sie entscheiden, und
/// wählen Krüge und Preis so, dass der Ausgang sicher ist (Tabelle 1, Stufe 1:
/// mit fünf Krugen zum Preis von 1 € kaufen alle vier Kunden → Verlust; mit
/// einem Krug → Gewinn; mit vier Krügen → Gleichstand).

/// Die Werte des Limonadenstands je Altersstufe aus Tabelle 1 der
/// Spezifikation (Zeile „Limonadenstand“, Spalten 1–3 auf die drei
/// Altersstufen der App: 6–7, 8–9, 10 Jahre): „5 € Start, Krug 1 €, Becher
/// 1–2 €, 4 Kunden“ / „8 €, 2 €, 1–3 €, 5 Kunden“ / „10 €, 2 €, 0,50–3 €,
/// 6 Kunden“.
typedef LimoStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Startkapital im Geldbeutel (Cent): 5 / 8 / 10 €.
  int startCent,

  /// Preis eines Krugs (Cent): 1 / 2 / 2 €.
  int krugCent,

  /// Niedrigster wählbarer Becherpreis (Cent): 1 / 1 / 0,50 €.
  int preisMinCent,

  /// Höchster wählbarer Becherpreis (Cent): 2 / 3 / 3 €.
  int preisMaxCent,

  /// Schritt der Plus-/Minus-Knöpfe beim Preis (Cent): 1 € / 1 € / 50 ct.
  int preisSchrittCent,

  /// Zahl der Kunden: 4 / 5 / 6.
  int kunden,

  /// Die Stücke, in denen das Kind Beträge sieht: bis Stufe 2 zählbare
  /// 1-€-Stücke ohne Ziffer (Tabelle 1: „gezählt, nicht gerechnet“), ab
  /// Stufe 3 die Standard-Stückelung (50 ct als halbe Münze) mit Ziffer.
  bool einEuroStuecke,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen; bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<LimoStufeWerte> limoWerteJeStufe = [
  (
    alter: 7,
    startCent: 500,
    krugCent: 100,
    preisMinCent: 100,
    preisMaxCent: 200,
    preisSchrittCent: 100,
    kunden: 4,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 9,
    startCent: 800,
    krugCent: 200,
    preisMinCent: 100,
    preisMaxCent: 300,
    preisSchrittCent: 100,
    kunden: 5,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 10,
    startCent: 1000,
    krugCent: 200,
    preisMinCent: 50,
    preisMaxCent: 300,
    preisSchrittCent: 50,
    kunden: 6,
    einEuroStuecke: false,
    mitZiffer: true,
  ),
];

/// Rechenausdruck, der auf dem Bildschirm nichts zu suchen hat: Das Kind
/// kauft, wählt und verkauft – es rechnet nicht. („Plus“ als Name des
/// Knopfs in Kosmos Satz ist kein Rechenausdruck; „2 plus 2“ schon.)
final RegExp limoRechenAusdruck = RegExp(
  r'[×÷=]|\bmal\b|geteilt|\d\s*(plus|minus)\s*\d',
  caseSensitive: false,
);

/// Wie ein Kunde gegangen ist – wie das Kind es am Symbol über ihm sieht.
enum LimoAusgang {
  /// Haken: Er hat gekauft, die Münzen sind in der Kasse.
  kauft,

  /// Rotes X: Der Becher war ihm zu teuer.
  zuTeuer,

  /// Leerer Becher: Ausverkauft.
  ausverkauft,
}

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

/// Überlappen [a] und [b] sich sichtbar (mehr als 0,5 dp in beiden Richtungen)?
bool _ueberlappt(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  return !schnitt.isEmpty && schnitt.width > 0.5 && schnitt.height > 0.5;
}

/// Das Rect von [box] auf dem Bildschirm – beide Ecken einzeln umgerechnet,
/// damit eine Verkleinerung durch eine `FittedBox` (Skalierung) sichtbar wird
/// (`getRect` rechnet nur die linke obere Ecke um und nimmt die lokale Größe).
Rect _aufDemBildschirm(RenderBox box) {
  final obenLinks = box.localToGlobal(Offset.zero);
  final untenRechts = box.localToGlobal(box.size.bottomRight(Offset.zero));
  return Rect.fromPoints(obenLinks, untenRechts);
}

/// Die Zeilenhöhe der Ziffern ab Stufe 3 in voller Größe (40 sp × 1,3 –
/// [AppText.zahl]): 52 dp. Nichts darf sie verkleinern.
const double _zifferZeileHoehe = 52;

/// Liegt [element] unter der Belohnung (Key `belohnung`) – der Karte, die
/// als Feier über dem abgedunkelten Spielfeld steht? Ohne Belohnung auf dem
/// Bildschirm: nein.
bool _liegtUnterBelohnung(Element element) {
  for (final e in find.byKey(const Key('belohnung')).evaluate()) {
    if (_istNachfahreVon(element, e)) return true;
  }
  return false;
}

/// Ist [element] für das Kind abgeschaltet – liegt unter einem aktiven
/// [IgnorePointer] (oder [AbsorbPointer])? Dann reagiert es auf keinen Tipp
/// und ist kein Touch-Ziel.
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

/// Ist [element] unter einem [IgnorePointer], das Tips schluckt?
bool _unterIgnorePointer(Element element) {
  var gefunden = false;
  element.visitAncestorElements((vorfahre) {
    final w = vorfahre.widget;
    if (w is IgnorePointer && w.ignoring) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

/// Die Schritte und Lesungen der AP12-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp12Schritte on Ap5Lauf {
  /// Der Eintrag des Limonadenstands in der Datei auf dem „Gerät“ (`null`,
  /// solange der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiLimo() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.fleissStern.name];
    if (eintraege is! Map) return null;
    final limo = eintraege['limonadenstand'];
    return limo is Map ? Map<String, Object?>.from(limo) : null;
  }

  /// Öffnet den Limonadenstand wie ein Kind über seine Kachel: Die Kachel
  /// steht ohne Schloss (offen – seit AP12 spielbar) und ist treffbar; ein
  /// Tipp öffnet den Screen `ort_screen_limonadenstand`.
  Future<void> limoOeffnen({required String wo}) async {
    final kachel = ortKachel('limonadenstand');
    expect(kachel, findsOneWidget, reason: '$wo: Die Kachel „Limonadenstand“ steht auf dem Bildschirm.');
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason: '$wo: Die Kachel „Limonadenstand“ trägt kein Schloss – das Spiel ist offen.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kachel „Limonadenstand“ ist treffbar.',
    );
    expect(
      tester.getSize(kachel).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Kachel „Limonadenstand“ ist ein Touch-Ziel ≥ 48 dp.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_limonadenstand')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Kachel öffnet den Limonadenstand.',
    );
  }

  // -------------------------------------------------------------------------
  // Lesungen: Knöpfe, Geld, Krüge, Becher, Kunden, Ergebnis
  // -------------------------------------------------------------------------

  /// Das Wort am Knopf mit dem Schlüssel [schluessel] (`null`, wenn keiner steht).
  String? limoKnopfLabel(String schluessel) {
    final knopf = find.byKey(Key(schluessel));
    if (knopf.evaluate().isEmpty) return null;
    return tester.widget<PrimaryCtaButton>(knopf).label;
  }

  /// Lässt sich der runde Knopf mit dem Schlüssel [schluessel] (Plus/Minus
  /// am Krug, am Preis) antippen – trägt er einen Tipp-Detektor und kein
  /// `IgnorePointer`? Ein inaktiver Knopf (Grenze erreicht, andere Phase)
  /// ist gedämpft und nicht treffbar.
  bool limoKnopfAktiv(String schluessel) {
    final knopf = find.byKey(Key(schluessel));
    if (knopf.evaluate().isEmpty) return false;
    final element = knopf.evaluate().single;
    if (_unterIgnorePointer(element)) return false;
    return find
        .descendant(of: knopf, matching: find.byType(GestureDetector))
        .evaluate()
        .isNotEmpty;
  }

  /// Die Stücke einer Münz-Reihe in [bereich] (Cent, in Reihenfolge).
  List<int> limoStueckeIn(Finder bereich) {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    return stuecke;
  }

  /// Die Münzsumme einer Reihe in [bereich] – so, wie das Kind sie zählt.
  int limoCentIn(Finder bereich) =>
      limoStueckeIn(bereich).fold(0, (summe, cent) => summe + cent);

  /// Zeigt die Münz-Reihe in [bereich] den Platzhalter „noch nichts“?
  bool limoReiheLeerIn(Finder bereich) => find
      .descendant(
        of: bereich,
        matching: find.byKey(const Key('muenz_reihe_leer')),
      )
      .evaluate()
      .isNotEmpty;

  /// Ist in [bereich] ein 50-ct-Stück als halbe Münze zu sehen?
  bool limoHalbeMuenzeIn(Finder bereich) {
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) return false;
      final stueck = tester.widget<GeldStueckWidget>(muenze);
      if (stueck.cent == 50) return stueck.halb;
    }
  }

  /// Der Geldbeutel: das Restgeld als Münzsumme (Cent).
  int limoRestgeld() => limoCentIn(find.byKey(const Key('limo_restgeld')));

  /// Die Kasse: die Einnahmen als Münzsumme (Cent).
  int limoEinnahmen() => limoCentIn(find.byKey(const Key('limo_einnahmen')));

  /// Zeigt die Kasse den Platzhalter „noch nichts“?
  bool limoKasseLeer() => limoReiheLeerIn(find.byKey(const Key('limo_einnahmen')));

  /// Der Preis eines Krugs (Cent).
  int limoKrugPreis() => limoCentIn(find.byKey(const Key('limo_krug_preis')));

  /// Die gekauften Krüge – gezählt an der Krug-Reihe.
  int limoKruege() {
    var n = 0;
    while (sichtbar('limo_krug_$n')) {
      n++;
    }
    return n;
  }

  /// Der Becher-Vorrat: alle Becher, voll und schon verkauft (0, wenn die
  /// Karte den leeren Stern zeigt).
  int limoBecherGesamt() {
    var n = 0;
    while (sichtbar('limo_becher_$n')) {
      n++;
    }
    return n;
  }

  /// Die noch vollen Becher im Vorrat (die verkauften stehen gedämpft).
  int limoBecherVoll() {
    var n = 0;
    for (var i = 0; sichtbar('limo_becher_$i'); i++) {
      final gedaempft = find
          .descendant(
            of: find.byKey(Key('limo_becher_$i')),
            matching: find.byType(Opacity),
          )
          .evaluate()
          .isNotEmpty;
      if (!gedaempft) n++;
    }
    return n;
  }

  /// Der Becherpreis (Cent), wie er bei der Preiswahl steht.
  int limoBecherPreis() => limoCentIn(find.byKey(const Key('limo_becher_preis')));

  /// Zahl der Kunden in der Schlange.
  int limoKunden() {
    var n = 0;
    while (sichtbar('limo_kunde_$n')) {
      n++;
    }
    return n;
  }

  /// Das Geld des Kunden [i] (Cent) – seine Münz-Reihe.
  int limoKundeGeld(int i) => limoCentIn(find.byKey(Key('limo_kunde_geld_$i')));

  /// Das Bild des Kunden [i] (Asset-Name).
  Set<String> limoKundeBild(int i) =>
      assetNamenIn(find.byKey(Key('limo_kunde_bild_$i')));

  /// Ist der Kunde [i] an der Reihe – lässt er sich antippen?
  bool limoKundeTippbar(int i) =>
      tester.widget(find.byKey(Key('limo_kunde_fläche_$i'))) is GestureDetector;

  /// Leuchtet der Kunde [i] (volle Deckkraft der Karte) – beim Preis
  /// festlegen: Er kann den Becher bezahlen.
  bool limoKundeLeuchtet(int i) {
    final karte = find.byKey(Key('limo_kunde_$i'));
    if (karte.evaluate().isEmpty) return false;
    final opas = find.ancestor(of: karte, matching: find.byType(Opacity));
    if (opas.evaluate().isEmpty) return true;
    return tester.widget<Opacity>(opas.first).opacity >= 0.99;
  }

  /// Wie ist der Kunde [i] gegangen? `null`, wenn er noch nicht bedient
  /// wurde – sonst Haken, rotes X oder leerer Becher über seinem Bild.
  LimoAusgang? limoKundeAusgang(int i) {
    final ausgang = find.byKey(Key('limo_kunde_ausgang_$i'));
    if (ausgang.evaluate().isEmpty) return null;
    final symbole = {
      for (final e
          in find
              .descendant(of: ausgang, matching: find.byType(SymbolBild))
              .evaluate())
        (e.widget as SymbolBild).symbol,
    };
    if (symbole.contains(Symbol.haken)) return LimoAusgang.kauft;
    final bilder = assetNamenIn(ausgang);
    if (bilder.contains('x_rot')) return LimoAusgang.zuTeuer;
    if (bilder.contains('becher_leer')) return LimoAusgang.ausverkauft;
    fail('Unbekanntes Ausgangs-Symbol am Kunden $i: $symbole $bilder');
  }

  /// Der Schritt des Fortschritts-Chips (0 Krug, 1 Becher, 2 Kunde), an dem
  /// das Kind gerade ist – der letzte nicht gedämpfte.
  int limoSchritt() {
    var offen = -1;
    for (var i = 0; sichtbar('limo_schritt_$i'); i++) {
      final gedaempft = find
          .descendant(
            of: find.byKey(Key('limo_schritt_$i')),
            matching: find.byType(Opacity),
          )
          .evaluate()
          .isNotEmpty;
      if (!gedaempft) offen = i;
    }
    return offen;
  }

  /// Das Bild der Ergebnis-Karte: „gewinn“, „gleichstand“ oder „verlust“
  /// (Asset-Name; leer, wenn keine Ergebnis-Karte steht).
  String limoErgebnisBild() {
    final bild = find.byKey(const Key('limo_ergebnis_bild'));
    if (bild.evaluate().isEmpty) return '';
    return assetNamenIn(bild).single.split('/').last.split('.').first;
  }

  /// Die Ausgaben (Krüge) auf der Ergebnis-Karte (Cent).
  int limoErgebnisAusgaben() =>
      limoCentIn(find.byKey(const Key('limo_ergebnis_ausgaben')));

  /// Die Einnahmen (Kasse) auf der Ergebnis-Karte (Cent).
  int limoErgebnisEinnahmen() =>
      limoCentIn(find.byKey(const Key('limo_ergebnis_einnahmen')));

  /// Der Gewinn oder Verlust auf der Ergebnis-Karte (Cent, Betrag).
  int limoErgebnisBetrag() =>
      limoCentIn(find.byKey(const Key('limo_ergebnis_betrag')));

  /// Das Bild des Abzeichens in der Belohnung („gewinn“ …; leer ohne).
  String limoAbzeichenBild() {
    final bild = find.byKey(const Key('limo_abzeichen_bild'));
    if (bild.evaluate().isEmpty) return '';
    return assetNamenIn(bild).single.split('/').last.split('.').first;
  }

  /// Der Gewinn im Abzeichen der Belohnung (Cent).
  int limoAbzeichenBetrag() =>
      limoCentIn(find.byKey(const Key('limo_abzeichen_betrag')));

  /// Der Titel der Belohnung („Gewinn gemacht!“ / „Gleichstand!“).
  String limoBelohnungsTitel() =>
      tester.widget<Text>(find.byKey(const Key('belohnung_titel')).first).data!;

  /// Die Zahl der Schritt-Icons im Fortschritts-Chip (drei: Krug, Becher, Kunde).
  int limoSchritteZahl() {
    var n = 0;
    while (sichtbar('limo_schritt_$n')) {
      n++;
    }
    return n;
  }

  // -------------------------------------------------------------------------
  // Prüfungen: Intro, Ergebnis, Belohnung, ohne Lesen, Layout
  // -------------------------------------------------------------------------

  /// Prüft eine Münz-Reihe [bereich] gegen die Stufe: Die Summe ist [cent];
  /// bis Stufe 2 zählbare 1-€-Stücke ohne Ziffer, ab Stufe 3 die Ziffer des
  /// Betrags daneben; null zeigt den Platzhalter.
  void pruefeLimoReihe(Finder bereich, LimoStufeWerte stufe, int cent, {required String wo}) {
    final stuecke = limoStueckeIn(bereich);
    expect(
      stuecke.fold(0, (summe, c) => summe + c),
      cent,
      reason: '$wo: Die Münz-Reihe zeigt ${MuenzReihe.kurz(cent)} (gelesen: $stuecke).',
    );
    if (cent == 0) {
      expect(
        limoReiheLeerIn(bereich),
        isTrue,
        reason: '$wo: Der leere Betrag zeigt den Platzhalter „noch nichts“ – ohne Text.',
      );
      return;
    }
    if (stufe.einEuroStuecke) {
      expect(
        stuecke,
        everyElement(100),
        reason:
            '$wo: Der Betrag besteht aus zählbaren 1-€-Stücken (Tabelle 1: bis '
            'Stufe 2 ganze Euro; gelesen: $stuecke).',
      );
      expect(
        zifferIn(bereich),
        isNull,
        reason: '$wo: Bis Stufe 2 steht keine Ziffer neben den Münzen.',
      );
    } else {
      expect(
        zifferIn(bereich),
        MuenzReihe.kurz(cent),
        reason: '$wo: Ab Stufe 3 steht die Ziffer „${MuenzReihe.kurz(cent)}“ neben den Münzen (gelesen: ${zifferIn(bereich)}).',
      );
      expect(
        zifferStilIn(bereich),
        AppText.zahl,
        reason: '$wo: Die Ziffer steht in 40 sp (AppText.zahl – Entwurf: Zahlen ab Stufe 3 40–56 sp).',
      );
    }
  }

  /// Der Textstil der Ziffer in [bereich]; `null` ohne Ziffer.
  TextStyle? zifferStilIn(Finder bereich) {
    final ziffer = find.descendant(
      of: bereich,
      matching: find.byKey(const Key('muenz_reihe_ziffer')),
    );
    if (ziffer.evaluate().isEmpty) return null;
    return tester.widget<Text>(ziffer).style;
  }

  /// Prüft die Ziffern, die ab Stufe 3 auf dem Limonadenstand stehen
  /// (Tabelle 1: „ab Stufe 3 zusätzlich als Ziffern“; Entwurf Abschnitt 5:
  /// „Zahlen (ab Stufe 3) 40–56 sp“ – Review zu PR #51: 20 sp waren zu
  /// klein). Ohne Ziffern (bis Stufe 2) geschieht nichts.
  ///
  /// - Jede Ziffer steht in 40 sp ([AppText.zahl]).
  /// - Jede Ziffer liegt vollständig in ihrer Karte (Geld-, Krug-, Becher-,
  ///   Kunden-, Ergebnis-Karte, Abzeichen) – sie läuft nicht über – und
  ///   überlappt kein Münz-Stück und keine andere Ziffer.
  /// - In den Reihen mit der Ziffer daneben (Restgeld, Kasse, Krugpreis,
  ///   Ergebnis-Ausgaben und -Einnahmen, Abzeichen) und unter den Münzen
  ///   (Becherpreis, Ergebnis-Betrag) steht die Zeile in voller Größe
  ///   ([_zifferZeileHoehe] hoch) – keine `FittedBox` hat sie verkleinert.
  /// - Bei den Kunden (sechs Karten à 108 dp fassen keine 40-sp-Ziffer neben
  ///   den Münzen) steht die Ziffer unter ihren Münzen; die Münzen bleiben
  ///   28 dp (zählbar), die Ziffer ist höchstens 40 sp und mindestens so hoch
  ///   wie die Münzen – sie darf allein auf die Kartenbreite verkleinert
  ///   werden (Hinweis der Entwicklung zu PR #51; ob das so bleibt, entscheidet
  ///   das Design).
  void pruefeLimoZiffern(String wo) {
    final screen = find.byKey(const Key('ort_screen_limonadenstand'));
    final ziffern = find
        .descendant(of: screen, matching: find.byKey(const Key('muenz_reihe_ziffer')))
        .evaluate()
        .toList();
    if (ziffern.isEmpty) return;
    expect(
      ziffern,
      isNotEmpty,
      reason: '$wo: Ab Stufe 3 stehen Ziffern neben den Münzen.',
    );
    final karten = <Finder>[
      find.byKey(const Key('limo_geld_karte')),
      find.byKey(const Key('limo_krug_karte')),
      find.byKey(const Key('limo_becher_karte')),
      find.byKey(const Key('limo_ergebnis')),
      find.byKey(const Key('limo_abzeichen')),
      for (var i = 0; i < limoKunden(); i++) find.byKey(Key('limo_kunde_$i')),
    ];
    final kartenRects = [
      for (final karte in karten)
        if (karte.evaluate().isNotEmpty)
          _aufDemBildschirm(karte.evaluate().single.renderObject! as RenderBox),
    ];
    final zifferRects = <({String daten, Rect rect, bool inBelohnung})>[];
    for (final e in ziffern) {
      final text = e.widget as Text;
      expect(
        text.style,
        AppText.zahl,
        reason: '$wo: Die Ziffer „${text.data}“ steht in 40 sp (AppText.zahl) – Entwurf: Zahlen ab Stufe 3 40–56 sp.',
      );
      final rect = _aufDemBildschirm(e.renderObject! as RenderBox);
      zifferRects.add((
        daten: text.data ?? '',
        rect: rect,
        inBelohnung: _liegtUnterBelohnung(e),
      ));
      expect(
        kartenRects.any((karte) => _liegtIn(rect, karte)),
        isTrue,
        reason: '$wo: Die Ziffer „${text.data}“ liegt vollständig in ihrer Karte – sie läuft nicht über ($rect; Karten: $kartenRects).',
      );
    }
    // Keine Ziffer überlappt ein Münz-Stück oder eine andere Ziffer –
    // innerhalb derselben Ebene: Das Abzeichen der Belohnung liegt als
    // Karte über dem abgedunkelten Spielfeld; was darunter liegt, ist
    // verdeckt und darf unter ihm liegen.
    final stuecke = find
        .descendant(
          of: screen,
          matching: find.byWidgetPredicate((w) => w is GeldStueckWidget),
        )
        .evaluate();
    for (final e in stuecke) {
      final stueck = _aufDemBildschirm(e.renderObject! as RenderBox);
      final stueckInBelohnung = _liegtUnterBelohnung(e);
      for (final z in zifferRects) {
        if (z.inBelohnung != stueckInBelohnung) continue;
        expect(
          _ueberlappt(z.rect, stueck),
          isFalse,
          reason: '$wo: Die Ziffer „${z.daten}“ überlappt kein Münz-Stück (${z.rect} / $stueck).',
        );
      }
    }
    for (var i = 0; i < zifferRects.length; i++) {
      for (var j = i + 1; j < zifferRects.length; j++) {
        final a = zifferRects[i];
        final b = zifferRects[j];
        if (a.inBelohnung != b.inBelohnung) continue;
        expect(
          _ueberlappt(a.rect, b.rect),
          isFalse,
          reason: '$wo: Die Ziffern „${a.daten}“ und „${b.daten}“ überlappen sich nicht (${a.rect} / ${b.rect}).',
        );
      }
    }
    // Voll große Zeilen (52 dp) – nur die Kunden sind von der Regel ausgenommen.
    for (final schluessel in const [
      'limo_restgeld',
      'limo_einnahmen',
      'limo_krug_preis',
      'limo_becher_preis',
      'limo_ergebnis_ausgaben',
      'limo_ergebnis_einnahmen',
      'limo_ergebnis_betrag',
      'limo_abzeichen_betrag',
    ]) {
      final reihe = find.byKey(Key(schluessel));
      if (reihe.evaluate().isEmpty) continue;
      final ziffer = find.descendant(
        of: reihe,
        matching: find.byKey(const Key('muenz_reihe_ziffer')),
      );
      if (ziffer.evaluate().isEmpty) continue;
      final rect = _aufDemBildschirm(
        ziffer.evaluate().single.renderObject! as RenderBox,
      );
      expect(
        rect.height,
        greaterThanOrEqualTo(_zifferZeileHoehe - 0.5),
        reason: '$wo: Die Ziffer in „$schluessel“ steht in voller Größe – eine $_zifferZeileHoehe-dp-Zeile (40 sp), nicht verkleinert: $rect.',
      );
      expect(
        rect.height,
        lessThanOrEqualTo(_zifferZeileHoehe + 0.5),
        reason: '$wo: Die Ziffer in „$schluessel“ ist nicht größer als 40 sp ($_zifferZeileHoehe dp): $rect.',
      );
    }
    // Kunden: Ziffer unter den Münzen, Münzen 28 dp, Ziffer höchstens 40 sp
    // und mindestens so hoch wie die Münzen.
    for (var i = 0; i < limoKunden(); i++) {
      final geld = find.byKey(Key('limo_kunde_geld_$i'));
      final ziffer = find.descendant(
        of: geld,
        matching: find.byKey(const Key('muenz_reihe_ziffer')),
      );
      if (ziffer.evaluate().isEmpty) continue;
      final rect = _aufDemBildschirm(
        ziffer.evaluate().single.renderObject! as RenderBox,
      );
      final muenzen = find.descendant(
        of: geld,
        matching: find.byKey(const Key('muenz_0')),
      );
      expect(
        muenzen,
        findsOneWidget,
        reason: '$wo: Kunde $i hat Münzen – sein Geld als zählbare Stücke.',
      );
      final muenzenRect = _aufDemBildschirm(
        muenzen.evaluate().single.renderObject! as RenderBox,
      );
      expect(
        muenzenRect.height,
        greaterThanOrEqualTo(27.5),
        reason: '$wo: Die Münzen des Kunden $i bleiben 28 dp groß – zählbar ($muenzenRect).',
      );
      expect(
        rect.top,
        greaterThanOrEqualTo(muenzenRect.bottom - 0.5),
        reason: '$wo: Die Ziffer des Kunden $i steht unter seinen Münzen – nicht in ihnen ($rect / $muenzenRect).',
      );
      expect(
        rect.height,
        lessThanOrEqualTo(_zifferZeileHoehe + 0.5),
        reason: '$wo: Die Ziffer des Kunden $i ist höchstens 40 sp groß: $rect.',
      );
      expect(
        rect.height,
        greaterThanOrEqualTo(muenzenRect.height - 0.5),
        reason: '$wo: Die Ziffer des Kunden $i ist mindestens so hoch wie seine Münzen – auch verkleinert noch lesbar: $rect.',
      );
    }
  }

  /// Prüft das Intro des Limonadenstands mit den Werten der Stufe: Der Screen
  /// steht, Kosmo erklärt den Ort per Sprachausgabe (gesprochen wie in der
  /// Blase – vom eigenen Stand, Krüge kaufen, Preis, verkaufen; kindgerecht),
  /// der Geldbeutel mit dem Startkapital, die Kasse leer, der Krugpreis, ein
  /// Krug gekauft, vier volle Becher, so viele Kunden wie die Stufe verlangt
  /// (jeder mit einem Bild und seinem Geld – benachbarte Bilder verschieden),
  /// das Geld jedes Kunden im Preisspiel der Stufe, die drei Schritte im
  /// Fortschritt, „Los!“ mit Symbol, kein „Nochmal“, keine Belohnung, kein
  /// Plus/Minus frei. Liefert Kosmos Satz.
  String pruefeLimoIntro(LimoStufeWerte stufe, {required String wo}) {
    expect(
      sichtbar('ort_screen_limonadenstand'),
      isTrue,
      reason: '$wo: Der Limonadenstand steht auf dem Bildschirm.',
    );
    expect(limoKnopfLabel('limo_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    expect(
      symboleAuf('limo_los'),
      {'pfeilRechtsAktion'},
      reason: '$wo: „Los!“ trägt den Pfeil – ohne Lesen als Start-Knopf erkennbar.',
    );
    expect(sichtbar('limo_nochmal'), isFalse, reason: '$wo: Kein „Nochmal“.');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung.');
    expect(sichtbar('limo_ergebnis'), isFalse, reason: '$wo: Keine Ergebnis-Karte.');
    for (final knopf in const ['limo_krug_plus', 'limo_krug_minus', 'limo_preis_plus', 'limo_preis_minus']) {
      expect(
        limoKnopfAktiv(knopf),
        isFalse,
        reason: '$wo: Im Intro lässt sich „$knopf“ nicht antippen.',
      );
    }
    final satz = blasenText();
    expect(
      zuletztGesprochen(),
      satz,
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht („$satz“).',
    );
    expect(
      sprache.hatGesprochen(satz),
      isTrue,
      reason: '$wo: Die Erklärung ist an die Sprachausgabe gegangen.',
    );
    final klein = satz.toLowerCase();
    expect(
      klein,
      anyOf(contains('krug'), contains('krüge')),
      reason: '$wo: Kosmo sagt, dass das Kind Krüge kauft („$satz“).',
    );
    expect(
      klein,
      anyOf(contains('preis'), contains('verkauf')),
      reason: '$wo: Kosmo sagt, dass das Kind einen Preis wählt und verkauft („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    pruefeBlaseVollstaendig(wo);
    expect(limoSchritteZahl(), 3, reason: '$wo: Der Fortschritt zeigt drei Schritte (Krug, Becher, Kunde).');
    for (var i = 0; i < 3; i++) {
      expect(
        assetNamenIn(find.byKey(Key('limo_schritt_$i'))),
        isNotEmpty,
        reason: '$wo: Schritt $i ist ein Bild – ohne Lesen erkennbar.',
      );
    }
    pruefeLimoReihe(find.byKey(const Key('limo_restgeld')), stufe, stufe.startCent - stufe.krugCent, wo: '$wo (Geldbeutel: Startkapital minus der erste Krug)');
    pruefeLimoReihe(find.byKey(const Key('limo_einnahmen')), stufe, 0, wo: '$wo (Kasse)');
    expect(limoKasseLeer(), isTrue, reason: '$wo: Die Kasse ist leer – Platzhalter.');
    pruefeLimoReihe(find.byKey(const Key('limo_krug_preis')), stufe, stufe.krugCent, wo: '$wo (Krugpreis)');
    expect(
      assetNamenIn(find.byKey(const Key('limo_krug_bild'))),
      {'krug'},
      reason: '$wo: Der Krug ist als Bild zu sehen.',
    );
    expect(limoKruege(), 1, reason: '$wo: Ein Krug ist gekauft (der Start der Runde).');
    expect(limoBecherGesamt(), 4, reason: '$wo: Ein Krug füllt vier Becher – der Vorrat zeigt vier.');
    expect(limoBecherVoll(), 4, reason: '$wo: Alle vier Becher sind voll.');
    expect(limoKunden(), stufe.kunden, reason: '$wo: ${stufe.kunden} Kunden warten in der Schlange (Tabelle 1, ${stufe.alter} Jahre).');
    expect(
      find.byKey(Key('limo_kunde_${stufe.kunden}')),
      findsNothing,
      reason: '$wo: Kein weiterer Kunde – Tabelle 1, ${stufe.alter} Jahre.',
    );
    for (var i = 0; i < stufe.kunden; i++) {
      expect(
        limoKundeBild(i),
        isNotEmpty,
        reason: '$wo: Kunde $i trägt ein Bild – ohne Lesen zu erkennen.',
      );
      expect(
        limoKundeTippbar(i),
        isFalse,
        reason: '$wo: Im Intro lässt sich Kunde $i nicht antippen.',
      );
      final geld = limoKundeGeld(i);
      expect(
        geld,
        greaterThanOrEqualTo(stufe.preisMinCent),
        reason: '$wo: Kunde $i hat mindestens den niedrigsten Becherpreis dabei (gelesen: $geld Cent).',
      );
      if (i > 0) {
        expect(
          limoKundeBild(i),
          isNot(limoKundeBild(i - 1)),
          reason: '$wo: Kunde $i sieht anders aus als Kunde ${i - 1} – ohne Lesen unterscheidbar.',
        );
      }
    }
    return satz;
  }

  /// Prüft die Ergebnis-Karte: Sie steht, zeigt das Bild [bild] („gewinn“,
  /// „gleichstand“ oder „verlust“), die Ausgaben für die Krüge, die Einnahmen
  /// der Kasse und den Betrag des Gewinns bzw. Verlusts als Münz-Reihen nach
  /// der Stufe.
  void pruefeLimoErgebnis(
    LimoStufeWerte stufe, {
    required String bild,
    required int ausgabenCent,
    required int einnahmenCent,
    required int betragCent,
    required String wo,
  }) {
    expect(sichtbar('limo_ergebnis'), isTrue, reason: '$wo: Die Ergebnis-Karte steht.');
    expect(
      limoErgebnisBild(),
      bild,
      reason: '$wo: Die Ergebnis-Karte zeigt „$bild“ – $bild als Bild, ohne Lesen erkennbar.',
    );
    pruefeLimoReihe(find.byKey(const Key('limo_ergebnis_ausgaben')), stufe, ausgabenCent, wo: '$wo (Ausgaben)');
    pruefeLimoReihe(find.byKey(const Key('limo_ergebnis_einnahmen')), stufe, einnahmenCent, wo: '$wo (Einnahmen)');
    pruefeLimoReihe(find.byKey(const Key('limo_ergebnis_betrag')), stufe, betragCent, wo: '$wo (Betrag)');
    expect(
      assetNamenIn(find.byKey(const Key('limo_ergebnis'))),
      contains('krug'),
      reason: '$wo: Die Ausgaben sind am Krug-Bild zu erkennen.',
    );
    expect(
      symboleAuf('limo_ergebnis'),
      contains('kasse'),
      reason: '$wo: Die Einnahmen sind an der Kasse zu erkennen.',
    );
  }

  /// Prüft die Belohnung des Orts: [titel] („Gewinn gemacht!“ oder
  /// „Gleichstand!“) mit [sterne] vollen Sternen, dem Ergebnis-Bild [bild]
  /// und dem Gewinn [betragCent] im Abzeichen, Kosmo sagt den Ergebnis-Satz
  /// [satz] (gesprochen wie in der Blase), kein „Los!“, kein „Nochmal“ aus
  /// dem Verlust, keine Kunden antippbar.
  void pruefeLimoBelohnung({
    required String titel,
    required int sterne,
    required String bild,
    required int betragCent,
    required String satz,
    required String wo,
  }) {
    expect(sichtbar('belohnung'), isTrue, reason: '$wo: Die Belohnung steht.');
    expect(
      limoBelohnungsTitel(),
      titel,
      reason: '$wo: Die Belohnung heißt „$titel“.',
    );
    expect(
      belohnungsSterne(),
      sterne,
      reason: '$wo: Die Belohnung zeigt $sterne volle Stern(e).',
    );
    expect(
      limoAbzeichenBild(),
      bild,
      reason: '$wo: Das Abzeichen der Belohnung zeigt „$bild“ – auch in der Feier ohne Lesen erkennbar.',
    );
    expect(
      limoAbzeichenBetrag(),
      betragCent,
      reason: '$wo: Das Abzeichen zeigt den Gewinn von ${MuenzReihe.kurz(betragCent)} als Münzen.',
    );
    expect(
      sichtbar('limo_los'),
      isFalse,
      reason: '$wo: Kein „Los!“ unter der Belohnung.',
    );
    expect(
      sichtbar('limo_nochmal'),
      isFalse,
      reason: '$wo: Kein „Nochmal“ aus dem Verlust.',
    );
    for (var i = 0; i < limoKunden(); i++) {
      expect(limoKundeTippbar(i), isFalse, reason: '$wo: Unter der Belohnung lässt sich kein Kunde antippen.');
    }
    expect(
      zuletztGesprochen(),
      satz,
      reason: '$wo: Kosmo sagt den Ergebnis-Satz („$satz“).',
    );
    expect(
      blasenText(),
      satz,
      reason: '$wo: In der Blase steht derselbe Satz.',
    );
    expect(
      sprache.hatGesprochen(satz),
      isTrue,
      reason: '$wo: Der Ergebnis-Satz ist an die Sprachausgabe gegangen.',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht, ohne Vorwurf („$satz“).',
    );
    pruefeBlaseVollstaendig(wo);
  }

  /// Prüft, dass der Limonadenstand ohne Lesen und ohne Rechnen spielbar ist:
  /// keine Tastatur; jeder Knopf, der gerade steht, trägt ein Bild; Krug,
  /// Becher, Kunden und das Ergebnis sind Bilder (Kunden benachbart
  /// verschieden); alle Beträge stehen als Münz-Reihen (oder Platzhalter) da;
  /// bis Stufe 2 kommen die Karten ganz ohne Text aus, ab Stufe 3 stehen nur
  /// Ziffern auf ihnen; der Fortschritt und die Demo kommen ohne Text aus;
  /// auf dem ganzen Bildschirm steht kein Rechenausdruck.
  void pruefeLimoOhneLesen({required LimoStufeWerte stufe, required String wo}) {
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
      'limo_los',
      'limo_weiter_preis',
      'limo_weiter_verkaufen',
      'limo_nochmal',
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
              matching: find.byWidgetPredicate((w) => w is Image || w is SymbolBild),
            )
            .evaluate(),
        isNotEmpty,
        reason: '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    // Die Plus-/Minus-Knöpfe sind Bilder.
    for (final schluessel in const ['limo_krug_plus', 'limo_krug_minus', 'limo_preis_plus', 'limo_preis_minus']) {
      final knopf = find.byKey(Key(schluessel));
      if (knopf.evaluate().isEmpty) continue;
      expect(
        assetNamenIn(knopf),
        isNotEmpty,
        reason: '$wo: Der Knopf „$schluessel“ ist ein Bild (Plus/Minus als Symbol).',
      );
    }
    // Beträge als Münzen oder Platzhalter.
    for (final schluessel in const [
      'limo_restgeld',
      'limo_einnahmen',
      'limo_krug_preis',
      'limo_kunde_geld_0',
    ]) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      expect(
        find
            .descendant(
              of: bereich,
              matching: find.byWidgetPredicate(
                (w) => w is GeldStueckWidget || w.key == const Key('muenz_reihe_leer'),
              ),
            )
            .evaluate(),
        isNotEmpty,
        reason: '$wo: „$schluessel“ steht als Münzen oder Platzhalter da – ohne Text.',
      );
    }
    // Krug, Becher, Kunden und Ergebnis sind Bilder; Kunden benachbart verschieden.
    for (final schluessel in const ['limo_krug_bild', 'limo_becher_preis_bild', 'limo_geldsack']) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      expect(
        assetNamenIn(bereich),
        isNotEmpty,
        reason: '$wo: „$schluessel“ ist ein Bild.',
      );
    }
    final n = limoKunden();
    for (var i = 0; i < n; i++) {
      expect(limoKundeBild(i), isNotEmpty, reason: '$wo: Kunde $i ist ein Bild.');
      if (i > 0) {
        expect(
          limoKundeBild(i),
          isNot(limoKundeBild(i - 1)),
          reason: '$wo: Kunde $i sieht anders aus als Kunde ${i - 1}.',
        );
      }
    }
    if (sichtbar('limo_ergebnis')) {
      expect(
        find.descendant(
          of: find.byKey(const Key('limo_ergebnis')),
          matching: find.byWidgetPredicate((w) => w is Image || w is SymbolBild),
        ),
        findsWidgets,
        reason: '$wo: Die Ergebnis-Karte zeigt Bilder (Pfeil/Waage, Krug, Kasse).',
      );
    }
    if (sichtbar('belohnung')) {
      expect(
        assetNamenIn(find.byKey(const Key('limo_abzeichen'))),
        isNotEmpty,
        reason: '$wo: Das Abzeichen der Belohnung ist ein Bild.',
      );
    }
    // Karten ohne Text (bis Stufe 2) bzw. nur Ziffern (ab Stufe 3).
    for (final schluessel in const [
      'limo_geld_karte',
      'limo_krug_karte',
      'limo_becher_karte',
      'limo_kunden',
      'limo_ergebnis',
      'limo_schritte',
      'limo_demo',
    ]) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      final texte = find
          .descendant(of: bereich, matching: find.byType(Text))
          .evaluate();
      if (!stufe.mitZiffer) {
        expect(
          texte,
          isEmpty,
          reason: '$wo: „$schluessel“ kommt ohne Text aus – nur Bilder und Münzen (bis Stufe 2).',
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
              of: find.byKey(const Key('ort_screen_limonadenstand')),
              matching: find.byType(Text),
            )
            .evaluate()) {
      final text = (e.widget as Text).data ?? '';
      expect(
        limoRechenAusdruck.hasMatch(text),
        isFalse,
        reason: '$wo: Auf dem Bildschirm steht kein Rechenausdruck („$text“).',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Was unter einem aktiven `IgnorePointer` steht (Kunden, die nicht an der
  /// Reihe sind; gesperrte Plus-/Minus-Knöpfe), ist abgeschaltet und kein
  /// Touch-Ziel – es muss nur untreffbar sein; alles andere muss vollständig
  /// auf dem Bildschirm liegen, an der Mitte treffbar sein und ≥ 48 dp
  /// messen. Überlappung nur erlaubt, wenn das eine Element im anderen liegt
  /// (Vorfahre und Nachfahre) und vollständig enthalten ist.
  ///
  /// Stehen ab Stufe 3 Ziffern auf dem Screen, prüft zusätzlich
  /// [pruefeLimoZiffern]: 40 sp, in ihrer Karte, nichts überlappend.
  void pruefeLimoLayout(String wo, {Finder? bereich}) {
    pruefeLimoZiffern(wo);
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
        reason: '$wo: ${e.name} ist abgeschaltet – ein Tap trifft es nicht.',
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
            '$wo: ${element.name} ist nur ${box.width} dp breit – Minimum 48 dp.',
      );
      expect(
        box.height,
        greaterThanOrEqualTo(48),
        reason:
            '$wo: ${element.name} ist nur ${box.height} dp hoch – Minimum 48 dp.',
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

  // -------------------------------------------------------------------------
  // Schritte: Los, Krüge, Preis, Verkaufen, Kunden, Nochmal, Weiter
  // -------------------------------------------------------------------------

  /// Das Kind tippt „Los!“: Das Einkaufen beginnt – Kosmo erklärt den Kauf
  /// der Krüge (einen neuen Satz, gesprochen wie in der Blase), „Los!“ ist
  /// weg, „Preis festlegen“ steht da, Plus am Krug ist frei, Minus (ein Krug)
  /// nicht, der Fortschritt zeigt den Krug-Schritt. Liefert Kosmos Satz.
  Future<String> limoLosTippen({required String wo}) async {
    expect(limoKnopfLabel('limo_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    final zuvor = gesprochen.length;
    await tippen('limo_los');
    expect(sichtbar('limo_los'), isFalse, reason: '$wo: „Los!“ ist weg.');
    expect(
      limoKnopfLabel('limo_weiter_preis'),
      'Preis festlegen',
      reason: '$wo: „Preis festlegen“ steht da – der nächste Schritt.',
    );
    expect(limoKnopfAktiv('limo_krug_plus'), isTrue, reason: '$wo: Plus am Krug ist frei – das Kind kauft ein.');
    expect(limoKnopfAktiv('limo_krug_minus'), isFalse, reason: '$wo: Minus ist gesperrt – ein Krug bleibt mindestens.');
    expect(limoKnopfAktiv('limo_preis_plus'), isFalse, reason: '$wo: Der Preis lässt sich noch nicht ändern.');
    expect(limoSchritt(), 0, reason: '$wo: Der Fortschritt steht beim Krug (Einkaufen).');
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      satz.toLowerCase(),
      contains('krug'),
      reason: '$wo: Kosmo sagt, dass das Kind Krüge kauft („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    return satz;
  }

  /// Das Kind tippt Plus am Krug: Ein Krug mehr in der Reihe, das Geld
  /// wandert aus dem Beutel ([krugCent] je Krug), ein Krug füllt vier Becher
  /// mehr, Kosmo nennt die Zahl und den Preis der Krüge (einen neuen Satz).
  Future<void> limoKrugPlus({required LimoStufeWerte stufe, required String wo}) async {
    final zuvor = gesprochen.length;
    final kruegeDavor = limoKruege();
    final restDavor = limoRestgeld();
    expect(limoKnopfAktiv('limo_krug_plus'), isTrue, reason: '$wo: Plus am Krug ist frei.');
    await tippen('limo_krug_plus');
    final stuecke = limoStueckeIn(find.byKey(const Key('limo_restgeld')));
    expect(limoKruege(), kruegeDavor + 1, reason: '$wo: Ein Krug mehr in der Reihe.');
    expect(
      limoRestgeld(),
      restDavor - stufe.krugCent,
      reason: '$wo: Der Geldbeutel hat ${MuenzReihe.kurz(stufe.krugCent)} weniger (gelesen: $stuecke).',
    );
    expect(limoBecherGesamt(), (kruegeDavor + 1) * 4, reason: '$wo: Der Vorrat wächst um vier Becher je Krug.');
    expect(limoBecherVoll(), (kruegeDavor + 1) * 4, reason: '$wo: Alle Becher sind voll.');
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      satz,
      KosmoTexte.limonadeKruege(kruegeDavor + 1, (kruegeDavor + 1) * stufe.krugCent),
      reason: '$wo: Kosmo nennt die gekauften Krüge und was sie kosten.',
    );
  }

  /// Das Kind tippt Minus am Krug: Ein Krug weniger, das Geld ist zurück im
  /// Beutel, Kosmo nennt die Krüge (einen neuen Satz).
  Future<void> limoKrugMinus({required LimoStufeWerte stufe, required String wo}) async {
    final zuvor = gesprochen.length;
    final kruegeDavor = limoKruege();
    final restDavor = limoRestgeld();
    expect(limoKnopfAktiv('limo_krug_minus'), isTrue, reason: '$wo: Minus am Krug ist frei.');
    await tippen('limo_krug_minus');
    expect(limoKruege(), kruegeDavor - 1, reason: '$wo: Ein Krug weniger in der Reihe.');
    expect(
      limoRestgeld(),
      restDavor + stufe.krugCent,
      reason: '$wo: Der Geldbeutel hat ${MuenzReihe.kurz(stufe.krugCent)} mehr zurück.',
    );
    expect(limoBecherGesamt(), (kruegeDavor - 1) * 4, reason: '$wo: Der Vorrat schrumpft um vier Becher.');
    pruefeKosmoSpricht(zuvor, wo: wo);
  }

  /// Prüft, dass der Krug-Kauf an seine Grenzen stößt: Plus ist gesperrt,
  /// wenn das Startkapital nicht mehr reicht ([maxKruege] Krüge), Minus ist
  /// gesperrt bei einem Krug. Liefert nichts – erwartet wird nur der Zustand.
  void pruefeLimoKrugGrenze({required int maxKruege, required String wo}) {
    expect(limoKruege(), maxKruege, reason: '$wo: $maxKruege Krüge gekauft – das Startkapital ist aufgebraucht.');
    expect(limoRestgeld(), 0, reason: '$wo: Der Geldbeutel ist leer.');
    expect(
      limoReiheLeerIn(find.byKey(const Key('limo_restgeld'))),
      isTrue,
      reason: '$wo: Der leere Beutel zeigt den Platzhalter.',
    );
    expect(limoKnopfAktiv('limo_krug_plus'), isFalse, reason: '$wo: Plus ist gesperrt – das Geld reicht nicht mehr.');
    expect(limoKnopfAktiv('limo_krug_minus'), isTrue, reason: '$wo: Minus ist frei.');
  }

  /// Das Kind tippt „Preis festlegen“: Die Preiswahl beginnt – Kosmo erklärt
  /// (einen neuen Satz), der Becher steht mit dem niedrigsten Preis der Stufe,
  /// Plus ist frei, Minus gesperrt, die Kunden, die den Preis bezahlen
  /// können, leuchten. Liefert Kosmos Satz.
  Future<String> limoWeiterPreis(LimoStufeWerte stufe, {required String wo}) async {
    final zuvor = gesprochen.length;
    expect(
      limoKnopfLabel('limo_weiter_preis'),
      'Preis festlegen',
      reason: '$wo: „Preis festlegen“ steht da.',
    );
    await tippen('limo_weiter_preis');
    expect(
      limoKnopfLabel('limo_weiter_verkaufen'),
      'Verkaufen!',
      reason: '$wo: „Verkaufen!“ steht da – der nächste Schritt.',
    );
    expect(limoSchritt(), 1, reason: '$wo: Der Fortschritt steht beim Becher (Preis).');
    pruefeLimoReihe(find.byKey(const Key('limo_becher_preis')), stufe, stufe.preisMinCent, wo: '$wo (Becherpreis am Anfang)');
    expect(limoKnopfAktiv('limo_preis_plus'), isTrue, reason: '$wo: Plus am Preis ist frei.');
    expect(limoKnopfAktiv('limo_preis_minus'), isFalse, reason: '$wo: Minus ist gesperrt – der niedrigste Preis steht.');
    expect(limoKnopfAktiv('limo_krug_plus'), isFalse, reason: '$wo: Am Krug lässt sich nichts mehr ändern.');
    expect(limoKnopfAktiv('limo_krug_minus'), isFalse, reason: '$wo: Am Krug lässt sich nichts mehr ändern.');
    var leuchtend = 0;
    for (var i = 0; i < limoKunden(); i++) {
      final soll = limoKundeGeld(i) >= stufe.preisMinCent;
      expect(
        limoKundeLeuchtet(i),
        soll,
        reason: '$wo: Kunde $i ${soll ? 'kann den Becher bezahlen – er leuchtet' : 'kann nicht bezahlen – er ist gedämpft'}.',
      );
      if (soll) leuchtend++;
    }
    expect(
      leuchtend,
      limoKunden(),
      reason: '$wo: Zum niedrigsten Preis können alle Kunden bezahlen – alle leuchten.',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      satz.toLowerCase(),
      contains('becher'),
      reason: '$wo: Kosmo fragt nach dem Preis eines Bechers („$satz“).',
    );
    return satz;
  }

  /// Das Kind tippt Plus (oder Minus) am Preis: Der Preis wandert um den
  /// Schritt der Stufe, Kosmo nennt den Preis und die Zahl der Kunden, die
  /// ihn bezahlen können – so viele leuchten (einen neuen Satz). Liefert den
  /// neuen Preis (Cent).
  Future<int> limoPreisAendern({
    required LimoStufeWerte stufe,
    required bool plus,
    required String wo,
  }) async {
    final zuvor = gesprochen.length;
    final preisDavor = limoBecherPreis();
    final knopf = plus ? 'limo_preis_plus' : 'limo_preis_minus';
    expect(limoKnopfAktiv(knopf), isTrue, reason: '$wo: „$knopf“ ist frei.');
    await tippen(knopf);
    final preis = limoBecherPreis();
    expect(
      preis,
      preisDavor + (plus ? stufe.preisSchrittCent : -stufe.preisSchrittCent),
      reason: '$wo: Der Becherpreis ist um ${MuenzReihe.kurz(stufe.preisSchrittCent)} ${plus ? 'gestiegen' : 'gesunken'}.',
    );
    var zahlend = 0;
    for (var i = 0; i < limoKunden(); i++) {
      final soll = limoKundeGeld(i) >= preis;
      expect(
        limoKundeLeuchtet(i),
        soll,
        reason: '$wo: Kunde $i ${soll ? 'kann ${MuenzReihe.kurz(preis)} bezahlen – er leuchtet' : 'kann nicht bezahlen – gedämpft'}.',
      );
      if (soll) zahlend++;
    }
    pruefeKosmoSpricht(zuvor, wo: wo);
    expect(
      zuletztGesprochen(),
      KosmoTexte.limonadePreisGewaehlt(preis, zahlend),
      reason: '$wo: Kosmo nennt den neuen Preis und die Zahl der Kunden, die ihn bezahlen.',
    );
    return preis;
  }

  /// Das Kind tippt „Verkaufen!“: Der Verkauf beginnt – Kosmo erklärt (einen
  /// neuen Satz), kein Knopf steht da, der erste Kunde ist an der Reihe
  /// (allein tippbar, Tipphand über ihm), die anderen warten.
  Future<String> limoWeiterVerkaufen({required String wo}) async {
    final zuvor = gesprochen.length;
    expect(limoKnopfLabel('limo_weiter_verkaufen'), 'Verkaufen!', reason: '$wo: „Verkaufen!“ steht da.');
    await tippen('limo_weiter_verkaufen');
    expect(sichtbar('limo_knoepfe'), isTrue, reason: '$wo: Die Knopf-Zeile steht (leer).');
    for (final schluessel in const ['limo_los', 'limo_weiter_preis', 'limo_weiter_verkaufen', 'limo_nochmal']) {
      expect(sichtbar(schluessel), isFalse, reason: '$wo: Kein Knopf „$schluessel“ – das Kind bedient die Kunden.');
    }
    expect(limoSchritt(), 2, reason: '$wo: Der Fortschritt steht beim Kunden (Verkaufen).');
    expect(limoKundeTippbar(0), isTrue, reason: '$wo: Der erste Kunde ist an der Reihe.');
    for (var i = 1; i < limoKunden(); i++) {
      expect(limoKundeTippbar(i), isFalse, reason: '$wo: Kunde $i wartet – einer nach dem anderen.');
      expect(
        find.byKey(Key('limo_kunde_fläche_$i')).hitTestable(),
        findsNothing,
        reason: '$wo: Der wartende Kunde $i lässt sich nicht antippen.',
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('limo_kunde_0')),
        matching: find.byWidgetPredicate((w) => w is SymbolBild && w.symbol == Symbol.tippen),
      ),
      findsOneWidget,
      reason: '$wo: Über dem Kunden an der Reihe steht die Tipphand.',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      satz.toLowerCase(),
      contains('kunden'),
      reason: '$wo: Kosmo sagt, dass das Kind die Kunden antippt („$satz“).',
    );
    return satz;
  }

  /// Das Kind bedient den Kunden [i]: Er ist an der Reihe (tippbar, ≥ 48 dp),
  /// nach dem Tipp zeigt sein Symbol den Ausgang [ausgang]; kauft er, sind
  /// die Münzen in der Kasse ([einnahmenDanach]), ein Becher weniger voll,
  /// Kosmo nennt die Kasse; geht er ohne, bleibt die Kasse, Kosmo sagt warum
  /// (einen neuen Satz). Der nächste Kunde ist an der Reihe – außer die
  /// Runde ist zu Ende ([letzter]): Dann steht die Ergebnis-Karte oder die
  /// Belohnung, und Kosmo sagt den Ergebnis-Satz.
  Future<void> limoKundeBedienen(
    int i, {
    required LimoAusgang ausgang,
    required int einnahmenDanach,
    required int preisCent,
    required bool letzter,
    required String wo,
  }) async {
    final flaeche = find.byKey(Key('limo_kunde_fläche_$i'));
    expect(flaeche, findsOneWidget, reason: '$wo: Kunde $i steht auf dem Bildschirm.');
    expect(limoKundeTippbar(i), isTrue, reason: '$wo: Kunde $i ist an der Reihe.');
    expect(flaeche.hitTestable(), findsOneWidget, reason: '$wo: Kunde $i ist treffbar.');
    expect(
      tester.getSize(flaeche).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Tippfläche von Kunde $i ist ≥ 48 dp.',
    );
    final zuvor = gesprochen.length;
    final becherDavor = limoBecherVoll();
    final einnahmenDavor = limoEinnahmen();
    final geld = limoKundeGeld(i);
    await tester.tap(flaeche);
    await _nachKunde(
      i,
      ausgang: ausgang,
      einnahmenDanach: einnahmenDanach,
      preisCent: preisCent,
      letzter: letzter,
      geld: geld,
      becherDavor: becherDavor,
      einnahmenDavor: einnahmenDavor,
      zuvor: zuvor,
      wo: wo,
    );
  }

  // Hilfsfunktion: wartet nach dem Tipp und prüft den Ausgang.
  Future<void> _nachKunde(
    int i, {
    required LimoAusgang ausgang,
    required int einnahmenDanach,
    required int preisCent,
    required bool letzter,
    required int geld,
    required int becherDavor,
    required int einnahmenDavor,
    required int zuvor,
    required String wo,
  }) async {
    await tester.pumpAndSettle();
    expect(
      limoKundeAusgang(i),
      ausgang,
      reason: '$wo: Kunde $i ist gegangen – ${ausgang.name} als Symbol über ihm.',
    );
    expect(limoKundeTippbar(i), isFalse, reason: '$wo: Kunde $i ist bedient – nicht mehr antippbar.');
    expect(limoKundeGeld(i), geld, reason: '$wo: Das Geld des Kunden $i steht weiter da.');
    switch (ausgang) {
      case LimoAusgang.kauft:
        expect(
          limoEinnahmen(),
          einnahmenDanach,
          reason: '$wo: Die Kasse zählt ${MuenzReihe.kurz(einnahmenDanach)} – der Becherpreis ist dazugekommen.',
        );
        expect(
          limoEinnahmen() - einnahmenDavor,
          preisCent,
          reason: '$wo: Der Kunde hat den Becherpreis (${MuenzReihe.kurz(preisCent)}) in die Kasse gelegt.',
        );
        expect(
          limoBecherVoll(),
          becherDavor - 1,
          reason: '$wo: Ein Becher weniger im Vorrat – der Kunde hat einen bekommen.',
        );
        break;
      case LimoAusgang.zuTeuer:
      case LimoAusgang.ausverkauft:
        expect(limoEinnahmen(), einnahmenDavor, reason: '$wo: Die Kasse ist unverändert – der Kunde ging ohne.');
        expect(limoBecherVoll(), becherDavor, reason: '$wo: Der Vorrat ist unverändert.');
    }
    if (letzter) return;
    expect(sichtbar('limo_ergebnis'), isFalse, reason: '$wo: Während des Verkaufs steht keine Ergebnis-Karte.');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Noch keine Belohnung – Kunden warten.');
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    switch (ausgang) {
      case LimoAusgang.kauft:
        expect(satz, KosmoTexte.limonadeKauft(einnahmenDanach), reason: '$wo: Kosmo meldet den Kauf und die Kasse.');
      case LimoAusgang.zuTeuer:
        expect(satz, KosmoTexte.limonadeZuTeuer, reason: '$wo: Kosmo sagt ohne Vorwurf, dass der Kunde zu wenig Geld hatte.');
      case LimoAusgang.ausverkauft:
        expect(satz, KosmoTexte.limonadeAusverkauft, reason: '$wo: Kosmo sagt, dass die Krüge leer sind.');
    }
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    expect(limoKundeTippbar(i + 1), isTrue, reason: '$wo: Kunde ${i + 1} ist jetzt an der Reihe.');
    for (var j = 0; j < limoKunden(); j++) {
      if (j == i + 1) continue;
      expect(limoKundeTippbar(j), isFalse, reason: '$wo: Kunde $j lässt sich nicht antippen.');
    }
  }

  /// Prüft den Verlust am Ende der Runde: Die Ergebnis-Karte zeigt den roten
  /// Pfeil („verlust“), Ausgaben, Einnahmen und Betrag als Münz-Reihen;
  /// Kosmo sagt den Verlust (gesprochen wie in der Blase, ohne Vorwurf);
  /// „Nochmal“ steht mit Symbol; keine Belohnung; kein Kunde antippbar.
  void pruefeLimoVerlust({
    required LimoStufeWerte stufe,
    required int ausgabenCent,
    required int einnahmenCent,
    required String wo,
  }) {
    final verlust = ausgabenCent - einnahmenCent;
    expect(verlust, greaterThan(0), reason: '$wo: Die Krüge haben mehr gekostet als die Kunden bezahlt haben.');
    pruefeLimoErgebnis(
      stufe,
      bild: 'verlust',
      ausgabenCent: ausgabenCent,
      einnahmenCent: einnahmenCent,
      betragCent: verlust,
      wo: '$wo (Verlust)',
    );
    // Ohne Lesen: mehr Münzen am Krug (Ausgaben) als in der Kasse → Verlust.
    expect(
      limoErgebnisAusgaben(),
      greaterThan(limoErgebnisEinnahmen()),
      reason: '$wo: Am Krug liegen mehr Münzen als in der Kasse – der Verlust ist an den Münzen zu sehen.',
    );
    expect(
      zuletztGesprochen(),
      KosmoTexte.limonadeVerlust(verlust),
      reason: '$wo: Kosmo sagt den Verlust – ohne Vorwurf.',
    );
    expect(
      blasenText(),
      zuletztGesprochen(),
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
    );
    expect(
      sprache.hatGesprochen(zuletztGesprochen()),
      isTrue,
      reason: '$wo: Der Verlust-Satz ist an die Sprachausgabe gegangen.',
    );
    expect(
      hinweisIstSauber(zuletztGesprochen()),
      isTrue,
      reason: '$wo: Kosmos Verlust-Satz ist kindgerecht („${zuletztGesprochen()}“).',
    );
    expect(
      limoKnopfLabel('limo_nochmal'),
      'Nochmal',
      reason: '$wo: „Nochmal“ steht da – nach einem Verlust gibt es eine neue Chance.',
    );
    expect(
      symboleAuf('limo_nochmal'),
      {'nochmal'},
      reason: '$wo: „Nochmal“ trägt das Kreispfeil-Symbol – ohne Lesen erkennbar.',
    );
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung – die Runde ist nicht geschafft.');
    expect(sichtbar('limo_los'), isFalse, reason: '$wo: Kein „Los!“.');
    expect(limoSchritt(), 2, reason: '$wo: Der Fortschritt steht weiter beim Kunden – die Runde endete im Verkauf.');
    for (var j = 0; j < limoKunden(); j++) {
      expect(limoKundeTippbar(j), isFalse, reason: '$wo: Nach dem Verlust lässt sich kein Kunde mehr antippen.');
    }
    pruefeBlaseVollstaendig(wo);
  }

  /// „Nochmal“ nach dem Verlust: Der Knopf ist weg, die Runde steht wieder
  /// im Intro – „Los!“, ein Krug, vier volle Becher, Startkapital im
  /// Beutel, Kasse leer, kein Ausgang an den Kunden – und **dieselbe
  /// Schlange** wie zuvor ([geldDavor] je Kunde): Das Kind kann seinen Plan
  /// ändern. Kosmo sagt den Neustart.
  Future<void> limoNochmalTippen({
    required LimoStufeWerte stufe,
    required List<int> geldDavor,
    required String wo,
  }) async {
    final zuvor = gesprochen.length;
    await tippen('limo_nochmal');
    expect(sichtbar('limo_nochmal'), isFalse, reason: '$wo: „Nochmal“ ist weg.');
    expect(sichtbar('limo_ergebnis'), isFalse, reason: '$wo: Die Ergebnis-Karte ist weg.');
    expect(limoKnopfLabel('limo_los'), 'Los!', reason: '$wo: „Los!“ steht wieder da – eine neue Runde.');
    expect(limoKruege(), 1, reason: '$wo: Ein Krug – alles auf Anfang.');
    expect(limoBecherVoll(), 4, reason: '$wo: Vier volle Becher – alles auf Anfang.');
    expect(limoRestgeld(), stufe.startCent - stufe.krugCent, reason: '$wo: Das Startkapital ist zurück im Beutel (minus der erste Krug).');
    expect(limoEinnahmen(), 0, reason: '$wo: Die Kasse ist leer.');
    expect(limoSchritt(), 0, reason: '$wo: Der Fortschritt steht wieder am Anfang.');
    expect(limoKunden(), geldDavor.length, reason: '$wo: Dieselbe Zahl Kunden wie zuvor.');
    for (var i = 0; i < geldDavor.length; i++) {
      expect(
        limoKundeGeld(i),
        geldDavor[i],
        reason: '$wo: Kunde $i hat dasselbe Geld wie in der Runde davor – dieselbe Schlange, das Kind kann den Plan ändern.',
      );
      expect(limoKundeAusgang(i), isNull, reason: '$wo: Kunde $i ist wieder unbedient.');
      expect(limoKundeTippbar(i), isFalse, reason: '$wo: Im Intro lässt sich Kunde $i nicht antippen.');
    }
    pruefeKosmoSpricht(zuvor, wo: wo);
    expect(
      zuletztGesprochen(),
      KosmoTexte.limonadeNochmal,
      reason: '$wo: Kosmo ruft zum neuen Versuch.',
    );
  }

  /// „Nochmal“ in der Belohnung: eine neue Runde im Intro – „Los!“, ein
  /// Krug, Startkapital, Kasse leer – mit einer neuen Schlange; Kosmo sagt
  /// den Neustart.
  Future<void> limoBelohnungNochmal({required LimoStufeWerte stufe, required String wo}) async {
    final zuvor = gesprochen.length;
    await tippen('belohnung_nochmal_button');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: „Nochmal“ schließt die Belohnung.');
    expect(limoKnopfLabel('limo_los'), 'Los!', reason: '$wo: „Los!“ steht da – eine neue Runde.');
    expect(limoKruege(), 1, reason: '$wo: Ein Krug – alles auf Anfang.');
    expect(limoRestgeld(), stufe.startCent - stufe.krugCent, reason: '$wo: Das Startkapital ist zurück im Beutel (minus der erste Krug).');
    expect(limoEinnahmen(), 0, reason: '$wo: Die Kasse ist leer.');
    for (var i = 0; i < limoKunden(); i++) {
      expect(limoKundeAusgang(i), isNull, reason: '$wo: Kunde $i ist unbedient.');
    }
    pruefeKosmoSpricht(zuvor, wo: wo);
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Fleißstern steht, die Limonadenstand-Kachel Häkchen und [sterne] Sterne
  /// trägt, das HUD die Sterne zählt ([weitereSterne] früherer Erfolge dieser
  /// Sitzung) und der Fortschritt in der Datei auf dem Gerät steht; die
  /// Zinsinsel bleibt gesperrt, solange [zinsinselFrei] `false` ist.
  Future<void> limoWeiterZurKachel({
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_limonadenstand')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt den Limonadenstand.',
    );
    expect(
      find.text('Fleißstern'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Fleißstern.',
    );
    await levelFeierWegWennDa();
    expect(
      hakenDerKachel('limonadenstand'),
      isTrue,
      reason: '$wo: Die Kachel „Limonadenstand“ trägt das Häkchen (Ort geschafft).',
    );
    expect(
      sterneDerKachel('limonadenstand'),
      sterne,
      reason: '$wo: Die Limonadenstand-Kachel zeigt $sterne Sterne.',
    );
    expect(
      hudSterne(),
      hudSterneDavor + sterne + weitereSterne,
      reason:
          '$wo: Das HUD zählt die $sterne neuen Sterne'
          '${weitereSterne > 0 ? ' und die $weitereSterne vom ersten Erfolg' : ''}.',
    );
    await warteAufDatei(
      (d) =>
          dateiLimo()?['geschafft'] == true && dateiLimo()?['sterne'] == sterne,
      'Der geschaffte Fortschritt des Limonadenstands',
    );
    expect(
      dateiLimo(),
      {'geschafft': true, 'sterne': sterne},
      reason: '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    expect(
      schlossAn(6),
      findsOneWidget,
      reason: '$wo: Die Zinsinsel bleibt gesperrt – der Fleißstern ist noch nicht abgeschlossen.',
    );
    pruefeLimoLayout('$wo (Fleißstern nach dem Spiel)');
  }
}
