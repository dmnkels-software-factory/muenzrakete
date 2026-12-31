import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show pumpeFuerGolden;
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP1 (Issue „Sechs neue Welten mit 18
/// Minispielen“): Wunschmond betreten und Eisdiele spielen.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]). Dazu kommen die Schritte und Maße,
/// die AP1 braucht:
///
/// - [standNurErsteWelt]: ein Spielstand im Format der App mit Fortschritt
///   **nur in der ersten Welt** – der „bestehende Spielstand“ des ersten
///   Akzeptanzkriteriums.
/// - [SechsWeltenAp1Schritte.wunschmondBetreten]: der Wunschmond ist frei und
///   wird angetippt; [SechsWeltenAp1Schritte.eisdieleOeffnen]: die Kachel
///   öffnet die Eisdiele.
/// - [SechsWeltenAp1Schritte.eisdieleAnzeige]: was ein Kind in der Eisdiele
///   sieht – Tage als Symbole, Preise als Münzen (ab Stufe 3 mit Ziffer),
///   Gespartes im Schwein – gelesen vom Bildschirm, nicht aus dem Spielzustand.
/// - Für AK4/AK5 (`sechs_welten_ap1_eisdiele_test.dart`): das Tippen der
///   Entscheidungs-Knöpfe ([SechsWeltenAp1Schritte.eisdieleEntscheiden]), die
///   vollen Sterne der Belohnung ([SechsWeltenAp1Schritte.belohnungsSterne]),
///   der Abgleich Sprachausgabe/Blase ([SechsWeltenAp1Schritte.pruefeKosmoSpricht])
///   und das Geschenk-Bild des Wunschs ([SechsWeltenAp1Schritte.wunschTraegtBild]).
///
/// Die Maße selbst (fünf Tage / Eis 1 € / Wunsch 4 € … je Altersstufe) stehen
/// in [eisdieleWerteJeStufe] – sie kommen aus Tabelle 1 der Spezifikation.

/// Orts-IDs des Wunschmonds in Anzeige-Reihenfolge (Welt-Katalog der
/// Spezifikation: Eisdiele, Sparschwein-Rennen, Wunschliste).
const List<String> wunschmondOrte = ['eisdiele', 'sparschweinRennen', 'wunschliste'];

/// Die Werte der Eisdiele je Altersstufe aus Tabelle 1 der Spezifikation
/// (Spalten 1–3 auf die drei Altersstufen der App: 6–7, 8–9, 10 Jahre), mit
/// dem Tag, ab dem der große Wunsch erscheint (halbe Rundenzahl, aufgerundet
/// – Annahme der Spezifikation).
typedef EisdieleStufeWerte = ({
  int alter,
  int tage,
  int eisCent,
  int wunschCent,
  int wunschAbTag,
  bool mitZiffer,
});

const List<EisdieleStufeWerte> eisdieleWerteJeStufe = [
  (
    alter: 7,
    tage: 5,
    eisCent: 100,
    wunschCent: 400,
    wunschAbTag: 3,
    mitZiffer: false,
  ),
  (
    alter: 9,
    tage: 6,
    eisCent: 100,
    wunschCent: 500,
    wunschAbTag: 3,
    mitZiffer: false,
  ),
  (
    alter: 10,
    tage: 8,
    eisCent: 200,
    wunschCent: 600,
    wunschAbTag: 4,
    mitZiffer: true,
  ),
];

/// Ein Spielstand im Format der App mit Fortschritt **nur in der ersten
/// Welt**: [ersteWelt] bildet Orts-ID → beste Sternzahl (fehlende Orte sind
/// offen); keine neue Welt hat einen Eintrag. Weitere Felder wie im
/// Spielstand eines Kindes, das schon gespielt hat.
Map<String, Object?> standNurErsteWelt({
  required int alter,
  required Map<String, int> ersteWelt,
  int sterne = 0,
  int xp = 0,
  int taschengeldCent = 200,
}) => GameState(
  character: const Character(),
  alter: alter,
  sterne: sterne,
  xp: xp,
  taschengeldCent: taschengeldCent,
  fortschritt: {
    WeltId.welt1: {
      for (final eintrag in ersteWelt.entries)
        eintrag.key: OrtFortschritt(geschafft: true, sterne: eintrag.value),
    },
  },
).toJson();

/// Was ein Kind in der Eisdiele sieht.
typedef EisdieleAnzeige = ({
  /// Zahl der Tages-Symbole in der Kopfzeile (= Rundenzahl).
  int tage,

  /// Der laufende Spieltag (1-basiert; 0, bevor „Los!“ getippt wurde oder
  /// nach dem Ende).
  int laufenderTag,

  /// Preis des Eises als Summe der Münzen auf der Karte (Cent).
  int eisCent,

  /// Preis des Eises als Ziffer daneben („2 €“); `null` ohne Ziffer.
  String? eisZiffer,

  /// Ist der große Wunsch schon erschienen?
  bool wunschSichtbar,

  /// Preis des großen Wunschs als Münzsumme (Cent); `null`, solange er
  /// nicht erschienen ist.
  int? wunschCent,

  /// Preis des Wunschs als Ziffer; `null` ohne Ziffer oder ohne Wunsch.
  String? wunschZiffer,

  /// Das Gesparte im Sparschwein als Münzsumme (Cent).
  int gespartCent,

  /// Zeigt das Sparschwein den Platzhalter „noch nichts“?
  bool gespartLeer,
});

/// Die Schritte und Lesungen der AP1-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp1Schritte on Ap5Lauf {
  /// Die Sterne im HUD der Übersicht (Zahl neben dem Stern-Symbol).
  int hudSterne() => int.parse(
    tester.widget<Text>(find.byKey(const Key('hud_sterne_zahl'))).data!,
  );

  Finder ortKachel(String ort) => find.byKey(Key('ort_karte_$ort'));

  /// Trägt die Kachel des Orts [ort] das grüne Häkchen (Ort geschafft)?
  bool hakenDerKachel(String ort) => find
      .descendant(of: ortKachel(ort), matching: find.byKey(const Key('ort_haken')))
      .evaluate()
      .isNotEmpty;

  /// Zahl der vollen Sterne auf der Kachel des Orts [ort] (0–3).
  int sterneDerKachel(String ort) => [
    for (var i = 0; i < OrtFortschritt.maxSterne; i++)
      if (find.descendant(of: ortKachel(ort), matching: find.byKey(Key('ort_stern_voll_$i'))).evaluate().isNotEmpty) i,
  ].length;

  /// Tippt den Knopf mit dem Schlüssel [schluessel] an und wartet, bis der
  /// Bildschirm ruhig steht.
  Future<void> tippen(String schluessel) async {
    expect(
      find.byKey(Key(schluessel)),
      findsOneWidget,
      reason: 'Der Knopf „$schluessel“ steht auf dem Bildschirm.',
    );
    await tester.tap(find.byKey(Key(schluessel)));
    await tester.pumpAndSettle();
  }

  /// Betritt den Wunschmond wie ein Kind: Der Planet an Stelle 2 trägt kein
  /// Schloss (freigeschaltet), das Kind tippt ihn an. Liefert Kosmos Satz.
  Future<String> wunschmondBetreten({required String wo}) async {
    expect(
      schlossAn(2),
      findsNothing,
      reason: '$wo: Der Wunschmond ist freigeschaltet – kein Schloss.',
    );
    final zuvor = gesprochen.length;
    await planetAntippen(2);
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
      find.text('Wunschmond'),
      findsOneWidget,
      reason: '$wo: Unter der Planeten-Reihe steht der Name „Wunschmond“ – '
          'der Planet ist betreten.',
    );
    for (final ort in wunschmondOrte) {
      expect(
        ortKachel(ort),
        findsOneWidget,
        reason: '$wo: Der Wunschmond zeigt den Ort „$ort“.',
      );
    }
    return satz;
  }

  /// Öffnet die Eisdiele über ihre Kachel und wartet, bis der Screen steht.
  Future<void> eisdieleOeffnen({required String wo}) async {
    expect(
      ortKachel('eisdiele'),
      findsOneWidget,
      reason: '$wo: Die Kachel der Eisdiele steht auf dem Bildschirm.',
    );
    await tester.tap(ortKachel('eisdiele'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_eisdiele')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Eisdiele öffnet das Spiel.',
    );
  }

  /// Summe der Münzen (Cent) in [bereich] – die Münz-Reihe eines Preises
  /// oder des Gesparten, wie das Kind sie zählt.
  int muenzenCentIn(Finder bereich) {
    var summe = 0;
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      summe += tester.widget<GeldStueckWidget>(muenze).cent;
    }
    return summe;
  }

  /// Die Ziffer („2 €“) neben der Münz-Reihe in [bereich]; `null` ohne.
  String? zifferIn(Finder bereich) {
    final ziffer = find.descendant(
      of: bereich,
      matching: find.byKey(const Key('muenz_reihe_ziffer')),
    );
    if (ziffer.evaluate().isEmpty) return null;
    return tester.widget<Text>(ziffer).data;
  }

  /// Zeigt die Münz-Reihe in [bereich] den Platzhalter „noch nichts“?
  bool _muenzReiheLeerIn(Finder bereich) => find
      .descendant(of: bereich, matching: find.byKey(const Key('muenz_reihe_leer')))
      .evaluate()
      .isNotEmpty;

  /// Die Zahl der Tages-Symbole in der Kopfzeile und der laufende Tag (das
  /// Symbol mit der Tipphand).
  ({int tage, int laufenderTag}) _tage() {
    var tage = 0;
    var laufend = 0;
    for (var i = 1; ; i++) {
      final symbol = find.byKey(Key('eisdiele_tag_$i'));
      if (symbol.evaluate().isEmpty) break;
      tage++;
      if (tester.widget<SymbolBild>(symbol).symbol == Symbol.tippen) laufend = i;
    }
    return (tage: tage, laufenderTag: laufend);
  }

  /// Liest die Eisdiele vom Bildschirm: Tage, Preise, Gespartes.
  EisdieleAnzeige eisdieleAnzeige() {
    final tage = _tage();
    final eis = find.byKey(const Key('eisdiele_eis'));
    final wunsch = find.byKey(const Key('eisdiele_wunsch'));
    final gespart = find.byKey(const Key('eisdiele_gespart'));
    final wunschDa = wunsch.evaluate().isNotEmpty;
    return (
      tage: tage.tage,
      laufenderTag: tage.laufenderTag,
      eisCent: muenzenCentIn(eis),
      eisZiffer: zifferIn(eis),
      wunschSichtbar: wunschDa,
      wunschCent: wunschDa ? muenzenCentIn(wunsch) : null,
      wunschZiffer: wunschDa ? zifferIn(wunsch) : null,
      gespartCent: muenzenCentIn(gespart),
      gespartLeer: _muenzReiheLeerIn(gespart),
    );
  }

  /// Prüft, dass die Eisdiele ohne Lesen spielbar ist: keine Tastatur, und
  /// jeder Knopf, der gerade steht, trägt ein Bild (Eis, Sparschwein,
  /// Spielsymbol) neben seinem Wort; die Preise stehen als Münzen da.
  void pruefeEisdieleOhneLesen({required String wo}) {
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
      'eisdiele_los',
      'eisdiele_eis_kaufen',
      'eisdiele_sparen',
      'eisdiele_nochmal',
    ]) {
      final knopf = find.byKey(Key(schluessel));
      if (knopf.evaluate().isEmpty) continue;
      knoepfe++;
      expect(
        find.descendant(of: knopf, matching: find.byType(Image)),
        findsWidgets,
        reason: '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen '
            'erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    // Der Eis-Preis steht immer als Münzen da; das Gesparte als Münzen oder
    // – noch nichts gespart – als Platzhalter „noch nichts“ (leerer Stern).
    expect(
      find.descendant(
        of: find.byKey(const Key('eisdiele_eis')),
        matching: find.byType(GeldStueckWidget),
      ),
      findsWidgets,
      reason: '$wo: Auf der Karte „eisdiele_eis“ steht der Preis als Münzen.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('eisdiele_gespart')),
        matching: find.byWidgetPredicate(
          (w) => w is GeldStueckWidget || w.key == const Key('muenz_reihe_leer'),
        ),
      ),
      findsWidgets,
      reason: '$wo: Auf der Karte „eisdiele_gespart“ steht das Gesparte als '
          'Münzen oder als Platzhalter „noch nichts“ – ohne Text.',
    );
  }

  /// Löst die Grafiken auf dem Bildschirm auf (Bilder sind otherwise leer in
  /// Fotos und Messungen).
  Future<void> bilderAufloesen() => pumpeFuerGolden(tester);

  /// Tippt in der Eisdiele einen Entscheidungs-Knopf („eisdiele_sparen“ oder
  /// „eisdiele_eis_kaufen“) und wartet, bis der Bildschirm ruhig steht.
  Future<void> eisdieleEntscheiden(String schluessel, {required String wo}) async {
    expect(
      find.byKey(Key(schluessel)),
      findsOneWidget,
      reason: '$wo: Der Knopf „$schluessel“ steht auf dem Bildschirm.',
    );
    await tester.tap(find.byKey(Key(schluessel)));
    await tester.pumpAndSettle();
  }

  /// Die vollen Sterne der Belohnung, die gerade steht (0–3).
  int belohnungsSterne() {
    var voll = 0;
    for (var i = 0; i < OrtFortschritt.maxSterne; i++) {
      final stern = find.byKey(Key('belohnung_stern_$i'));
      if (stern.evaluate().isNotEmpty &&
          tester.widget<SymbolBild>(stern).symbol == Symbol.stern) {
        voll++;
      }
    }
    return voll;
  }

  /// Kosmo hat seit [zuvor] genau einen neuen Satz gesprochen, und in der
  /// Blase steht derselbe Satz – die Sprachausgabe sagt, was das Kind liest.
  void pruefeKosmoSpricht(int zuvor, {required String wo}) {
    expect(
      gesprochen.length,
      zuvor + 1,
      reason: '$wo: Kosmo sagt genau einen neuen Satz.',
    );
    expect(
      zuletztGesprochen(),
      blasenText(),
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
    );
    pruefeBlaseVollstaendig(wo);
  }

  /// Trägt die Karte „eisdiele_wunsch“ ein Bild (Geschenk-Symbol) statt nur
  /// Text – der große Wunsch ist ohne Lesen als Geschenk zu erkennen?
  bool wunschTraegtBild() {
    final karte = find.byKey(const Key('eisdiele_wunsch'));
    if (karte.evaluate().isEmpty) return false;
    return find
        .descendant(
          of: karte,
          matching: find.byWidgetPredicate(
            (w) => w is SymbolBild && w.symbol == Symbol.geschenk,
          ),
        )
        .evaluate()
        .isNotEmpty;
  }
}
