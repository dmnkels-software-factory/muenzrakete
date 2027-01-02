import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;
import 'package:muenzrakete/ui/widgets/entscheid_knopf.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart' show SechsWeltenAp6Schritte, assetNameVon;
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP13 (Issue „Sechs neue Welten mit 18
/// Minispielen“): die Zinsinsel betreten, Kosmo stellt sie vor, und in der
/// Bäumchen-Bank wächst angelegtes Geld an.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]), betreten die Zinsinsel wie in AP10 den
/// Fleißstern ([SechsWeltenAp13Schritte.zinsinselBetreten]) und öffnen den Ort
/// über seine Kachel ([SechsWeltenAp13Schritte.bankOeffnen]). Alles, was das
/// Kind entscheidet, lesen die Tests vom Bildschirm – nicht aus dem
/// Spielzustand:
///
/// - [bankWerteJeStufe]: Betrag, Spardauer und Zinsen je Altersstufe aus
///   Tabelle 1 der Spezifikation (Spalten 1–3 auf die drei Altersstufen der
///   App), dazu die Stücke, in denen das Kind das Geld sieht.
/// - Die Münzen im Beutel ([SechsWeltenAp13Schritte.bankBeutelStuecke]), das
///   angelegte Geld auf dem Hügel
///   ([SechsWeltenAp13Schritte.bankAngelegtStuecke]) und die Zinsen auf der
///   Zins-Karte ([SechsWeltenAp13Schritte.bankZinsenCent]) als Münz-Reihen –
///   so, wie das Kind sie zählt; die Ziffer daneben ab Stufe 3.
/// - [SechsWeltenAp13Schritte.bankBaumStufe]: die Wachstumsstufe des
///   Bäumchens, gelesen aus dem Bild, das da steht (0 Setzling … 3 Früchte).
/// - [SechsWeltenAp13Schritte.bankTage]: die Tages-Reihe im Kopf – vergangene
///   Tage als volle Sterne, der nächste mit der Tipphand.
/// - [SechsWeltenAp13Schritte.bankZuFruehErnten]: der Fehlversuch – das
///   Bäumchen wackelt, Kosmo erklärt, die Tage laufen weiter.
/// - [SechsWeltenAp13Schritte.pruefeBankOhneLesen]: keine Tastatur, jeder
///   Knopf trägt ein Bild, alle Beträge sind Münzen, Bäumchen, Sonne, Frucht
///   und Geldbeutel sind Bilder; kein Rechenausdruck.
/// - [SechsWeltenAp13Schritte.pruefeBankLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt – abgeschaltete Flächen (unter einem
///   `IgnorePointer`: der gedämpfte Sonnen-Knopf, solange noch Geld im Beutel
///   liegt) sind keine Touch-Ziele und müssen nur untreffbar sein.

/// Orts-IDs der Zinsinsel in Anzeige-Reihenfolge (Welt-Katalog: Bäumchen-
/// Bank, Leihen kostet etwas, Erst sparen oder gleich leihen).
const List<String> zinsinselOrte = ['baeumchenBank', 'leihen', 'sparenOderLeihen'];

/// Die Werte der Bäumchen-Bank je Altersstufe aus Tabelle 1 der Spezifikation
/// (Zeile „Bäumchen-Bank“, Spalten 1–3 auf die drei Altersstufen der App:
/// 6–7, 8–9, 10 Jahre): „5 € anlegen, 3 Tage, +1 € Zinsen“ / „10 €, 4 Tage,
/// +2 €“ / „20 €, 5 Tage, +4 €“.
typedef BankStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Der Betrag, den das Kind in die Erde legt (Cent): 5 / 10 / 20 €.
  int angelegtCent,

  /// Spardauer in Spieltagen (Tages-Symbole im Kopf): 3 / 4 / 5.
  int spardauer,

  /// Zinsen nach der Spardauer (Cent): 1 / 2 / 4 €.
  int zinsenCent,

  /// Die Stücke, in denen das Kind das Geld im Beutel sieht und Stück für
  /// Stück in die Erde legt (Tabelle 1: bis Stufe 2 „gezählt, nicht
  /// gerechnet“ – jeder ganze Euro ein eigenes 1-€-Stück; ab Stufe 3 die
  /// Standard-Stückelung der App, 20 € als ein Schein).
  List<int> beutelStuecke,

  /// Die Stücke, in denen das Kind die Zinsen erntet (wie die Beutel-Stücke:
  /// bis Stufe 2 1-€-Stücke, ab Stufe 3 Standard-Stückelung).
  List<int> zinsStuecke,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen; bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<BankStufeWerte> bankWerteJeStufe = [
  (
    alter: 7,
    angelegtCent: 500,
    spardauer: 3,
    zinsenCent: 100,
    beutelStuecke: [100, 100, 100, 100, 100],
    zinsStuecke: [100],
    mitZiffer: false,
  ),
  (
    alter: 9,
    angelegtCent: 1000,
    spardauer: 4,
    zinsenCent: 200,
    beutelStuecke: [100, 100, 100, 100, 100, 100, 100, 100, 100, 100],
    zinsStuecke: [100, 100],
    mitZiffer: false,
  ),
  (
    alter: 10,
    angelegtCent: 2000,
    spardauer: 5,
    zinsenCent: 400,
    beutelStuecke: [2000],
    zinsStuecke: [200, 200],
    mitZiffer: true,
  ),
];

/// Rechenausdruck, der auf dem Bildschirm nichts zu suchen hat: Das Kind
/// legt Münzen in die Erde und lässt Tage vergehen – es rechnet nicht.
final RegExp bankRechenAusdruck = RegExp(
  r'[×÷=]|\bmal\b|geteilt|\d\s*(plus|minus)\s*\d',
  caseSensitive: false,
);

/// Der Bild-Name der Frucht (Abzeichen der Belohnung, Bild der Zins-Karte
/// und des Ernten-Knopfs) – wie [SechsWeltenAp6Schritte.assetNamenIn] ihn
/// liest (Dateiname ohne Pfad und Endung).
const String bankFruchtName = 'frucht';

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

/// Die Schritte und Lesungen der AP13-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp13Schritte on Ap5Lauf {
  /// Der Eintrag der Bäumchen-Bank in der Datei auf dem „Gerät“ (`null`,
  /// solange der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiBank() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.zinsinsel.name];
    if (eintraege is! Map) return null;
    final bank = eintraege['baeumchenBank'];
    return bank is Map ? Map<String, Object?>.from(bank) : null;
  }

  /// Betritt die Zinsinsel wie ein Kind: Der Planet an Stelle 6 trägt kein
  /// Schloss (freigeschaltet – der Fleißstern ist geschafft), der Herzstern
  /// dahinter bleibt gesperrt; das Kind tippt ihn an, Kosmo antwortet mit
  /// einem Satz, unter der Leiste steht „Zinsinsel“, und die drei Orte stehen
  /// als Kacheln da. Liefert Kosmos Satz.
  Future<String> zinsinselBetreten({required String wo}) async {
    expect(
      find.byKey(const Key('planet_gesperrt_zinsinsel')),
      findsNothing,
      reason: '$wo: Die Zinsinsel ist freigeschaltet – nicht als gesperrt markiert.',
    );
    expect(
      schlossAn(6),
      findsNothing,
      reason: '$wo: Die Zinsinsel trägt kein Schloss.',
    );
    expect(
      schlossAn(7),
      findsOneWidget,
      reason: '$wo: Der Herzstern bleibt gesperrt.',
    );
    final zuvor = gesprochen.length;
    await planetAntippen(6);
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
      find.text('Zinsinsel'),
      findsOneWidget,
      reason:
          '$wo: Unter der Planeten-Reihe steht der Name „Zinsinsel“ – der '
          'Planet ist betreten.',
    );
    for (final ort in zinsinselOrte) {
      expect(
        ortKachel(ort),
        findsOneWidget,
        reason: '$wo: Die Zinsinsel zeigt den Ort „$ort“.',
      );
    }
    return satz;
  }

  /// Öffnet die Bäumchen-Bank wie ein Kind über ihre Kachel: Die Kachel steht
  /// ohne Schloss (offen – spielbar) und ist treffbar; ein Tipp öffnet den
  /// Screen `ort_screen_baeumchenBank`.
  Future<void> bankOeffnen({required String wo}) async {
    final kachel = ortKachel('baeumchenBank');
    expect(kachel, findsOneWidget, reason: '$wo: Die Kachel „Bäumchen-Bank“ steht auf dem Bildschirm.');
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason: '$wo: Die Kachel „Bäumchen-Bank“ trägt kein Schloss – das Spiel ist offen.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kachel „Bäumchen-Bank“ ist treffbar.',
    );
    expect(
      tester.getSize(kachel).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Kachel „Bäumchen-Bank“ ist ein Touch-Ziel ≥ 48 dp.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_baeumchenBank')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Kachel öffnet die Bäumchen-Bank.',
    );
  }

  // -------------------------------------------------------------------------
  // Lesungen: Knöpfe, Beutel, angelegtes Geld, Bäumchen, Tage, Zinsen
  // -------------------------------------------------------------------------

  /// Das Wort am Knopf mit dem Schlüssel [schluessel] (`null`, wenn keiner steht).
  String? bankKnopfLabel(String schluessel) {
    final knopf = find.byKey(Key(schluessel));
    if (knopf.evaluate().isEmpty) return null;
    final w = tester.widget(knopf);
    if (w is PrimaryCtaButton) return w.label;
    if (w is EntscheidKnopf) return w.label;
    return null;
  }

  /// Lässt sich der Knopf mit dem Schlüssel [schluessel] antippen – trägt er
  /// einen Tipp-Detektor und kein `IgnorePointer`? Der gedämpfte Sonnen-Knopf
  /// (solange Geld im Beutel liegt) ist abgeschaltet und nicht treffbar.
  bool bankKnopfAktiv(String schluessel) {
    final knopf = find.byKey(Key(schluessel));
    if (knopf.evaluate().isEmpty) return false;
    final element = knopf.evaluate().single;
    if (_unterIgnorePointer(element)) return false;
    return find
        .descendant(of: knopf, matching: find.byType(GestureDetector))
        .evaluate()
        .isNotEmpty;
  }

  /// Lässt sich die Münze [i] im Beutel antippen (Phase Anlegen; im Intro
  /// und mit leerem Beutel nicht)?
  bool bankMuenzeTippbar(int i) {
    final muenze = find.byKey(Key('bank_beutel_muenze_$i'));
    if (muenze.evaluate().isEmpty) return false;
    final w = tester.widget(muenze);
    return w is InkWell && w.onTap != null;
  }

  /// Die Stücke einer Münz-Reihe in [bereich] (Cent, in Reihenfolge) – so,
  /// wie das Kind sie zählt.
  List<int> bankStueckeIn(Finder bereich) {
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

  /// Die Münzsumme einer Reihe in [bereich] (Cent).
  int bankCentIn(Finder bereich) =>
      bankStueckeIn(bereich).fold(0, (summe, cent) => summe + cent);

  /// Zeigt die Münz-Reihe in [bereich] den Platzhalter „noch nichts“?
  bool bankReiheLeerIn(Finder bereich) => find
      .descendant(of: bereich, matching: find.byKey(const Key('muenz_reihe_leer')))
      .evaluate()
      .isNotEmpty;

  /// Die Ziffer („20 €“) neben der Münz-Reihe in [bereich]; `null` ohne.
  String? bankZifferIn(Finder bereich) {
    final ziffer = find.descendant(
      of: bereich,
      matching: find.byKey(const Key('muenz_reihe_ziffer')),
    );
    if (ziffer.evaluate().isEmpty) return null;
    return tester.widget<Text>(ziffer).data;
  }

  /// Die Stücke im Geldbeutel (Cent, in Tipp-Reihenfolge), wie das Kind sie
  /// sieht.
  List<int> bankBeutelStuecke() {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.byKey(Key('bank_beutel_muenze_$i'));
      if (muenze.evaluate().isEmpty) break;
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

  /// Zeigt der Geldbeutel das Häkchen – alles liegt in der Erde?
  bool bankBeutelLeer() => sichtbar('bank_beutel_leer');

  /// Das in der Erde liegende Geld als Stücke (Cent, in Reihenfolge des
  /// Legens), wie es auf dem Hügel unter dem Bäumchen steht.
  List<int> bankAngelegtStuecke() =>
      bankStueckeIn(find.byKey(const Key('bank_angelegt')));

  /// Das angelegte Geld als Münzsumme (Cent).
  int bankAngelegtCent() => bankCentIn(find.byKey(const Key('bank_angelegt')));

  /// Die Ziffer neben dem angelegten Geld (`null` bis Stufe 2).
  String? bankAngelegtZiffer() =>
      bankZifferIn(find.byKey(const Key('bank_angelegt')));

  /// Liegt noch nichts in der Erde (Platzhalter „noch nichts“)?
  bool bankAngelegtLeer() =>
      bankReiheLeerIn(find.byKey(const Key('bank_angelegt')));

  /// Die Größe (Breite × Höhe) der Münz-Stücke in [bereich] – alle Stücke
  /// einer Reihe gleich groß, damit das Kind sie zählen kann.
  Set<({double breite, double hoehe})> bankStueckGroessenIn(Finder bereich) {
    final groessen = <({double breite, double hoehe})>{};
    for (var i = 0; ; i++) {
      final muenze = find.descendant(of: bereich, matching: find.byKey(Key('muenz_$i')));
      if (muenze.evaluate().isEmpty) break;
      final groesse = tester.getSize(muenze);
      groessen.add((breite: groesse.width, hoehe: groesse.height));
    }
    return groessen;
  }

  /// Die Wachstumsstufe des Bäumchens, gelesen aus dem Bild, das unter dem
  /// Bäumchen-Bereich steht (0 Setzling … 3 mit Früchten).
  int bankBaumStufe() {
    final pfade = assetNamenIn(find.byKey(const Key('bank_baeumchen_bild')));
    expect(
      pfade,
      hasLength(1),
      reason: 'Genau ein Bäumchen-Bild steht da (gelesen: $pfade).',
    );
    final treffer = RegExp(r'^baeumchen_(\d)$').firstMatch(pfade.single);
    expect(
      treffer,
      isNotNull,
      reason: 'Das Bild ist ein Bäumchen (gelesen: ${pfade.single}).',
    );
    return int.parse(treffer!.group(1)!);
  }

  /// Die Tages-Reihe im Kopf: Zahl der Tages-Symbole, davon volle Sterne
  /// (vergangene Tage) und die Nummer des Tags mit der Tipphand (0 ohne).
  ({int tage, int voll, int tippen}) bankTage() {
    var tage = 0;
    var voll = 0;
    var tippen = 0;
    for (var i = 1; ; i++) {
      final symbol = find.byKey(Key('bank_tag_$i'));
      if (symbol.evaluate().isEmpty) break;
      tage++;
      final s = tester.widget<SymbolBild>(symbol).symbol;
      if (s == Symbol.stern) voll++;
      if (s == Symbol.tippen) tippen = i;
    }
    return (tage: tage, voll: voll, tippen: tippen);
  }

  /// Steht die Zins-Karte mit den reifen Früchten (Frucht + Münzen)?
  bool bankZinsenDa() => sichtbar('bank_zinsen');

  /// Steht der Platzhalter der Zins-Karte (Fragezeichen – noch nichts)?
  bool bankZinsPlatzhalterDa() => sichtbar('bank_zinsen_platzhalter');

  /// Die Frucht auf der Zins-Karte als Bild-Name (`null`, wenn keine steht) –
  /// das Bild trägt den Schlüssel selbst.
  String? bankFruchtBild() {
    final frucht = find.byKey(const Key('bank_frucht'));
    if (frucht.evaluate().isEmpty) return null;
    final w = tester.widget(frucht);
    expect(w, isA<Image>(), reason: '„bank_frucht“ ist das Bild der Frucht.');
    return assetNameVon(w as Image);
  }

  /// Die Zinsen auf der Zins-Karte als Münzsumme (Cent).
  int bankZinsenCent() => bankCentIn(find.byKey(const Key('bank_zinsen')));

  /// Die Stücke der Zinsen auf der Zins-Karte (Cent, in Reihenfolge).
  List<int> bankZinsStuecke() =>
      bankStueckeIn(find.byKey(const Key('bank_zinsen')));

  /// Die Ziffer neben den Zinsen (`null` bis Stufe 2).
  String? bankZinsenZiffer() => bankZifferIn(find.byKey(const Key('bank_zinsen')));

  /// Der Titel der Belohnung, die gerade steht.
  String bankBelohnungsTitel() =>
      tester.widget<Text>(find.byKey(const Key('belohnung_titel'))).data!;

  /// Der Bild-Name des Abzeichens in der Belohnung – das Bild trägt den
  /// Schlüssel selbst.
  String bankAbzeichenBild() {
    final w = tester.widget(find.byKey(const Key('bank_frucht_abzeichen')));
    expect(w, isA<Image>(), reason: '„bank_frucht_abzeichen“ ist ein Bild.');
    return assetNameVon(w as Image);
  }

  // -------------------------------------------------------------------------
  // Prüfungen: Intro, ohne Lesen, Layout
  // -------------------------------------------------------------------------

  /// Das Intro der Bäumchen-Bank mit den Werten der Stufe: Kosmo sagt die
  /// Regel per Sprachausgabe (gesprochen wie in der Blase, kindgerecht); der
  /// Geldbeutel zeigt die Stücke der Stufe (noch nicht tippbar), in der Erde
  /// liegt nichts, das Bäumchen ist ein Setzling, die Zins-Karte der
  /// Platzhalter mit Fragezeichen, die Tages-Reihe zeigt [BankStufeWerte.spardauer]
  /// leere Sterne, die Bild-Demo (Münze → Setzling → Sonne → Bäumchen mit
  /// Früchten) kommt ohne Text aus, „Los!“ mit Bild, kein Tages-Knopf, kein
  /// Ernten, keine Belohnung. Liefert Kosmos Satz.
  String pruefeBankIntro(BankStufeWerte stufe, {required String wo}) {
    expect(
      sichtbar('ort_screen_baeumchenBank'),
      isTrue,
      reason: '$wo: Die Bäumchen-Bank steht auf dem Bildschirm.',
    );
    final satz = blasenText();
    expect(
      zuletztGesprochen(),
      satz,
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
    );
    expect(
      satz,
      KosmoTexte.bankAnleitung,
      reason: '$wo: Kosmo erklärt die Bäumchen-Bank („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('erde'), contains('wächst')),
      reason: '$wo: Kosmos Satz handelt vom Geld in der Erde, das wächst („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    pruefeBlaseVollstaendig(wo);

    expect(bankKnopfLabel('bank_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    for (final schluessel in const ['bank_tag', 'bank_ernten', 'bank_tag_wartet']) {
      expect(
        sichtbar(schluessel),
        isFalse,
        reason: '$wo: Im Intro steht kein „$schluessel“ – das Spiel beginnt mit „Los!“.',
      );
    }
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung.');

    expect(
      bankBeutelStuecke(),
      stufe.beutelStuecke,
      reason:
          '$wo: Der Beutel zeigt ${MuenzReihe.kurz(stufe.angelegtCent)} als '
          '${stufe.beutelStuecke.length} Stück(e) – ohne Lesen zählbar (Tabelle 1).',
    );
    expect(bankBeutelLeer(), isFalse, reason: '$wo: Der Beutel ist nicht leer.');
    for (var i = 0; i < stufe.beutelStuecke.length; i++) {
      expect(
        bankMuenzeTippbar(i),
        isFalse,
        reason: '$wo: Im Intro lässt sich Münze $i nicht antippen.',
      );
    }
    expect(bankAngelegtLeer(), isTrue, reason: '$wo: In der Erde liegt noch nichts.');
    expect(bankBaumStufe(), 0, reason: '$wo: Das Bäumchen ist ein Setzling.');
    expect(
      bankZinsPlatzhalterDa(),
      isTrue,
      reason: '$wo: Die Zins-Karte zeigt den Platzhalter mit Fragezeichen – hier kommt noch etwas.',
    );
    expect(bankZinsenDa(), isFalse, reason: '$wo: Noch keine Zinsen.');
    expect(bankFruchtBild(), isNull, reason: '$wo: Noch keine Frucht auf der Zins-Karte.');
    final tage = bankTage();
    expect(
      tage.tage,
      stufe.spardauer,
      reason: '$wo: Die Tages-Reihe zeigt ${stufe.spardauer} Tage (Tabelle 1: Spardauer).',
    );
    expect(tage.voll, 0, reason: '$wo: Noch ist kein Tag vergangen.');
    expect(tage.tippen, 0, reason: '$wo: Noch kein Tag mit Tipphand.');

    final demo = assetNamenIn(find.byKey(const Key('bank_demo')));
    for (final bild in const ['baeumchen_0', 'baeumchen_3', 'sonne']) {
      expect(
        demo,
        contains(bild),
        reason: '$wo: Die Bild-Demo zeigt „$bild“ (gelesen: $demo).',
      );
    }
    return satz;
  }

  /// Prüft, dass die Bäumchen-Bank ohne Lesen spielbar ist: keine Tastatur;
  /// jeder Knopf, der gerade steht, trägt ein Bild; Beutel, angelegtes Geld
  /// und Zinsen stehen als Münz-Reihen (oder Platzhalter) da; Bäumchen,
  /// Geldbeutel, Sonne, Frucht und die Demo sind Bilder; Szene, Tages-Reihe
  /// und Demo kommen bis Stufe 2 ganz ohne Text aus, ab Stufe 3 stehen dort
  /// nur Ziffern; auf dem ganzen Bildschirm steht kein Rechenausdruck.
  void pruefeBankOhneLesen({required BankStufeWerte stufe, required String wo}) {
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
      'bank_los',
      'bank_tag',
      'bank_ernten',
      'bank_tag_gedaempft',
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
    // Beträge als Münzen oder Platzhalter.
    for (final schluessel in const ['bank_beutel', 'bank_angelegt', 'bank_zinsen', 'bank_zinsen_platzhalter']) {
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
    // Bäumchen, Geldbeutel, Demo sind Bilder; die Frucht, sobald sie da ist.
    for (final schluessel in const ['bank_baeumchen_bild', 'bank_demo']) {
      expect(
        assetNamenIn(find.byKey(Key(schluessel))),
        isNotEmpty,
        reason: '$wo: „$schluessel“ ist ein Bild.',
      );
    }
    // Der Geldbeutel trägt den Schlüssel selbst (das Bild ist das Widget).
    expect(
      tester.widget(find.byKey(const Key('bank_geldsack'))),
      isA<Image>(),
      reason: '$wo: „bank_geldsack“ ist ein Bild.',
    );
    if (sichtbar('bank_frucht')) {
      expect(
        bankFruchtBild(),
        bankFruchtName,
        reason: '$wo: Die Frucht auf der Zins-Karte ist ein Bild.',
      );
    }
    if (sichtbar('belohnung')) {
      expect(
        bankAbzeichenBild(),
        bankFruchtName,
        reason: '$wo: Das Abzeichen der Belohnung ist die Frucht als Bild.',
      );
    }
    // Szene, Tages-Reihe und Demo: ohne Text (bis Stufe 2), nur Ziffern (ab Stufe 3).
    for (final schluessel in const ['bank_szene', 'bank_tage', 'bank_demo']) {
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
              of: find.byKey(const Key('ort_screen_baeumchenBank')),
              matching: find.byType(Text),
            )
            .evaluate()) {
      final text = (e.widget as Text).data ?? '';
      expect(
        bankRechenAusdruck.hasMatch(text),
        isFalse,
        reason: '$wo: Auf dem Bildschirm steht kein Rechenausdruck („$text“).',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Was unter einem aktiven `IgnorePointer` steht (der gedämpfte Sonnen-Knopf,
  /// solange noch Geld im Beutel liegt), ist abgeschaltet und kein Touch-Ziel –
  /// es muss nur untreffbar sein; alles andere muss vollständig auf dem
  /// Bildschirm liegen, an der Mitte treffbar sein und ≥ 48 dp messen.
  /// Überlappung nur erlaubt, wenn das eine Element im anderen liegt
  /// (Vorfahre und Nachfahre) und vollständig enthalten ist.
  void pruefeBankLayout(String wo, {Finder? bereich}) {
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
  // Schritte: Los, Münzen, Tage, zu frühes Ernten, Ernten, Nochmal, Weiter
  // -------------------------------------------------------------------------

  /// Das Kind tippt „Los!“: Das Anlegen beginnt – die Münzen im Beutel sind
  /// tippbar, der Sonnen-Knopf steht gedämpft (nicht tippbar), „Los!“ ist weg.
  Future<void> bankLosTippen({required String wo}) async {
    expect(bankKnopfLabel('bank_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    await tippen('bank_los');
    expect(sichtbar('bank_los'), isFalse, reason: '$wo: „Los!“ ist weg.');
    expect(bankMuenzeTippbar(0), isTrue, reason: '$wo: Die erste Münze im Beutel ist tippbar.');
    expect(sichtbar('bank_tag_wartet'), isTrue, reason: '$wo: Der Sonnen-Knopf steht gedämpft da – erst das Geld, dann die Tage.');
    expect(bankKnopfAktiv('bank_tag_gedaempft'), isFalse, reason: '$wo: Der gedämpfte Sonnen-Knopf ist nicht tippbar.');
    expect(sichtbar('bank_tag'), isFalse, reason: '$wo: Der Tages-Knopf ist noch nicht da.');
    expect(sichtbar('bank_ernten'), isFalse, reason: '$wo: „Ernten“ ist noch nicht da.');
    expect(bankAngelegtLeer(), isTrue, reason: '$wo: In der Erde liegt noch nichts.');
  }

  /// Das Kind legt die [nr]. Münze (1-basiert) in die Erde: Das Stück
  /// verschwindet aus dem Beutel, das angelegte Geld wächst um dieses Stück,
  /// Kosmo zählt mit ([nr] < alle) oder sagt, dass alles liegt und der erste
  /// Tag kommen kann ([nr] = alle). Mit der letzten Münze: Beutel leer mit
  /// Häkchen, der Tages-Knopf ist frei, „Ernten“ steht da, die Tipphand
  /// zeigt auf Tag 1.
  Future<void> bankMuenzeAnlegen(
    BankStufeWerte stufe, {
    required int nr,
    required String wo,
  }) async {
    final stuecke = stufe.beutelStuecke;
    expect(nr, inInclusiveRange(1, stuecke.length), reason: '$wo: Münze $nr von ${stuecke.length}.');
    expect(
      bankBeutelStuecke(),
      stuecke.skip(nr - 1).toList(),
      reason: '$wo: Vor dem Tipp liegen noch ${stuecke.length - nr + 1} Stück(e) im Beutel.',
    );
    expect(bankMuenzeTippbar(0), isTrue, reason: '$wo: Die nächste Münze ist tippbar.');
    final zuvor = gesprochen.length;
    await tippen('bank_beutel_muenze_0');
    final angelegt = stuecke.take(nr).toList();
    final angelegtCent = angelegt.fold(0, (a, b) => a + b);
    expect(
      bankBeutelStuecke(),
      stuecke.skip(nr).toList(),
      reason: '$wo: Nach dem Tipp liegen noch ${stuecke.length - nr} Stück(e) im Beutel.',
    );
    expect(
      bankAngelegtStuecke(),
      angelegt,
      reason: '$wo: In der Erde liegen jetzt $angelegt – so, wie das Kind sie gezählt hat.',
    );
    expect(
      bankAngelegtCent(),
      angelegtCent,
      reason: '$wo: Das angelegte Geld ist auf ${MuenzReihe.kurz(angelegtCent)} gewachsen.',
    );
    expect(
      bankZifferIn(find.byKey(const Key('bank_angelegt'))),
      stufe.mitZiffer ? MuenzReihe.kurz(angelegtCent) : null,
      reason: '$wo: ${stufe.mitZiffer ? 'Die Ziffer steht ab Stufe 3 daneben.' : 'Bis Stufe 2 steht keine Ziffer daneben – nur Münzen.'}',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    if (nr < stuecke.length) {
      expect(
        satz,
        KosmoTexte.bankMuenzeGelegt(angelegtCent, stuecke.length - nr),
        reason: '$wo: Kosmo zählt mit, wie viel schon in der Erde liegt („$satz“).',
      );
      expect(
        bankKnopfAktiv('bank_tag_gedaempft'),
        isFalse,
        reason: '$wo: Der Sonnen-Knopf bleibt gedämpft – noch liegt Geld im Beutel.',
      );
      expect(sichtbar('bank_tag'), isFalse, reason: '$wo: Der Tages-Knopf ist noch nicht frei.');
      expect(sichtbar('bank_ernten'), isFalse, reason: '$wo: „Ernten“ ist noch nicht da.');
      expect(bankBeutelLeer(), isFalse, reason: '$wo: Der Beutel ist nicht leer.');
      expect(bankTage().tippen, 0, reason: '$wo: Noch kein Tag mit Tipphand.');
    } else {
      expect(
        satz,
        KosmoTexte.bankGeldAngelegt(angelegtCent),
        reason: '$wo: Kosmo sagt, dass alles in der Erde liegt und ein Tag vergehen kann („$satz“).',
      );
      expect(
        satz.toLowerCase(),
        contains('sonne'),
        reason: '$wo: Kosmo weist auf die Sonne als Tages-Knopf („$satz“).',
      );
      expect(bankBeutelLeer(), isTrue, reason: '$wo: Der Beutel ist leer und zeigt das Häkchen.');
      expect(bankMuenzeTippbar(0), isFalse, reason: '$wo: Keine Münze mehr im Beutel.');
      expect(sichtbar('bank_tag_wartet'), isFalse, reason: '$wo: Der gedämpfte Sonnen-Knopf ist weg.');
      expect(bankKnopfAktiv('bank_tag'), isTrue, reason: '$wo: Der Tages-Knopf (Sonne) ist frei.');
      expect(bankKnopfAktiv('bank_ernten'), isTrue, reason: '$wo: „Ernten“ steht da.');
      final tage = bankTage();
      expect(tage.voll, 0, reason: '$wo: Noch ist kein Tag vergangen.');
      expect(tage.tippen, 1, reason: '$wo: Die Tipphand zeigt auf Tag 1.');
    }
    expect(
      bankBaumStufe(),
      0,
      reason: '$wo: Vor dem ersten Tag bleibt das Bäumchen ein Setzling.',
    );
  }

  /// Das Kind tippt die Sonne: Der [tagDanach]. Spieltag ist vergangen – das
  /// Bäumchen ist gewachsen (nie kleiner), die Tages-Reihe zählt, Kosmo sagt
  /// den Tag ([tagDanach] < Spardauer) oder dass die Früchte reif sind
  /// ([tagDanach] = Spardauer). Mit dem letzten Tag: Zins-Karte mit der
  /// Frucht und den Zinsen der Stufe als Münzen (ab Stufe 3 mit Ziffer), kein
  /// Tages-Knopf mehr, nur noch „Ernten“.
  Future<void> bankTagTippen(
    BankStufeWerte stufe, {
    required int tagDanach,
    required String wo,
  }) async {
    expect(tagDanach, inInclusiveRange(1, stufe.spardauer), reason: '$wo: Tag $tagDanach von ${stufe.spardauer}.');
    expect(bankKnopfAktiv('bank_tag'), isTrue, reason: '$wo: Der Tages-Knopf ist frei.');
    final stufeDavor = bankBaumStufe();
    final tageDavor = bankTage();
    expect(tageDavor.voll, tagDanach - 1, reason: '$wo: Vor dem Tipp sind ${tagDanach - 1} Tage vergangen.');
    final zuvor = gesprochen.length;
    await tippen('bank_tag');
    final satz = zuletztGesprochen();
    pruefeKosmoSpricht(zuvor, wo: wo);
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    final tage = bankTage();
    expect(tage.tage, stufe.spardauer, reason: '$wo: Die Tages-Reihe zeigt weiter ${stufe.spardauer} Tage.');
    expect(tage.voll, tagDanach, reason: '$wo: $tagDanach Tages-Stern(e) sind voll.');
    final stufeDanach = bankBaumStufe();
    expect(
      stufeDanach,
      greaterThanOrEqualTo(stufeDavor),
      reason: '$wo: Das Bäumchen ist nicht kleiner geworden ($stufeDavor → $stufeDanach).',
    );
    if (tagDanach < stufe.spardauer) {
      expect(
        satz,
        KosmoTexte.bankTagVergegangen(tagDanach, stufe.spardauer - tagDanach),
        reason: '$wo: Kosmo sagt den Tag und die Tage bis zur Reife („$satz“).',
      );
      expect(tage.tippen, tagDanach + 1, reason: '$wo: Die Tipphand zeigt auf Tag ${tagDanach + 1}.');
      expect(
        stufeDanach,
        lessThan(3),
        reason: '$wo: Vor der Spardauer hängen noch keine Früchte – die Zinsen kommen am Ende.',
      );
      expect(bankZinsenDa(), isFalse, reason: '$wo: Noch keine Zins-Karte.');
      expect(bankZinsPlatzhalterDa(), isTrue, reason: '$wo: Der Platzhalter bleibt.');
      expect(bankKnopfAktiv('bank_tag'), isTrue, reason: '$wo: Der Tages-Knopf bleibt frei.');
      expect(bankKnopfAktiv('bank_ernten'), isTrue, reason: '$wo: „Ernten“ steht weiter da.');
    } else {
      expect(
        satz,
        KosmoTexte.bankFruechteReif(stufe.zinsenCent),
        reason: '$wo: Kosmo sagt, dass die Früchte als Zinsen reif sind („$satz“).',
      );
      expect(tage.tippen, 0, reason: '$wo: Kein Tag mehr mit Tipphand – die Spardauer ist um.');
      expect(stufeDanach, 3, reason: '$wo: Das Bäumchen trägt die Früchten (Stufe 3).');
      expect(stufeDanach, greaterThan(0), reason: '$wo: Das Bäumchen ist seit dem Setzling gewachsen.');
      expect(bankZinsenDa(), isTrue, reason: '$wo: Die Zins-Karte mit den Früchten steht da.');
      expect(bankZinsPlatzhalterDa(), isFalse, reason: '$wo: Der Platzhalter ist weg.');
      expect(bankFruchtBild(), bankFruchtName, reason: '$wo: Die Frucht ist als Bild zu sehen.');
      expect(
        bankZinsStuecke(),
        stufe.zinsStuecke,
        reason: '$wo: Die Zinsen stehen als ${stufe.zinsStuecke} – die Stücke der Stufe (Tabelle 1: +${MuenzReihe.kurz(stufe.zinsenCent)}).',
      );
      expect(bankZinsenCent(), stufe.zinsenCent, reason: '$wo: Die Zinsen sind ${MuenzReihe.kurz(stufe.zinsenCent)} (Tabelle 1).');
      expect(
        bankZinsenZiffer(),
        stufe.mitZiffer ? MuenzReihe.kurz(stufe.zinsenCent) : null,
        reason: '$wo: ${stufe.mitZiffer ? 'Ab Stufe 3 steht die Ziffer daneben.' : 'Bis Stufe 2 keine Ziffer – nur Münzen.'}',
      );
      expect(bankAngelegtCent(), stufe.angelegtCent, reason: '$wo: Das angelegte Geld liegt weiter in der Erde.');
      expect(bankKnopfAktiv('bank_tag'), isFalse, reason: '$wo: Der Tages-Knopf ist weg – die Spardauer ist um.');
      expect(bankKnopfAktiv('bank_ernten'), isTrue, reason: '$wo: Nur noch „Ernten“ steht da.');
    }
  }

  /// Das Kind erntet zu früh (vor dem letzten Tag): Das Bäumchen wackelt
  /// (eine freundliche Bewegung, kein Vorwurf), Kosmo erklärt ohne Vorwurf,
  /// dass das Geld Zeit braucht, keine Belohnung, keine Zinsen, der
  /// Platzhalter bleibt, die Tage laufen weiter (Tages-Knopf weiter frei).
  Future<void> bankZuFruehErnten({required String wo}) async {
    expect(bankKnopfAktiv('bank_ernten'), isTrue, reason: '$wo: „Ernten“ steht da.');
    expect(bankZinsenDa(), isFalse, reason: '$wo: Noch keine Früchte.');
    expect(bankZinsPlatzhalterDa(), isTrue, reason: '$wo: Der Platzhalter steht.');
    final stufeDavor = bankBaumStufe();
    final tageDavor = bankTage();
    final vorher = tester.getRect(bankBaumBild());
    final zuvor = gesprochen.length;
    await tester.tap(find.byKey(const Key('bank_ernten')));
    await tester.pump();
    var wackelt = false;
    for (var frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 60));
      final rect = tester.getRect(bankBaumBild());
      if ((rect.left - vorher.left).abs() > 0.5) wackelt = true;
    }
    await tester.pumpAndSettle();
    expect(
      wackelt,
      isTrue,
      reason: '$wo: Das Bäumchen wackelt – ohne Lesen sieht das Kind: noch nicht.',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      satz,
      KosmoTexte.bankZuFrueh,
      reason: '$wo: Kosmo erklärt, dass das Geld Zeit braucht („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht, ohne Vorwurf („$satz“).',
    );
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Zu frühes Ernten bringt keine Belohnung.');
    expect(bankZinsenDa(), isFalse, reason: '$wo: Keine Zinsen – die Früchte waren nicht reif.');
    expect(bankZinsPlatzhalterDa(), isTrue, reason: '$wo: Der Platzhalter bleibt stehen.');
    expect(bankBaumStufe(), stufeDavor, reason: '$wo: Das Bäumchen bleibt in seiner Stufe.');
    final tage = bankTage();
    expect(tage.voll, tageDavor.voll, reason: '$wo: Die Zahl der vergangenen Tage ist unverändert.');
    expect(tage.tippen, tageDavor.tippen, reason: '$wo: Die Tipphand zeigt weiter auf denselben Tag.');
    expect(bankKnopfAktiv('bank_tag'), isTrue, reason: '$wo: Der Tages-Knopf bleibt frei – die Tage laufen weiter.');
    expect(bankKnopfAktiv('bank_ernten'), isTrue, reason: '$wo: „Ernten“ bleibt da – der nächste Versuch kommt später.');
    expect(dateiBank(), isNull, reason: '$wo: Nichts ist in den Spielstand geschrieben – der Ort ist nicht geschafft.');
  }

  /// Das Bild des Bäumchens (unter dem Wackler – so wird eine Bewegung
  /// sichtbar).
  Finder bankBaumBild() => find
      .descendant(
        of: find.byKey(const Key('bank_baeumchen_bild')),
        matching: find.byType(Image),
      )
      .first;

  /// Das Kind erntet mit reifen Früchten: Die Belohnung erscheint.
  Future<void> bankErnten({required String wo}) async {
    expect(bankZinsenDa(), isTrue, reason: '$wo: Die Früchte sind reif.');
    expect(bankKnopfAktiv('bank_ernten'), isTrue, reason: '$wo: „Ernten“ steht da.');
    await tippen('bank_ernten');
    expect(
      sichtbar('belohnung'),
      isTrue,
      reason: '$wo: Nach dem Ernten steht die Belohnung.',
    );
  }

  /// Die Belohnung der Bäumchen-Bank: Titel „Früchte geerntet!“, [sterne]
  /// volle Sterne, die Frucht als Abzeichen, Kosmo sagt per Sprachausgabe die
  /// geernteten Zinsen und das gewachsene Geld der Stufe (Tabelle 1) –
  /// kindgerecht; unter der Belohnung lässt sich nichts antippen; der Ort
  /// steht mit [sterne] Sternen in der Datei.
  Future<void> pruefeBankBelohnung(
    BankStufeWerte stufe, {
    required int sterne,
    required String wo,
  }) async {
    expect(sichtbar('belohnung'), isTrue, reason: '$wo: Die Belohnung steht.');
    expect(
      bankBelohnungsTitel(),
      'Früchte geerntet!',
      reason: '$wo: Die Belohnung heißt „Früchte geerntet!“.',
    );
    expect(
      belohnungsSterne(),
      sterne,
      reason: '$wo: Die Belohnung zeigt $sterne volle Stern(e).',
    );
    expect(
      bankAbzeichenBild(),
      bankFruchtName,
      reason: '$wo: Das Abzeichen der Belohnung ist die Frucht – auch in der Feier ohne Lesen erkennbar.',
    );
    for (final schluessel in const ['bank_los', 'bank_tag', 'bank_ernten']) {
      expect(
        bankKnopfAktiv(schluessel),
        isFalse,
        reason: '$wo: Unter der Belohnung lässt sich „$schluessel“ nicht antippen.',
      );
    }
    final satz = KosmoTexte.bankFertig(stufe.zinsenCent, stufe.angelegtCent + stufe.zinsenCent);
    expect(
      zuletztGesprochen(),
      satz,
      reason: '$wo: Kosmo sagt den Satz der Ernte („$satz“).',
    );
    expect(
      sprache.hatGesprochen(satz),
      isTrue,
      reason: '$wo: Der Satz ist an die Sprachausgabe gegangen.',
    );
    expect(
      satz.toLowerCase(),
      contains('zinsen'),
      reason: '$wo: Kosmo nennt die Früchte „Zinsen“ – das Geld ist gewachsen („$satz“).',
    );
    expect(
      satz,
      contains(bankZinsWorte(stufe.zinsenCent)),
      reason: '$wo: Kosmo nennt die Zinsen der Stufe in Worten („$satz“).',
    );
    expect(
      satz,
      contains(bankZinsWorte(stufe.angelegtCent + stufe.zinsenCent)),
      reason: '$wo: Kosmo nennt das gewachsene Geld in Worten („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    pruefeBlaseVollstaendig(wo);
    await warteAufDatei(
      (d) => dateiBank()?['geschafft'] == true && dateiBank()?['sterne'] == sterne,
      'Der geschaffte Fortschritt der Bäumchen-Bank',
    );
    expect(
      dateiBank(),
      {'geschafft': true, 'sterne': sterne},
      reason: '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
  }

  /// „Nochmal“ in der Belohnung: eine frische Sitzung – der Beutel ist voll,
  /// die Erde leer, das Bäumchen ein Setzling, die Zins-Karte der
  /// Platzhalter, die Tages-Reihe leer; die Münzen sind gleich tippbar (kein
  /// „Los!“); Kosmo sagt den Neustart.
  Future<void> bankBelohnungNochmal(BankStufeWerte stufe, {required String wo}) async {
    final zuvor = gesprochen.length;
    await tippen('belohnung_nochmal_button');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: „Nochmal“ schließt die Belohnung.');
    expect(
      bankBeutelStuecke(),
      stufe.beutelStuecke,
      reason: '$wo: Der Beutel ist wieder voll – alles auf Anfang.',
    );
    expect(bankBeutelLeer(), isFalse, reason: '$wo: Kein Häkchen – das Geld liegt wieder im Beutel.');
    expect(bankMuenzeTippbar(0), isTrue, reason: '$wo: Die erste Münze ist gleich tippbar – die neue Runde beginnt im Anlegen.');
    expect(sichtbar('bank_los'), isFalse, reason: '$wo: Kein „Los!“ – die neue Runde beginnt direkt.');
    expect(bankAngelegtLeer(), isTrue, reason: '$wo: In der Erde liegt nichts.');
    expect(bankBaumStufe(), 0, reason: '$wo: Das Bäumchen ist wieder ein Setzling.');
    expect(bankZinsenDa(), isFalse, reason: '$wo: Keine Zinsen.');
    expect(bankZinsPlatzhalterDa(), isTrue, reason: '$wo: Der Platzhalter steht wieder.');
    final tage = bankTage();
    expect(tage.voll, 0, reason: '$wo: Kein Tag vergangen.');
    expect(tage.tippen, 0, reason: '$wo: Keine Tipphand.');
    expect(sichtbar('bank_tag_wartet'), isTrue, reason: '$wo: Der Sonnen-Knopf steht wieder gedämpft.');
    pruefeKosmoSpricht(zuvor, wo: wo);
    expect(
      zuletztGesprochen(),
      KosmoTexte.bankNochmal,
      reason: '$wo: Kosmo ruft zum neuen Durchlauf.',
    );
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf der
  /// Zinsinsel steht, die Bäumchen-Bank-Kachel Häkchen und [sterne] Sterne
  /// trägt, das HUD die Sterne zählt ([weitereSterne] früherer Erfolge dieser
  /// Sitzung), der Fortschritt in der Datei auf dem Gerät steht und der
  /// Herzstern gesperrt bleibt (die Zinsinsel ist noch nicht abgeschlossen).
  Future<void> bankWeiterZurKachel({
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_baeumchenBank')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt die Bäumchen-Bank.',
    );
    expect(
      find.text('Zinsinsel'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf die Zinsinsel.',
    );
    await levelFeierWegWennDa();
    expect(
      hakenDerKachel('baeumchenBank'),
      isTrue,
      reason: '$wo: Die Kachel „Bäumchen-Bank“ trägt das Häkchen (Ort geschafft).',
    );
    expect(
      sterneDerKachel('baeumchenBank'),
      sterne,
      reason: '$wo: Die Bäumchen-Bank-Kachel zeigt $sterne Sterne.',
    );
    expect(
      hudSterne(),
      hudSterneDavor + sterne + weitereSterne,
      reason:
          '$wo: Das HUD zählt die $sterne neuen Sterne'
          '${weitereSterne > 0 ? ' und die $weitereSterne vom ersten Erfolg' : ''}.',
    );
    await warteAufDatei(
      (d) => dateiBank()?['geschafft'] == true && dateiBank()?['sterne'] == sterne,
      'Der geschaffte Fortschritt der Bäumchen-Bank',
    );
    expect(
      dateiBank(),
      {'geschafft': true, 'sterne': sterne},
      reason: '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    expect(
      dateiGeschaffteOrte(WeltId.zinsinsel),
      {'baeumchenBank'},
      reason: '$wo: In der Datei ist auf der Zinsinsel nur die Bäumchen-Bank geschafft.',
    );
    expect(
      schlossAn(7),
      findsOneWidget,
      reason: '$wo: Der Herzstern bleibt gesperrt – die Zinsinsel ist noch nicht abgeschlossen.',
    );
    pruefeBankLayout('$wo (Zinsinsel nach dem Spiel)');
  }
}

/// Ein Geldbetrag in Worten, wie Kosmo ihn sagt: ganze Euro als „2 Euro“.
String bankZinsWorte(int cent) => '${cent ~/ 100} Euro';
