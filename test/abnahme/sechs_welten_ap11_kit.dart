import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart' show MuenzRaketeApp;
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/ui/widgets/uhr_anzeige.dart';

import 'ui_kit.dart' show loeseBilderAuf, sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart';
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP11 (Issue „Sechs neue Welten mit 18
/// Minispielen“): Mehr Arbeit, mehr Lohn, einfache Uhr – die Fleiß-Uhr auf
/// dem Fleißstern.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]), betreten den Fleißstern wie in AP10
/// ([SechsWeltenAp10Schritte.fleissSternBetreten]) und öffnen den Ort über
/// seine Kachel ([SechsWeltenAp11Schritte.uhrOeffnen]). Alles, was das Kind
/// entscheidet, lesen die Tests vom Bildschirm – nicht aus dem Spielzustand:
///
/// - [uhrWerteJeStufe]: Zeitdruck und Lohn je Altersstufe aus Tabelle 1 der
///   Spezifikation (Spalten 1–3 auf die drei Altersstufen der App) –
///   Zeitlimit der Runde, Zahl der Aufgaben, Lohn je Aufgabe –, dazu die
///   Stücke, in denen das Kind den Lohn sieht.
/// - [SechsWeltenAp11Schritte.uhrLimit] / [SechsWeltenAp11Schritte.uhrVergangen]:
///   die einfache Uhr im Topf (Limit und vergangene Sekunden der Anzeige),
///   [SechsWeltenAp11Schritte.uhrBogen]: Füllstand des Kreisbogens (0–1),
///   [SechsWeltenAp11Schritte.uhrZiffer]: die Sekunden-Ziffer (ab Stufe 3).
/// - [SechsWeltenAp11Schritte.uhrLohnStuecke] /
///   [SechsWeltenAp11Schritte.uhrLohnCent]: die Münzsumme im Topf;
///   [SechsWeltenAp11Schritte.kartenLohn]: der Lohn auf einer Aufgabenkarte.
/// - [SechsWeltenAp11Schritte.karteTippbar] /
///   [SechsWeltenAp11Schritte.karteHaken] / [SechsWeltenAp11Schritte.karteRing]:
///   der Zustand einer Aufgabenkarte (wählbar, erledigt, in Arbeit).
/// - [SechsWeltenAp11Schritte.aufgabeStarten]: eine Karte antippen – der Ring
///   der Arbeit erscheint, die anderen Karten warten, die Uhr läuft weiter;
///   [SechsWeltenAp11Schritte.aufgabeAbschliessen]: die Arbeit endet – Haken,
///   Münze im Topf, Kosmo nennt den Lohn.
/// - [SechsWeltenAp11Schritte.uhrAblaufenLassen]: die Uhr läuft voll – Kosmo
///   bietet „Nochmal“ an; [SechsWeltenAp11Schritte.uhrNochmalTippen].
/// - [SechsWeltenAp11Schritte.pruefeUhrOhneLesen]: keine Tastatur, jeder Knopf
///   trägt ein Bild, die Aufgaben sind Bilder, der Lohn sind Münzen, die Zeit
///   ist ein Kreisbogen (bis Stufe 2 ohne Ziffer); kein Rechenausdruck.
/// - [SechsWeltenAp11Schritte.pruefeUhrLayout]: Touch-Ziele ≥ 48 dp, treffbar,
///   nichts überlappt – abgeschaltete Flächen (unter einem `IgnorePointer`:
///   Karten im Intro, erledigte Karten, wartende Karten während einer Arbeit,
///   Karten nach der vollen Uhr) sind keine Touch-Ziele und müssen nur
///   untreffbar sein.

/// Die Werte der Fleiß-Uhr je Altersstufe aus Tabelle 1 der Spezifikation
/// (Zeile „Mehr Arbeit, einfache Uhr“, Spalten 1–3 auf die drei Altersstufen
/// der App: 6–7, 8–9, 10 Jahre): „3 Aufgaben in 90 s, Lohn 3 €“ /
/// „4 Aufgaben in 80 s, 4 €“ / „5 Aufgaben in 70 s, 6 €“. Der Lohn der Zeile
/// ist der Lohn der ganzen Runde – er steht hier je Aufgabe, in Reihenfolge
/// der Karten (gleiche Teile, den Rest die letzte Karte).
typedef UhrStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Zeitlimit der Runde in Sekunden (Zeitdruck): 90 / 80 / 70.
  int zeitLimitSekunden,

  /// Zahl der Aufgaben (Karten): 3 / 4 / 5.
  int aufgaben,

  /// Lohn je Aufgabe (Cent), in Reihenfolge der Karten – die Summe ist der
  /// Lohn der Tabelle (3 / 4 / 6 €).
  List<int> lohnCentJeAufgabe,

  /// Die Stücke, in denen das Kind den Lohn sieht: bis Stufe 2 zählbare
  /// 1-€-Stücke ohne Ziffer (Tabelle 1, Begründung: „gezählt, nicht
  /// gerechnet“), ab Stufe 3 die Standard-Stückelung mit der Ziffer daneben
  /// (Spezifikation: „ab Stufe 3 zusätzlich als Ziffern“).
  bool einEuroStuecke,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen und die Sekunden-Ziffer
  /// neben der Uhr; bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<UhrStufeWerte> uhrWerteJeStufe = [
  (
    alter: 7,
    zeitLimitSekunden: 90,
    aufgaben: 3,
    lohnCentJeAufgabe: [100, 100, 100],
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 9,
    zeitLimitSekunden: 80,
    aufgaben: 4,
    lohnCentJeAufgabe: [100, 100, 100, 100],
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 10,
    zeitLimitSekunden: 70,
    aufgaben: 5,
    lohnCentJeAufgabe: [100, 100, 100, 100, 200],
    einEuroStuecke: false,
    mitZiffer: true,
  ),
];

/// Rechenausdruck, der auf dem Bildschirm nichts zu suchen hat: Das Kind
/// tippt Aufgaben an, es rechnet nicht.
final RegExp uhrRechenAusdruck = RegExp(
  r'[×÷=]|\bmal\b|geteilt|plus|minus',
  caseSensitive: false,
);

/// Der Stand vor einem Arbeitstart ([SechsWeltenAp11Schritte.aufgabeStarten]):
/// die vergangene Zeit und die Zahl der Sätze, die Kosmo bisher gesagt hat –
/// die Arbeit kostet Zeit (die Uhr läuft weiter) und bringt Kosmo hinterher
/// zum Sprechen.
typedef ArbeitGestartet = ({int vergangenDavor, int sprecherDavor});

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

/// Die Schritte und Lesungen der AP11-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp11Schritte on Ap5Lauf {
  /// Der Eintrag der Fleiß-Uhr in der Datei auf dem „Gerät“ (`null`, solange
  /// der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiUhr() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.fleissStern.name];
    if (eintraege is! Map) return null;
    final uhr = eintraege['fleissUhr'];
    return uhr is Map ? Map<String, Object?>.from(uhr) : null;
  }

  /// Öffnet die Fleiß-Uhr wie ein Kind über ihre Kachel: Die Kachel steht
  /// ohne Schloss (offen – seit AP11 spielbar) und ist treffbar; ein Tipp
  /// öffnet den Screen `ort_screen_fleissUhr`.
  Future<void> uhrOeffnen({required String wo}) async {
    final kachel = ortKachel('fleissUhr');
    expect(kachel, findsOneWidget, reason: '$wo: Die Kachel „Fleiß-Uhr“ steht auf dem Bildschirm.');
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason: '$wo: Die Kachel „Fleiß-Uhr“ trägt kein Schloss – das Spiel ist offen.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kachel „Fleiß-Uhr“ ist treffbar.',
    );
    expect(
      tester.getSize(kachel).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Kachel „Fleiß-Uhr“ ist ein Touch-Ziel ≥ 48 dp.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_fleissUhr')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Kachel öffnet die Fleiß-Uhr.',
    );
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/`, ohne auf ruhige
  /// Animationen zu warten – für einen Moment, der nur während einer
  /// Animation steht (der Ring der laufenden Arbeit): [Ap5Lauf.fotografieren]
  /// würde die zwei Sekunden Arbeit vorwarfelos ablaufen lassen. Nur die
  /// Bilder werden aufgelöst (im echten Event-Loop, ohne simulierte Zeit).
  /// Kein Prüfkriterium, darf keinen Test scheitern lassen.
  Future<void> fotografierenLaufend(String name) async {
    try {
      await loeseBilderAuf(tester);
      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } catch (e) {
      debugPrint('Bildschirmfoto $name konnte nicht erstellt werden: $e');
    }
  }

  // -------------------------------------------------------------------------
  // Lesungen: Uhr, Lohn, Karten, Fortschritt, Knöpfe
  // -------------------------------------------------------------------------

  /// Die einfache Uhr im Topf, wie sie auf dem Bildschirm steht (das Widget
  /// der Anzeige: Limit und vergangene Sekunden; der Schlüssel `uhr_anzeige`
  /// sitzt auf ihrem Ring).
  UhrAnzeige uhrAnzeige() => tester.widget<UhrAnzeige>(find.byType(UhrAnzeige));

  /// Das Zeitlimit der Runde (Sekunden), das die Uhr zeigt.
  int uhrLimit() => uhrAnzeige().limit.inSeconds;

  /// Die vergangenen Sekunden, die die Uhr zeigt.
  int uhrVergangen() => uhrAnzeige().vergangene;

  /// Der Füllstand des Kreisbogens (0 – leer, 1 – voll), wie das Kind ihn sieht.
  double uhrBogen() => tester
      .widget<CircularProgressIndicator>(find.byKey(UhrAnzeige.bogenSchluessel))
      .value!;

  /// Die Sekunden-Ziffer neben der Uhr (`null`, wenn keine steht).
  String? uhrZiffer() {
    final ziffer = find.byKey(UhrAnzeige.zifferSchluessel);
    return ziffer.evaluate().isEmpty
        ? null
        : tester.widget<Text>(ziffer).data;
  }

  /// Die Münzen im Topf (`uhr_lohn`) in Reihenfolge (Cent).
  List<int> uhrLohnStuecke() => stueckeIn(find.byKey(const Key('uhr_lohn')));

  /// Der Lohn im Topf als Münzsumme (Cent) – so, wie das Kind ihn zählt.
  int uhrLohnCent() => uhrLohnStuecke().fold(0, (summe, cent) => summe + cent);

  /// Die Ziffer neben den Münzen des Lohns (`null`, wenn keine steht).
  String? uhrLohnZiffer() => zifferIn(find.byKey(const Key('uhr_lohn')));

  /// Zeigt der Topf den Platzhalter „noch nichts“ (leerer Stern)?
  bool uhrLohnLeer() => find
      .descendant(
        of: find.byKey(const Key('uhr_lohn')),
        matching: find.byKey(const Key('muenz_reihe_leer')),
      )
      .evaluate()
      .isNotEmpty;

  /// Die Stücke einer Münz-Reihe in [bereich] (Cent, in Reihenfolge).
  List<int> stueckeIn(Finder bereich) {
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

  /// Die Münzen auf der Aufgabenkarte [i] (`uhr_karte_lohn_$i`, Cent).
  List<int> kartenLohn(int i) => stueckeIn(find.byKey(Key('uhr_karte_lohn_$i')));

  /// Die Asset-Bilder auf der Aufgabenkarte [i] (`uhr_karte_bild_$i`).
  Set<String> karteBild(int i) => assetNamenIn(find.byKey(Key('uhr_karte_bild_$i')));

  /// Zahl der Aufgabenkarten, die gerade stehen (`uhr_karte_$i`).
  int kartenZahl() {
    var n = 0;
    while (sichtbar('uhr_karte_$n')) {
      n++;
    }
    return n;
  }

  /// Lässt sich die Karte [i] gerade antippen (im Spiel, als nächste), oder
  /// steht sie nur da (Intro, erledigt, während einer anderen Arbeit, nach
  /// der vollen Uhr)?
  bool karteTippbar(int i) =>
      tester.widget(find.byKey(Key('uhr_karte_fläche_$i'))) is GestureDetector;

  /// Trägt die Karte [i] den Haken (Aufgabe erledigt)?
  bool karteHaken(int i) => sichtbar('uhr_karte_haken_$i');

  /// Zeigt die Karte [i] den Ring der laufenden Arbeit?
  bool karteRing(int i) => sichtbar('uhr_karte_aktion_$i');

  /// Wie sichtbar die Karte [i] gerade auf den Bildschirm kommt (1 – voll,
  /// darunter gedämpft: erledigt oder wartend während einer anderen Arbeit).
  double karteDeckkraft(int i) => tester
      .widget<Opacity>(
        find
            .descendant(
              of: find.byKey(Key('uhr_karte_fläche_$i')),
              matching: find.byType(Opacity),
            )
            .first,
      )
      .opacity;

  /// Das Symbol im Fortschritts-Chip für die Aufgabe [i]: Haken (erledigt),
  /// Tipphand (läuft) oder leerer Stern.
  Symbol fortschrittSymbol(int i) =>
      tester.widget<SymbolBild>(find.byKey(Key('uhr_fortschritt_$i'))).symbol;

  /// Zahl der Haken im Fortschritts-Chip (erledigte Aufgaben).
  int fortschrittHaken() {
    var n = 0;
    for (var i = 0; sichtbar('uhr_fortschritt_$i'); i++) {
      if (fortschrittSymbol(i) == Symbol.haken) n++;
    }
    return n;
  }

  /// Das Wort am Knopf mit dem Schlüssel [schluessel] (`null`, wenn keiner steht).
  String? uhrKnopfLabel(String schluessel) {
    final knopf = find.byKey(Key(schluessel));
    if (knopf.evaluate().isEmpty) return null;
    return tester.widget<PrimaryCtaButton>(knopf).label;
  }

  // -------------------------------------------------------------------------
  // Prüfungen: Intro, Lohn, ohne Lesen, Layout
  // -------------------------------------------------------------------------

  /// Prüft den Lohn im Topf gegen die Werte der Stufe: Die Münzsumme ist
  /// [cent]; bis Stufe 2 zählbare 1-€-Stücke ohne Ziffer, ab Stufe 3 die
  /// Ziffer des Betrags daneben; der leere Topf zeigt den Platzhalter.
  void pruefeUhrLohn(UhrStufeWerte stufe, int cent, {required String wo}) {
    final stuecke = uhrLohnStuecke();
    expect(
      stuecke.fold(0, (summe, c) => summe + c),
      cent,
      reason: '$wo: Im Topf liegen ${MuenzReihe.kurz(cent)} (gelesen: $stuecke).',
    );
    if (cent == 0) {
      expect(
        uhrLohnLeer(),
        isTrue,
        reason: '$wo: Der leere Topf zeigt den Platzhalter „noch nichts“ – ohne Text.',
      );
    }
    if (stufe.einEuroStuecke) {
      expect(
        stuecke.every((c) => c == 100),
        isTrue,
        reason:
            '$wo: Der Lohn besteht aus 1-€-Stücken – das Kind zählt sie '
            '(Tabelle 1: bis Stufe 2 ganze Euro; gelesen: $stuecke).',
      );
      expect(uhrLohnZiffer(), isNull, reason: '$wo: Bis Stufe 2 steht keine Ziffer daneben.');
    } else if (cent > 0) {
      expect(
        uhrLohnZiffer(),
        MuenzReihe.kurz(cent),
        reason:
            '$wo: Ab Stufe 3 steht die Ziffer „${MuenzReihe.kurz(cent)}“ neben '
            'den Münzen (gelesen: ${uhrLohnZiffer()}).',
      );
    }
  }

  /// Prüft das Intro der Fleiß-Uhr mit den Werten der Stufe: Der Screen
  /// steht, Kosmo erklärt den Ort per Sprachausgabe (gesprochen wie in der
  /// Blase: mehr Arbeit, mehr Lohn, die Uhr läuft – kindgerecht), so viele
  /// Aufgabenkarten wie die Stufe verlangt, jede mit ihrem Bild und ihrem
  /// Lohn als Münzen (paarweise verschiedene Bilder), keine wählbar, kein
  /// Haken, der Fortschritt leer, der Topf leer, die Uhr auf null (leerer
  /// Bogen; ab Stufe 3 die Sekunden-Ziffer „0“, bis Stufe 2 keine), das
  /// Zeitlimit der Stufe an der Uhr, „Los!“ mit Symbol, kein „Nochmal“,
  /// keine Belohnung.
  String pruefeIntro(UhrStufeWerte stufe, {required String wo}) {
    expect(
      sichtbar('ort_screen_fleissUhr'),
      isTrue,
      reason: '$wo: Die Fleiß-Uhr steht auf dem Bildschirm.',
    );
    expect(uhrKnopfLabel('uhr_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    expect(
      symboleAuf('uhr_los'),
      {'pfeilRechtsAktion'},
      reason: '$wo: „Los!“ trägt den Pfeil – ohne Lesen als Start-Knopf erkennbar.',
    );
    expect(sichtbar('uhr_nochmal'), isFalse, reason: '$wo: Kein „Nochmal“.');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung.');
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
      contains('lohn'),
      reason: '$wo: Kosmo sagt, dass Arbeit Lohn bringt („$satz“).',
    );
    expect(
      klein,
      anyOf(contains('uhr'), contains('zeit')),
      reason: '$wo: Kosmo sagt, dass die Zeit weiterläuft („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    pruefeBlaseVollstaendig(wo);
    pruefeKarten(stufe, wo: wo);
    for (var i = 0; i < stufe.aufgaben; i++) {
      expect(
        karteTippbar(i),
        isFalse,
        reason: '$wo: Im Intro lässt sich die Karte $i nicht antippen.',
      );
      expect(karteHaken(i), isFalse, reason: '$wo: Die Karte $i trägt noch keinen Haken.');
      expect(
        fortschrittSymbol(i),
        Symbol.sternLeer,
        reason: '$wo: Der Fortschritt zeigt für Aufgabe $i einen leeren Stern.',
      );
    }
    expect(fortschrittHaken(), 0, reason: '$wo: Noch ist keine Aufgabe erledigt.');
    pruefeUhrLohn(stufe, 0, wo: wo);
    expect(
      uhrLimit(),
      stufe.zeitLimitSekunden,
      reason:
          '$wo: Die Uhr zeigt das Zeitlimit von ${stufe.zeitLimitSekunden} s – '
          'der Zeitdruck nach Alter (Tabelle 1, ${stufe.alter} Jahre).',
    );
    expect(uhrVergangen(), 0, reason: '$wo: Die Uhr steht auf null – noch nichts vergangen.');
    expect(uhrBogen(), 0.0, reason: '$wo: Der Kreisbogen ist leer.');
    expect(
      uhrZiffer(),
      stufe.mitZiffer ? '0' : null,
      reason:
          '$wo: ${stufe.mitZiffer ? 'Ab Stufe 3 steht die Sekunden-Ziffer „0“ neben der Uhr' : 'Bis Stufe 2 steht keine Ziffer neben der Uhr'}.',
    );
    return satz;
  }

  /// Prüft die Aufgabenkarten gegen die Werte der Stufe: So viele Karten wie
  /// Aufgaben (Tabelle 1), jede mit einem Bild (paarweise verschiedene – ohne
  /// Lesen zu unterscheiden) und ihrem Lohn als Münzen; bis Stufe 2 zählbare
  /// 1-€-Stücke ohne Ziffer, ab Stufe 3 die Ziffer daneben; die Summe der
  /// Karten-Löhne ist der Lohn der Tabelle.
  void pruefeKarten(UhrStufeWerte stufe, {required String wo}) {
    expect(
      kartenZahl(),
      stufe.aufgaben,
      reason:
          '$wo: ${stufe.aufgaben} Aufgabenkarten (Tabelle 1, ${stufe.alter} Jahre).',
    );
    expect(
      find.byKey(Key('uhr_karte_${stufe.aufgaben}')),
      findsNothing,
      reason: '$wo: Keine vierte/fünfte/sechste Karte – Tabelle 1, ${stufe.alter} Jahre.',
    );
    final bilder = <String, Set<String>>{};
    var summe = 0;
    for (var i = 0; i < stufe.aufgaben; i++) {
      final lohn = kartenLohn(i);
      bilder['$i'] = karteBild(i);
      summe += lohn.fold(0, (s, c) => s + c);
      expect(
        lohn.fold(0, (s, c) => s + c),
        stufe.lohnCentJeAufgabe[i],
        reason:
            '$wo: Die Karte $i zeigt ihren Lohn ${MuenzReihe.kurz(stufe.lohnCentJeAufgabe[i])} '
            'als Münzen (gelesen: $lohn).',
      );
      expect(
        bilder['$i'],
        isNotEmpty,
        reason: '$wo: Die Karte $i trägt ein Bild – die Aufgabe ist ohne Lesen zu erkennen.',
      );
      if (stufe.einEuroStuecke) {
        expect(
          lohn,
          everyElement(100),
          reason: '$wo: Der Lohn der Karte $i sind zählbare 1-€-Stücke (gelesen: $lohn).',
        );
        expect(
          zifferIn(find.byKey(Key('uhr_karte_lohn_$i'))),
          isNull,
          reason: '$wo: Bis Stufe 2 steht auf der Karte $i keine Ziffer.',
        );
      } else {
        expect(
          zifferIn(find.byKey(Key('uhr_karte_lohn_$i'))),
          MuenzReihe.kurz(stufe.lohnCentJeAufgabe[i]),
          reason: '$wo: Ab Stufe 3 steht der Lohn der Karte $i als Ziffer daneben.',
        );
      }
    }
    for (final a in bilder.keys) {
      for (final b in bilder.keys) {
        if (a == b) continue;
        expect(
          bilder[a]!.intersection(bilder[b]!),
          isEmpty,
          reason:
              '$wo: Die Karten $a und $b zeigen verschiedene Bilder – die Aufgaben '
              'sind ohne Lesen unterscheidbar (gelesen: $bilder).',
        );
      }
    }
    expect(
      summe,
      stufe.lohnCentJeAufgabe.fold(0, (s, c) => s + c),
      reason: '$wo: Die Löhne der Karten ergeben zusammen den Lohn der Tabelle.',
    );
  }

  /// Prüft, dass die Fleiß-Uhr ohne Lesen und ohne Rechnen spielbar ist:
  /// keine Tastatur; jeder Knopf, der gerade steht, trägt ein Bild; die
  /// Karten tragen Bilder (paarweise verschiedene); der Lohn steht als Münzen
  /// (oder als Platzhalter) da; die Zeit ist ein Kreisbogen – bis Stufe 2
  /// kommt der Topf ganz ohne Text aus, ab Stufe 3 stehen nur die Ziffern
  /// (Lohn und Sekunden); der Fortschritt zeigt nur Symbole; die Demo kommt
  /// ohne Text aus; auf dem ganzen Bildschirm steht kein Rechenausdruck.
  void pruefeUhrOhneLesen({required UhrStufeWerte stufe, required String wo}) {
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
      'uhr_los',
      'uhr_nochmal',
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
    // Die Karten sind Bilder; steht die Karten-Reihe, sind die Bilder
    // paarweise verschieden.
    final n = kartenZahl();
    final bilder = [for (var i = 0; i < n; i++) karteBild(i)];
    for (var i = 0; i < n; i++) {
      expect(
        bilder[i],
        isNotEmpty,
        reason: '$wo: Die Karte $i ist ein Bild – die Aufgabe ohne Lesen zu erkennen.',
      );
    }
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        expect(
          bilder[i].intersection(bilder[j]),
          isEmpty,
          reason: '$wo: Die Karten $i und $j zeigen verschiedene Bilder (gelesen: $bilder).',
        );
      }
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('uhr_lohn')),
        matching: find.byWidgetPredicate(
          (w) => w is GeldStueckWidget || w.key == const Key('muenz_reihe_leer'),
        ),
      ),
      findsWidgets,
      reason: '$wo: Der Lohn steht als Münzen oder als Platzhalter da – ohne Text.',
    );
    expect(
      find.byKey(UhrAnzeige.schluessel),
      findsOneWidget,
      reason: '$wo: Die einfache Uhr steht als Kreisbogen im Topf.',
    );
    expect(
      assetNamenIn(find.byKey(const Key('uhr_anzeige'))),
      isNotEmpty,
      reason: '$wo: Die Uhr zeigt das Uhr-Bild in der Mitte des Bogens.',
    );
    final texte = find
        .descendant(
          of: find.byKey(const Key('uhr_lohntopf')),
          matching: find.byType(Text),
        )
        .evaluate();
    if (!stufe.mitZiffer) {
      expect(
        texte,
        isEmpty,
        reason: '$wo: Der Topf kommt ohne Text aus – bis Stufe 2 zählt das Kind Münzen und liest den Bogen.',
      );
    } else {
      for (final e in texte) {
        final daten = (e.widget as Text).data ?? '';
        final istZiffer = RegExp(r'^[\d.,\s€]+$').hasMatch(daten);
        expect(
          istZiffer,
          isTrue,
          reason: '$wo: Ab Stufe 3 stehen im Topf nur Ziffern (Lohn, Sekunden) – kein Text („$daten“).',
        );
      }
    }
    for (var i = 0; sichtbar('uhr_fortschritt_$i'); i++) {
      expect(
        fortschrittSymbol(i),
        anyOf(Symbol.sternLeer, Symbol.haken, Symbol.tippen),
        reason: '$wo: Der Fortschritts-Chip zeigt im Fach $i ein Symbol – ohne Text.',
      );
    }
    // Der Fortschritt und die Demo kommen nie mit Text aus; die Karten-Reihe
    // bis Stufe 2 (ab Stufe 3 stehen die Lohn-Ziffern auf den Karten).
    final ohneTextBereiche = stufe.mitZiffer
        ? const ['uhr_fortschritt', 'uhr_demo']
        : const ['uhr_fortschritt', 'uhr_demo', 'uhr_aufgaben'];
    for (final schluessel in ohneTextBereiche) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      expect(
        find.descendant(of: bereich, matching: find.byType(Text)),
        findsNothing,
        reason: '$wo: „$schluessel“ kommt ohne Text aus – nur Bilder und Symbole.',
      );
    }
    if (stufe.mitZiffer) {
      // Ab Stufe 3 tragen die Karten zusätzlich ihre Lohn-Ziffer – aber
      // keinen anderen Text.
      for (final e
          in find
              .descendant(
                of: find.byKey(const Key('uhr_aufgaben')),
                matching: find.byType(Text),
              )
              .evaluate()) {
        final daten = (e.widget as Text).data ?? '';
        expect(
          RegExp(r'^[\d.,\s€]+$').hasMatch(daten),
          isTrue,
          reason: '$wo: Auf den Karten stehen ab Stufe 3 nur Ziffern – kein Text („$daten“).',
        );
      }
    }
    final demo = find.byKey(const Key('uhr_demo'));
    if (demo.evaluate().isNotEmpty) {
      expect(
        find.descendant(
          of: demo,
          matching: find.byWidgetPredicate(
            (w) => w is Image || w is SymbolBild || w is GeldStueckWidget,
          ),
        ),
        findsWidgets,
        reason: '$wo: Die Bild-Demo zeigt Bilder (Gießkanne → Münze, Uhr).',
      );
    }
    for (final e
        in find
            .descendant(
              of: find.byKey(const Key('ort_screen_fleissUhr')),
              matching: find.byType(Text),
            )
            .evaluate()) {
      final text = (e.widget as Text).data ?? '';
      expect(
        uhrRechenAusdruck.hasMatch(text),
        isFalse,
        reason: '$wo: Auf dem Bildschirm steht kein Rechenausdruck („$text“).',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Was unter einem aktiven `IgnorePointer` steht (Karten im Intro,
  /// erledigte Karten, wartende Karten während einer Arbeit, Karten nach der
  /// vollen Uhr), ist abgeschaltet und kein Touch-Ziel – es muss nur
  /// untreffbar sein; alles andere muss vollständig auf dem Bildschirm
  /// liegen, an der Mitte treffbar sein und ≥ 48 dp messen. Überlappung nur
  /// erlaubt, wenn das eine Element im anderen liegt (Vorfahre und Nachfahre)
  /// und vollständig enthalten ist.
  void pruefeUhrLayout(String wo, {Finder? bereich}) {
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
  // Schritte: Los, Aufgabe, Uhr, Nochmal, Belohnung
  // -------------------------------------------------------------------------

  /// Das Kind tippt „Los!“: Die Karten sind wählbar, Kosmo ruft zur ersten
  /// Aufgabe (ein Satz, gesprochen wie in der Blase), „Los!“ ist weg, kein
  /// „Nochmal“, der Topf unverändert, die Uhr noch auf null (der erste Tick
  /// kommt nach einer Sekunde). Liefert Kosmos Satz.
  Future<String> uhrLosTippen({required String wo}) async {
    expect(uhrKnopfLabel('uhr_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    final zuvor = gesprochen.length;
    final lohnDavor = uhrLohnCent();
    await tippen('uhr_los');
    expect(sichtbar('uhr_los'), isFalse, reason: '$wo: „Los!“ ist weg.');
    expect(sichtbar('uhr_nochmal'), isFalse, reason: '$wo: Kein „Nochmal“.');
    expect(uhrLohnCent(), lohnDavor, reason: '$wo: Der Topf ist unverändert.');
    for (var i = 0; i < kartenZahl(); i++) {
      expect(
        karteTippbar(i),
        isTrue,
        reason: '$wo: Die Karte $i lässt sich jetzt antippen.',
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
      anyOf(contains('aufgabe'), contains('tipp')),
      reason: '$wo: Kosmo ruft zur ersten Aufgabe auf („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('uhr'), contains('zeit')),
      reason: '$wo: Kosmo sagt, dass die Uhr läuft („$satz“).',
    );
    return satz;
  }

  /// Lässt die Uhr [sekunden] Sekunden laufen und wartet, bis der Bogen
  /// nachgezogen ist.
  Future<void> zeitVergehenLassen(int sekunden) async {
    for (var s = 0; s < sekunden; s++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
  }

  /// Prüft, was das Kind an der Uhr sieht: Der Bogen steht bei dem Anteil
  /// der vergangenen Zeit ([uhrVergangen] / [uhrLimit]), die Ziffer (ab
  /// Stufe 3) zählt die vergangenen Sekunden – die Uhr zeigt die vergangene
  /// Zeit, ohne Lesen als Füllstand, mit Stufe 3 zusätzlich als Zahl.
  void pruefeBogen(UhrStufeWerte stufe, {required String wo}) {
    final vergangen = uhrVergangen();
    final limit = uhrLimit();
    expect(
      limit,
      stufe.zeitLimitSekunden,
      reason: '$wo: Die Uhr misst ${stufe.zeitLimitSekunden} s (Tabelle 1, ${stufe.alter} Jahre).',
    );
    expect(
      uhrBogen(),
      closeTo(vergangen / limit, 0.01),
      reason:
          '$wo: Der Kreisbogen steht bei $vergangen von $limit s – die Uhr zeigt '
          'die vergangene Zeit (Bogen ${uhrBogen()}).',
    );
    expect(
      uhrZiffer(),
      stufe.mitZiffer ? '$vergangen' : null,
      reason:
          '$wo: ${stufe.mitZiffer ? 'Ab Stufe 3 zählt die Ziffer neben der Uhr die vergangenen Sekunden' : 'Bis Stufe 2 steht keine Ziffer neben der Uhr'} '
          '(gelesen: ${uhrZiffer()}).',
    );
  }

  /// Das Kind tippt die Karte [i] an: Die Karte ist ein Touch-Ziel ≥ 48 dp
  /// und treffbar; der Ring der Arbeit erscheint auf ihr (die Karte hell,
  /// voll sichtbar), die anderen Karten warten (gedämpft, nicht antippbar),
  /// der Fortschritt zeigt die Tipphand, kein Haken, der Topf unverändert,
  /// Kosmo schweigt während der Arbeit. Liefert den Stand vor dem Tipp
  /// ([ArbeitGestartet]: vergangene Zeit, Zahl der Sätze) – die Arbeit kostet
  /// Zeit und bringt Kosmo hinterher zum Sprechen, das prüft
  /// [aufgabeAbschliessen].
  Future<ArbeitGestartet> aufgabeStarten(
    UhrStufeWerte stufe,
    int i, {
    required String wo,
  }) async {
    final flaeche = find.byKey(Key('uhr_karte_fläche_$i'));
    expect(flaeche, findsOneWidget, reason: '$wo: Die Karte $i steht auf dem Bildschirm.');
    expect(karteTippbar(i), isTrue, reason: '$wo: Die Karte $i lässt sich antippen – sie ist frei.');
    expect(flaeche.hitTestable(), findsOneWidget, reason: '$wo: Die Karte $i ist treffbar.');
    expect(
      tester.getSize(flaeche).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Tippfläche der Karte $i ist ≥ 48 dp.',
    );
    final zuvor = gesprochen.length;
    final lohnDavor = uhrLohnCent();
    final vergangenDavor = uhrVergangen();
    await tester.tap(flaeche);
    // Ein Frame startet den Ring (sein Ticker beginnt mit dem ersten Frame),
    // 400 ms später steht er ein Fünftel gefüllt: Die Arbeit läuft.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      karteRing(i),
      isTrue,
      reason: '$wo: Auf der Karte $i zeigt der Ring die laufende Arbeit – ohne Lesen zu sehen.',
    );
    final ring = tester
        .widget<CircularProgressIndicator>(find.byKey(Key('uhr_karte_aktion_$i')))
        .value!;
    expect(
      ring,
      inInclusiveRange(0.05, 0.95),
      reason: '$wo: Der Ring der Karte $i füllt sich – die Arbeit läuft ($ring).',
    );
    expect(karteHaken(i), isFalse, reason: '$wo: Während der Arbeit steht noch kein Haken.');
    expect(
      karteDeckkraft(i),
      1.0,
      reason: '$wo: Die arbeitende Karte $i steht voll sichtbar da.',
    );
    for (var j = 0; j < kartenZahl(); j++) {
      if (j == i) continue;
      expect(
        karteTippbar(j),
        isFalse,
        reason: '$wo: Die Karte $j wartet – eine Arbeit nach der anderen.',
      );
      expect(
        find.byKey(Key('uhr_karte_fläche_$j')).hitTestable(),
        findsNothing,
        reason: '$wo: Die wartende Karte $j lässt sich nicht antippen.',
      );
      if (!karteHaken(j)) {
        expect(
          karteDeckkraft(j),
          lessThan(1.0),
          reason: '$wo: Die wartende Karte $j ist gedämpft – ohne Lesen zu sehen, dass sie wartet.',
        );
      }
    }
    expect(
      fortschrittSymbol(i),
      Symbol.tippen,
      reason: '$wo: Der Fortschritt zeigt an der Karte $i die Tipphand.',
    );
    expect(uhrLohnCent(), lohnDavor, reason: '$wo: Während der Arbeit ist der Lohn noch nicht im Topf.');
    expect(
      gesprochen.length,
      zuvor,
      reason: '$wo: Während der Arbeit schweigt Kosmo – das Kind arbeitet.',
    );
    return (vergangenDavor: vergangenDavor, sprecherDavor: zuvor);
  }

  /// Die Arbeit an der Karte [i] endet (der Ring läuft fertig): Der Haken
  /// steht auf der Karte und im Fortschritt, der Lohn der Karte liegt im Topf
  /// ([lohnDanach] Cent), Kosmo nennt den Lohn und die weiterlaufende Uhr
  /// ([letzter] `false`) oder jubelt über alle Aufgaben ([letzter] `true`);
  /// die Uhr ist während der Arbeit um mindestens [mindestensSekunden]
  /// weitergelaufen ([gestartet] – die Arbeit kostet Zeit) und Kosmo hat seit
  /// dem Start genau einen neuen Satz gesagt. Die erledigte Karte lässt sich
  /// nicht mehr antippen; ist die Runde nicht zu Ende, sind die übrigen
  /// wieder wählbar.
  Future<void> aufgabeAbschliessen(
    UhrStufeWerte stufe,
    int i, {
    required ArbeitGestartet gestartet,
    required int lohnDanach,
    required bool letzter,
    required String wo,
    int mindestensSekunden = 2,
  }) async {
    final vergangenDavor = gestartet.vergangenDavor;
    final zuvor = gestartet.sprecherDavor;
    final bogenDavor = uhrBogen();
    await tester.pumpAndSettle();
    expect(karteRing(i), isFalse, reason: '$wo: Der Ring der Karte $i ist weg – die Arbeit ist fertig.');
    expect(karteHaken(i), isTrue, reason: '$wo: Die Karte $i trägt den Haken.');
    expect(
      fortschrittSymbol(i),
      Symbol.haken,
      reason: '$wo: Der Fortschritt zeigt für die Aufgabe $i den Haken.',
    );
    expect(
      karteTippbar(i),
      isFalse,
      reason: '$wo: Die erledigte Karte $i lässt sich nicht mehr antippen.',
    );
    expect(
      uhrLohnCent(),
      lohnDanach,
      reason:
          '$wo: Nach der Arbeit liegen ${MuenzReihe.kurz(lohnDanach)} im Topf – '
          'die Karte hat ihren Lohn (${MuenzReihe.kurz(stufe.lohnCentJeAufgabe[i])}) hineingebracht.',
    );
    pruefeUhrLohn(stufe, lohnDanach, wo: wo);
    // Mehr Arbeit kostet Zeit: Während der Ring lief, ist die Uhr weitergelaufen.
    final vergangen = uhrVergangen();
    expect(
      vergangen - vergangenDavor,
      greaterThanOrEqualTo(mindestensSekunden),
      reason:
          '$wo: Die Arbeit hat Zeit gekostet – die Uhr ist während der Arbeit um '
          '${vergangen - vergangenDavor} s weitergelaufen (vorher $vergangenDavor, jetzt $vergangen).',
    );
    expect(
      uhrBogen(),
      greaterThan(bogenDavor),
      reason: '$wo: Der Kreisbogen ist mit der Arbeitszeit gewachsen.',
    );
    if (letzter) {
      expect(
        sichtbar('belohnung'),
        isTrue,
        reason: '$wo: Nach der letzten Aufgabe steht die Belohnung.',
      );
      return;
    }
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Noch keine Belohnung – Aufgaben warten.');
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('${lohnDanach ~/ 100} euro'),
      reason: '$wo: Kosmo nennt den Lohn im Topf („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('uhr'), contains('zeit')),
      reason: '$wo: Kosmo sagt, dass die Uhr weiterläuft („$satz“).',
    );
    for (var j = 0; j < kartenZahl(); j++) {
      expect(
        karteTippbar(j),
        !karteHaken(j),
        reason:
            '$wo: Die Karte $j lässt sich ${karteHaken(j) ? 'nach der erledigten Arbeit nicht mehr' : 'wieder'} antippen.',
      );
    }
  }

  /// Erledigt die Karte [i]: starten und abschliessen in einem.
  Future<void> aufgabeErledigen(
    UhrStufeWerte stufe,
    int i, {
    required int lohnDanach,
    required bool letzter,
    required String wo,
  }) async {
    final gestartet = await aufgabeStarten(stufe, i, wo: wo);
    await aufgabeAbschliessen(
      stufe,
      i,
      gestartet: gestartet,
      lohnDanach: lohnDanach,
      letzter: letzter,
      wo: wo,
    );
  }

  /// Spült die Runde mit den noch offenen Karten ab [erste] durch: jede Karte
  /// der Reihe nach erledigen; danach liegt [lohnDanach] Cent im Topf und
  /// die Belohnung steht.
  Future<void> aufgabenDurchspielen(
    UhrStufeWerte stufe, {
    required int erste,
    required int lohnDanach,
    required String wo,
  }) async {
    var lohn = uhrLohnCent();
    for (var i = erste; i < stufe.aufgaben; i++) {
      lohn += stufe.lohnCentJeAufgabe[i];
      await aufgabeErledigen(
        stufe,
        i,
        lohnDanach: lohn,
        letzter: i == stufe.aufgaben - 1,
        wo: '$wo, Aufgabe ${i + 1}',
      );
    }
    expect(
      uhrLohnCent(),
      lohnDanach,
      reason: '$wo: Alle Aufgaben erledigt – ${MuenzReihe.kurz(lohnDanach)} im Topf (Tabelle 1: ${MuenzReihe.kurz(stufe.lohnCentJeAufgabe.fold(0, (s, c) => s + c))}).',
    );
  }

  /// Läuft die Uhr voll, während das Kind an der Karte [i] arbeitet: Kosmo
  /// sagt in einem Satz, dass die Zeit um ist (gesprochen wie in der Blase,
  /// kindgerecht), „Nochmal“ steht mit Symbol, der Ring ist weg, die
  /// unterbrochene Arbeit zählt nicht (kein Haken, kein Lohn), der Lohn der
  /// fertigen Aufgaben bleibt, der Bogen ist voll, nichts lässt sich mehr
  /// antippen, keine Belohnung.
  Future<void> uhrVollLaufenLassen(UhrStufeWerte stufe, int i, {required String wo}) async {
    final lohnDavor = uhrLohnCent();
    // Die Uhr bis auf eine Sekunde vor dem Limit laufen lassen, dann die
    // Arbeit starten, die die volle Uhr unterbricht.
    while (uhrVergangen() < stufe.zeitLimitSekunden - 1) {
      await tester.pump(const Duration(seconds: 1));
    }
    await aufgabeStarten(stufe, i, wo: '$wo (letzte Sekunde)');
    final zuvor = gesprochen.length;
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      sichtbar('uhr_nochmal'),
      isTrue,
      reason: '$wo: Nach der vollen Uhr bietet das Spiel „Nochmal“ an.',
    );
    expect(uhrKnopfLabel('uhr_nochmal'), 'Nochmal', reason: '$wo: Der Knopf heißt „Nochmal“.');
    expect(
      symboleAuf('uhr_nochmal'),
      {'nochmal'},
      reason: '$wo: „Nochmal“ trägt das Kreispfeil-Symbol – ohne Lesen erkennbar.',
    );
    expect(karteRing(i), isFalse, reason: '$wo: Die unterbrochene Arbeit hat keinen Ring mehr.');
    expect(karteHaken(i), isFalse, reason: '$wo: Die unterbrochene Arbeit zählt nicht – kein Haken.');
    expect(
      fortschrittSymbol(i),
      Symbol.sternLeer,
      reason: '$wo: Der Fortschritt zeigt für die unterbrochene Aufgabe den leeren Stern.',
    );
    expect(uhrLohnCent(), lohnDavor, reason: '$wo: Der Lohn der fertigen Aufgaben bleibt im Topf.');
    expect(
      uhrVergangen(),
      stufe.zeitLimitSekunden,
      reason: '$wo: Die Uhr zeigt das Limit von ${stufe.zeitLimitSekunden} s – sie ist voll.',
    );
    expect(uhrBogen(), 1.0, reason: '$wo: Der Kreisbogen ist geschlossen – die Zeit ist um.');
    for (var j = 0; j < kartenZahl(); j++) {
      expect(karteTippbar(j), isFalse, reason: '$wo: Nach der vollen Uhr lässt sich keine Karte mehr antippen.');
    }
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung – die Runde ist nicht geschafft.');
    expect(sichtbar('uhr_los'), isFalse, reason: '$wo: Kein „Los!“ – erst „Nochmal“.');
    expect(
      gesprochen.length,
      zuvor + 1,
      reason: '$wo: Kosmo sagt genau einen Satz zur vollen Uhr.',
    );
    final satz = zuletztGesprochen();
    expect(satz, blasenText(), reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.');
    expect(
      sprache.hatGesprochen(satz),
      isTrue,
      reason: '$wo: Der Satz ist an die Sprachausgabe gegangen.',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist ohne Vorwurf („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('zeit'),
      reason: '$wo: Kosmo sagt, dass die Zeit um ist („$satz“).',
    );
    pruefeBlaseVollstaendig(wo);
  }

  /// „Nochmal“ nach der vollen Uhr: Der Knopf ist weg, die Runde steht
  /// wieder im Intro – „Los!“, der Topf leer, kein Haken, die Uhr auf null
  /// (leerer Bogen), alle Karten offen (noch nicht wählbar), Kosmo sagt den
  /// Neustart.
  Future<void> uhrNochmalTippen({required String wo}) async {
    final zuvor = gesprochen.length;
    await tippen('uhr_nochmal');
    expect(sichtbar('uhr_nochmal'), isFalse, reason: '$wo: „Nochmal“ ist weg.');
    expect(uhrKnopfLabel('uhr_los'), 'Los!', reason: '$wo: „Los!“ steht wieder da – eine neue Runde.');
    expect(uhrLohnCent(), 0, reason: '$wo: Der Topf ist leer – alles auf Anfang.');
    expect(uhrLohnLeer(), isTrue, reason: '$wo: Der leere Topf zeigt den Platzhalter.');
    expect(uhrVergangen(), 0, reason: '$wo: Die Uhr steht auf null.');
    expect(uhrBogen(), 0.0, reason: '$wo: Der Kreisbogen ist leer.');
    for (var i = 0; i < kartenZahl(); i++) {
      expect(karteHaken(i), isFalse, reason: '$wo: Die Karte $i ist wieder offen – kein Haken.');
      expect(karteTippbar(i), isFalse, reason: '$wo: Im neuen Intro ist die Karte $i noch nicht wählbar.');
      expect(
        fortschrittSymbol(i),
        Symbol.sternLeer,
        reason: '$wo: Der Fortschritt zeigt für Aufgabe $i den leeren Stern.',
      );
    }
    expect(fortschrittHaken(), 0, reason: '$wo: Kein Haken im Fortschritt – eine neue Runde.');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung.');
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      satz.toLowerCase(),
      anyOf(contains('anfang'), contains('los'), contains('nochmal')),
      reason: '$wo: Kosmo sagt den Neustart der Runde an („$satz“).',
    );
  }

  /// Prüft die Belohnung des Orts: „Alle Aufgaben geschafft!“ mit [sterne]
  /// vollen Sternen, dem Uhr-Bild als Abzeichen, Kosmo jubelt (gesprochen wie
  /// in der Blase), alle Haken im Fortschritt, kein „Los!“, kein „Nochmal“
  /// aus der vollen Uhr, keine Karten wählbar.
  void pruefeUhrBelohnung(int sterne, {required String wo}) {
    expect(sichtbar('belohnung'), isTrue, reason: '$wo: Die Belohnung steht.');
    expect(
      find.text('Alle Aufgaben geschafft!'),
      findsOneWidget,
      reason: '$wo: Die Belohnung feiert die Aufgaben.',
    );
    expect(
      belohnungsSterne(),
      sterne,
      reason: '$wo: Die Belohnung zeigt $sterne volle Stern(e).',
    );
    expect(
      assetNamenIn(find.byKey(const Key('uhr_abzeichen'))),
      isNotEmpty,
      reason: '$wo: Das Abzeichen der Belohnung ist ein Bild.',
    );
    expect(
      belohnungsSterne(),
      inInclusiveRange(1, 3),
      reason: '$wo: Eine geschaffte Runde bringt 1 bis 3 Sterne.',
    );
    expect(
      sichtbar('uhr_los'),
      isFalse,
      reason: '$wo: Kein „Los!“ unter der Belohnung.',
    );
    expect(
      sichtbar('uhr_nochmal'),
      isFalse,
      reason: '$wo: Kein „Nochmal“ aus der vollen Uhr.',
    );
    for (var i = 0; i < kartenZahl(); i++) {
      expect(karteTippbar(i), isFalse, reason: '$wo: Unter der Belohnung lässt sich keine Karte antippen.');
    }
    final satz = zuletztGesprochen();
    expect(
      satz,
      blasenText(),
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
    );
    expect(
      satz.toLowerCase(),
      contains('juhu'),
      reason: '$wo: Kosmo jubelt („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('lohn'),
      reason: '$wo: Kosmo nennt den verdienten Lohn („$satz“).',
    );
    pruefeBlaseVollstaendig(wo);
  }

  /// „Nochmal“ aus der Belohnung: eine neue Runde im Intro – „Los!“, der
  /// Topf leer, die Uhr auf null, alle Haken weg, Kosmo sagt den Neustart.
  Future<void> uhrBelohnungNochmal({required String wo}) async {
    final zuvor = gesprochen.length;
    await tippen('belohnung_nochmal_button');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: „Nochmal“ schließt die Belohnung.');
    expect(uhrKnopfLabel('uhr_los'), 'Los!', reason: '$wo: „Los!“ steht da – eine neue Runde.');
    expect(uhrLohnCent(), 0, reason: '$wo: Der Topf ist leer – alles auf Anfang.');
    expect(uhrVergangen(), 0, reason: '$wo: Die Uhr steht auf null.');
    expect(uhrBogen(), 0.0, reason: '$wo: Der Kreisbogen ist leer.');
    expect(fortschrittHaken(), 0, reason: '$wo: Kein Haken im Fortschritt – eine neue Runde.');
    for (var i = 0; i < kartenZahl(); i++) {
      expect(karteHaken(i), isFalse, reason: '$wo: Die Karte $i ist wieder offen – kein Haken.');
      expect(karteTippbar(i), isFalse, reason: '$wo: Im neuen Intro ist die Karte $i noch nicht wählbar.');
    }
    pruefeKosmoSpricht(zuvor, wo: wo);
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Fleißstern steht, die Fleiß-Uhr-Kachel Häkchen und [sterne] Sterne trägt,
  /// das HUD die Sterne zählt und der Fortschritt in der Datei auf dem Gerät
  /// steht; der Limonadenstand ist seit AP12 offen (kein Schloss), aber in
  /// diesem Ablauf nicht gespielt (kein Haken), die Zinsinsel gesperrt.
  /// [weitereSterne]: Sterne früherer Erfolge derselben Sitzung.
  Future<void> weiterZurKachel(
    UhrStufeWerte stufe, {
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_fleissUhr')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt die Fleiß-Uhr.',
    );
    expect(
      find.text('Fleißstern'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Fleißstern.',
    );
    await levelFeierWegWennDa();
    expect(
      hakenDerKachel('fleissUhr'),
      isTrue,
      reason: '$wo: Die Kachel „Fleiß-Uhr“ trägt das Häkchen (Ort geschafft).',
    );
    expect(
      sterneDerKachel('fleissUhr'),
      sterne,
      reason: '$wo: Die Fleiß-Uhr-Kachel zeigt $sterne Sterne.',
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
          dateiUhr()?['geschafft'] == true && dateiUhr()?['sterne'] == sterne,
      'Der geschaffte Fortschritt der Fleiß-Uhr',
    );
    expect(
      dateiUhr(),
      {'geschafft': true, 'sterne': sterne},
      reason: '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    expect(
      find.descendant(
        of: ortKachel('limonadenstand'),
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason:
          '$wo: „Limonadenstand“ trägt kein Schloss – seit AP12 ein '
          'spielbarer Ort (sein Spiel prüft die Abnahme AP12).',
    );
    expect(
      hakenDerKachel('limonadenstand'),
      isFalse,
      reason: '$wo: „Limonadenstand“ ist in diesem Ablauf nicht gespielt – kein Haken.',
    );
    expect(
      schlossAn(6),
      findsOneWidget,
      reason:
          '$wo: Die Zinsinsel bleibt gesperrt – der Fleißstern ist noch nicht '
          'abgeschlossen.',
    );
    pruefeUhrLayout('$wo (Fleißstern nach dem Spiel)');
  }
}
