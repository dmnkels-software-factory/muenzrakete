import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show pruefeBedienbarkeit, sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap2_kit.dart';
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP3 (Issue „Sechs neue Welten mit 18
/// Minispielen“): die Wunschliste auf dem Wunschmond.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]) und betreten den Wunschmond wie in AP1
/// ([SechsWeltenAp1Schritte.wunschmondBetreten]). Dazu kommen die Schritte und
/// Lesungen der Wunschliste:
///
/// - [wunschlisteWerteJeStufe]: Zahl der Wünsche, Preisbereich und Taschengeld
///   je Tag je Altersstufe – aus Tabelle 1 der Spezifikation (Spalten 1–3 auf
///   die drei Altersstufen der App) –, dazu die Stücke, die das Kind vom Preis
///   sieht: bis Stufe 2 zählbare 1-€-Stücke ohne Ziffer, ab Stufe 3 die
///   Euro-Stückelung (größtes Stück zuerst) mit Ziffer (Spezifikation:
///   „Preise werden als Münzreihen und Piktogramme gezeigt, ab Stufe 3
///   zusätzlich als Ziffern“).
/// - [wunschlisteTageBis]: Tage bis zum Wunsch (Preis durch Taschengeld je
///   Tag, aufgerundet) – die Zahl der Sonnen, die das Kind sieht.
/// - [SechsWeltenAp3Schritte.wunschlisteOeffnen]: Die Kachel der Wunschliste
///   ist offen (kein Schloss) und öffnet das Spiel.
/// - [SechsWeltenAp3Schritte.wunschlistePreiseAufDemTisch],
///   [SechsWeltenAp3Schritte.wunschlisteReiheVonLinks]: die Preise als
///   Münzsummen der Karten – gelesen vom Bildschirm, nicht aus dem Spielzustand;
///   die Reihenfolge der Reihe von links nach rechts.
/// - [SechsWeltenAp3Schritte.wunschlisteLegen]: eine Karte per Tipp oder per
///   Ziehen auf das nächste freie Fach legen;
///   [SechsWeltenAp3Schritte.wunschlisteFalschLegen]: ein teurerer Wunsch
///   springt zurück (Entwurf: „falsch → Karte springt zurück mit Wackler“).
/// - [SechsWeltenAp3Schritte.pruefeWunschlistePreis]: eine Karte zeigt ihren
///   Preis in den Stücken der Stufe – ganz ohne Ziffer bis Stufe 2.
/// - [SechsWeltenAp3Schritte.pruefeWunschlisteOhneLesen]: keine Tastatur,
///   jeder Knopf trägt ein Bild, jede Karte ihr Bild und Münzen, die Lesart
///   (eine Münze → drei Münzen) und die Bild-Demo kommen ohne Text aus.
/// - [SechsWeltenAp3Schritte.pruefeWunschlisteLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt.

/// Die Werte der Wunschliste je Altersstufe aus Tabelle 1 der Spezifikation
/// (Spalten 1–3 auf die drei Altersstufen der App: 6–7, 8–9, 10 Jahre).
typedef WunschlisteStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Zahl der Wünsche auf dem Liste (= Zahl der Fächer der Rangleiste).
  int anzahl,

  /// Kleinster vorkommender Preis in Cent.
  int minCent,

  /// Größter vorkommender Preis in Cent.
  int maxCent,

  /// Taschengeld je Spieltag in Cent („1 € je Tag“, ab Stufe 3 „2 € je Tag“).
  int taschengeldCent,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen; bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<WunschlisteStufeWerte> wunschlisteWerteJeStufe = [
  (
    alter: 7,
    anzahl: 3,
    minCent: 100,
    maxCent: 500,
    taschengeldCent: 100,
    mitZiffer: false,
  ),
  (
    alter: 9,
    anzahl: 4,
    minCent: 100,
    maxCent: 1000,
    taschengeldCent: 100,
    mitZiffer: false,
  ),
  (
    alter: 10,
    anzahl: 5,
    minCent: 100,
    maxCent: 2000,
    taschengeldCent: 200,
    mitZiffer: true,
  ),
];

/// Tage bis zum Wunsch mit dem Preis [cent]: Jeden Tag kommen
/// [taschengeldCent] dazu, aufgerundet – 5 € zu 1 € je Tag sind 5 Tage, 9 € zu
/// 2 € je Tag sind 5 Tage (am fünften Tag reicht das Geld).
int wunschlisteTageBis(int cent, int taschengeldCent) {
  if (cent <= 0) return 0;
  return (cent + taschengeldCent - 1) ~/ taschengeldCent;
}

/// Die Euro-Stückelung eines Preises, größtes Stück zuerst (20-, 10-, 5-€-
/// Schein, 2- und 1-€-Münze) – was ab Stufe 3 neben der Ziffer steht
/// (Spezifikation: „ab Stufe 3 die größte Münze mit Ziffer“; Review zu PR #35:
/// bis Stufe 2 zählbare 1-€-Stücke, ab Stufe 3 Standard-Stückelung).
List<int> euroStuecke(int cent) {
  final stuecke = <int>[];
  var rest = cent;
  for (final wert in const [2000, 1000, 500, 200, 100]) {
    while (rest >= wert) {
      stuecke.add(wert);
      rest -= wert;
    }
  }
  return stuecke;
}

/// Zahlwörter 1 bis 20 – so nennt Kosmo die Tage („drei Tage“).
const List<String> _zahlWoerter = [
  '',
  'eins',
  'zwei',
  'drei',
  'vier',
  'fünf',
  'sechs',
  'sieben',
  'acht',
  'neun',
  'zehn',
  'elf',
  'zwölf',
  'dreizehn',
  'vierzehn',
  'fünfzehn',
  'sechzehn',
  'siebzehn',
  'achtzehn',
  'neunzehn',
  'zwanzig',
];

/// Nennt Kosmo im Satz [satz] die Zahl [tage] der Tage (als Ziffer oder Wort)?
bool satzNenntTage(String satz, int tage) {
  if (tage == 1) {
    return RegExp(r'\b(einen|einem|eine|1)\s+Tag\b').hasMatch(satz);
  }
  if (tage >= _zahlWoerter.length) return RegExp('\\b$tage\\s+Tage\\b').hasMatch(satz);
  return RegExp('\\b($tage|${_zahlWoerter[tage]})\\s+Tage\\b').hasMatch(satz);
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

/// Die Schritte und Lesungen der AP3-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp3Schritte on Ap5Lauf {
  static const String _kartePraefix = 'wunschliste_karte_';

  /// Der Eintrag der Wunschliste in der Datei auf dem „Gerät“ (`null`, solange
  /// die Wunschliste keinen Fortschritt hat).
  Map<String, Object?>? dateiWunschliste() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.wunschmond.name];
    if (eintraege is! Map) return null;
    final wunschliste = eintraege['wunschliste'];
    return wunschliste is Map
        ? Map<String, Object?>.from(wunschliste)
        : null;
  }

  /// Öffnet die Wunschliste über ihre Kachel: Die Kachel ist offen (kein
  /// Schloss) und ein Tipp öffnet das Spiel.
  Future<void> wunschlisteOeffnen({required String wo}) async {
    final kachel = ortKachel('wunschliste');
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Kachel der Wunschliste steht auf dem Bildschirm.',
    );
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason: '$wo: Die Kachel der Wunschliste ist offen – kein Schloss, das '
          'Spiel ist spielbar.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_wunschliste')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Wunschliste-Kachel öffnet das Spiel.',
    );
  }

  Finder wunschlisteKarte(String bild) => find.byKey(Key('$_kartePraefix$bild'));

  /// Die Bilder der Karten (Schlüssel `wunschliste_karte_<bild>`), die unter
  /// [bereich] liegen – auf dem Tisch oder in einem Fach.
  Set<String> _bilderUnter(Finder bereich) => {
    for (final e in find
        .descendant(
          of: bereich,
          matching: find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key as ValueKey<String>).value.startsWith(_kartePraefix),
          ),
        )
        .evaluate())
      (e.widget.key as ValueKey<String>).value.substring(_kartePraefix.length),
  };

  /// Bild → Preis (Münzsumme der Karte) der Wünsche auf dem Tisch.
  Map<String, int> wunschlistePreiseAufDemTisch() => {
    for (final bild in _bilderUnter(find.byKey(const Key('wunschliste_tisch'))))
      bild: muenzenIn(wunschlisteKarte(bild)),
  };

  /// Die Bilder der Wünsche auf dem Tisch nach Preis aufsteigend – die
  /// richtige Reihenfolge (erst der billigste).
  List<String> wunschlisteReihenfolge() {
    final preise = wunschlistePreiseAufDemTisch();
    final bilder = preise.keys.toList()
      ..sort((a, b) => preise[a]!.compareTo(preise[b]!));
    return bilder;
  }

  /// Die Karten in der Rangleiste von links nach rechts: Bild und Preis.
  List<({String bild, int cent})> wunschlisteReiheVonLinks() {
    final karten = <({String bild, int cent, double links})>[
      for (final bild in _bilderUnter(find.byKey(const Key('wunschliste_reihe'))))
        (
          bild: bild,
          cent: muenzenIn(wunschlisteKarte(bild)),
          links: tester.getRect(wunschlisteKarte(bild)).left,
        ),
    ]..sort((a, b) => a.links.compareTo(b.links));
    return [for (final k in karten) (bild: k.bild, cent: k.cent)];
  }

  /// Zahl der Wünsche, die schon in der Reihe liegen (Platzhalter auf dem
  /// Tisch).
  int wunschlisteGelegt() => find
      .byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key as ValueKey<String>).value.startsWith('wunschliste_platz_'),
      )
      .evaluate()
      .length;

  /// Zahl der Sonnen in der Tages-Zeile – je Tag eine.
  int wunschlisteSonnen() {
    var n = 0;
    while (sichtbar('wunschliste_tag_$n')) {
      n++;
    }
    return n;
  }

  /// Leuchtet die Sonne [i] (Opazität 1) oder steht sie noch gedämpft?
  double wunschlisteSonnenOpazitaet(int i) => tester
      .widget<Opacity>(
        find
            .ancestor(of: find.byKey(Key('wunschliste_tag_$i')), matching: find.byType(Opacity))
            .first,
      )
      .opacity;

  /// Das Bild der Karte, die das Herz trägt (das Sparziel); `null` ohne.
  String? wunschlisteSparziel() {
    for (var i = 0; ; i++) {
      final fach = find.byKey(Key('wunschliste_fach_$i'));
      if (fach.evaluate().isEmpty) return null;
      if (find
          .descendant(of: fach, matching: find.byKey(const Key('wunschliste_herz')))
          .evaluate()
          .isNotEmpty) {
        final bilder = _bilderUnter(fach);
        expect(bilder, hasLength(1), reason: 'Im Fach $i liegt genau eine Karte.');
        return bilder.single;
      }
    }
  }

  /// Die Ziffer („3 Tage“) neben den Sonnen (ab Stufe 3); `null` ohne.
  String? wunschlisteTageZiffer() {
    final ziffer = find.byKey(const Key('wunschliste_tage_ziffer'));
    if (ziffer.evaluate().isEmpty) return null;
    return tester.widget<Text>(ziffer).data;
  }

  /// Die Ziffer („4 €“) unter der Münz-Reihe der Karte [bereich]; `null`
  /// ohne.
  String? wunschlisteKartenZiffer(Finder bereich) {
    final ziffer = find.descendant(
      of: bereich,
      matching: find.byKey(const Key('muenz_reihe_ziffer')),
    );
    if (ziffer.evaluate().isEmpty) return null;
    return tester.widget<Text>(ziffer).data;
  }

  /// Opazität des Fortschritts-Schritts [nr] (1 Sortieren, 2 Sparziel): 1,0
  /// dran oder geschafft, 0,35 noch nicht dran.
  double wunschlisteSchrittOpazitaet(int nr) => tester
      .widget<Opacity>(find.byKey(Key('wunschliste_schritt_$nr')))
      .opacity;

  /// Prüft den Preis einer Karte, wie das Kind ihn sieht: eine Münz-Reihe in
  /// den Stücken der Stufe (bis Stufe 2 zählbare 1-€-Stücke, ab Stufe 3 die
  /// Euro-Stückelung) im Preisbereich der Stufe, ganze Euro, und die Ziffer
  /// erst ab Stufe 3. Liefert den Preis in Cent.
  int pruefeWunschlistePreis(
    Finder karte,
    WunschlisteStufeWerte stufe, {
    required String wo,
  }) {
    final stuecke = muenzStueckeIn(karte);
    final cent = stuecke.fold(0, (summe, stueck) => summe + stueck);
    expect(
      stuecke,
      isNotEmpty,
      reason: '$wo: Auf der Karte steht der Preis als Münzen.',
    );
    expect(
      cent,
      inInclusiveRange(stufe.minCent, stufe.maxCent),
      reason: '$wo: Der Preis liegt im Preisbereich der Stufe '
          '(${stufe.minCent ~/ 100}–${stufe.maxCent ~/ 100} €, Tabelle 1); '
          'gelesen: $stuecke = $cent ct.',
    );
    expect(
      cent % 100,
      0,
      reason: '$wo: Der Preis ist ein ganzer Euro (gezählt, nicht gerechnet); '
          'gelesen: $cent ct.',
    );
    final erwartet = stufe.mitZiffer
        ? euroStuecke(cent)
        : [for (var i = 0; i < cent ~/ 100; i++) 100];
    expect(
      stuecke,
      erwartet,
      reason: '$wo: Der Preis ${cent ~/ 100} € steht in den Stücken der Stufe – '
          '${stufe.mitZiffer ? 'Euro-Stückelung, größtes Stück zuerst' : 'zählbare 1-€-Stücke'} '
          '(gelesen: $stuecke).',
    );
    expect(
      wunschlisteKartenZiffer(karte),
      stufe.mitZiffer ? '${cent ~/ 100} €' : null,
      reason: stufe.mitZiffer
          ? '$wo: Ab Stufe 3 steht die Ziffer „${cent ~/ 100} €“ bei den Münzen '
              '(gelesen: ${wunschlisteKartenZiffer(karte)}).'
          : '$wo: Bis Stufe 2 steht keine Ziffer am Preis – gezählt, nicht '
              'gelesen (gelesen: ${wunschlisteKartenZiffer(karte)}).',
    );
    return cent;
  }

  /// Prüft, dass die Wunschliste ohne Lesen spielbar ist: keine Tastatur,
  /// jeder Knopf, der gerade steht, trägt ein Bild; jede Karte auf dem Tisch
  /// trägt ihr Bild und ihren Preis als Münzen; die Lesart über der Reihe
  /// (eine Münze → drei Münzen), die Bild-Demo neben Kosmo und die
  /// Fortschritts-Schritte kommen ganz ohne Text aus; bis Stufe 2 steht
  /// nirgends eine Ziffer.
  void pruefeWunschlisteOhneLesen(WunschlisteStufeWerte stufe, {required String wo}) {
    expect(
      find.byType(TextField),
      findsNothing,
      reason: '$wo: Kein Textfeld – das Kind tippt und zieht nur.',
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
      'wunschliste_los',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      if (!sichtbar(schluessel)) continue;
      knoepfe++;
      expect(
        bilderAuf(schluessel),
        isNotEmpty,
        reason: '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen '
            'erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    for (final bild in _bilderUnter(find.byKey(const Key('wunschliste_tisch')))) {
      final karte = wunschlisteKarte(bild);
      expect(
        find.descendant(of: karte, matching: find.byKey(Key('wunschliste_bild_$bild'))),
        findsOneWidget,
        reason: '$wo: Die Karte „$bild“ trägt ihr Bild – der Wunsch ist ohne '
            'Lesen zu erkennen.',
      );
      expect(
        find.descendant(of: karte, matching: find.byType(GeldStueckWidget)),
        findsWidgets,
        reason: '$wo: Die Karte „$bild“ zeigt ihren Preis als Münzen.',
      );
    }
    for (final schluessel in const [
      'wunschliste_lesart',
      'wunschliste_demo',
      'wunschliste_schritte',
    ]) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      expect(
        find.descendant(of: bereich, matching: find.byType(Text)),
        findsNothing,
        reason: '$wo: „$schluessel“ kommt ohne Text aus – nur Münzen und Symbole.',
      );
      expect(
        find.descendant(
          of: bereich,
          matching: find.byWidgetPredicate((w) => w is Image || w is SymbolBild),
        ),
        findsWidgets,
        reason: '$wo: „$schluessel“ zeigt Bilder.',
      );
    }
    if (!stufe.mitZiffer) {
      expect(
        find.byKey(const Key('muenz_reihe_ziffer')),
        findsNothing,
        reason: '$wo: Bis Stufe 2 steht keine Ziffer an einem Preis.',
      );
      expect(
        find.byKey(const Key('wunschliste_tage_ziffer')),
        findsNothing,
        reason: '$wo: Bis Stufe 2 stehen die Tage nur als Sonnen.',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Überlappung nur erlaubt, wenn das eine Element im anderen liegt (Vorfahre
  /// und Nachfahre) und vollständig enthalten ist: eine Tippfläche über ihrer
  /// eigenen Karte ist dasselbe Ziel wie die Karte – in der Wahl-Phase liegt
  /// das Sparziel-Rechteck `wunschliste_ziel_<bild>` über der Karte im Fach,
  /// das zugleich die Drop-Zone (`DragTarget`) ist; ein Tipp trifft nur das
  /// oberste, die Zone darunter nimmt in dieser Phase nichts mehr an. Jede
  /// andere Überlappung – Teilüberlappung oder zwei fremde Elemente – scheitert.
  void pruefeWunschlisteLayout(String wo, {Finder? bereich}) {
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
        final enthalten =
            _liegtIn(a.rect, b.rect) || _liegtIn(b.rect, a.rect);
        expect(
          ineinander && enthalten,
          isTrue,
          reason: '$wo: ${a.name} und ${b.name} überlappen sich: $schnitt '
              '(${a.rect} / ${b.rect}).',
        );
      }
    }
  }

  /// Legt die Karte „[bild]“ vom Tisch an die nächste freie Stelle der Reihe –
  /// per Tipp auf die Karte oder per Ziehen auf das nächste freie Fach – und
  /// wartet, bis der Bildschirm ruhig steht.
  Future<void> wunschlisteLegen(
    String bild, {
    required String wo,
    bool perTipp = false,
  }) async {
    final karte = wunschlisteKarte(bild);
    expect(
      find.descendant(of: find.byKey(const Key('wunschliste_tisch')), matching: karte),
      findsOneWidget,
      reason: '$wo: Die Karte „$bild“ liegt auf dem Tisch.',
    );
    final fachNr = wunschlisteGelegt();
    final fach = find.byKey(Key('wunschliste_fach_$fachNr'));
    expect(
      fach,
      findsOneWidget,
      reason: '$wo: Das nächste freie Fach ($fachNr) steht da.',
    );
    if (perTipp) {
      await tester.tap(karte);
    } else {
      final start = tester.getCenter(karte);
      final ziel = tester.getCenter(fach);
      await tester.dragFrom(start, ziel - start);
    }
    await tester.pumpAndSettle();
  }

  /// Zieht die Karte „[bild]“ (nicht der billigste der übrigen) auf das nächste
  /// freie Fach: Sie springt zurück – die Karte bleibt auf dem Tisch, kein Fach
  /// ist gefüllt, Kosmo erklärt kindgerecht, dass ein anderer Wunsch der
  /// billigste ist, und das nächste Fach bleibt dran.
  Future<void> wunschlisteFalschLegen(String bild, {required String wo}) async {
    final karte = wunschlisteKarte(bild);
    expect(
      find.descendant(of: find.byKey(const Key('wunschliste_tisch')), matching: karte),
      findsOneWidget,
      reason: '$wo: Die Karte „$bild“ liegt auf dem Tisch.',
    );
    final fachNr = wunschlisteGelegt();
    final start = tester.getCenter(karte);
    final ziel = tester.getCenter(find.byKey(Key('wunschliste_fach_$fachNr')));
    final zuvor = gesprochen.length;
    await tester.dragFrom(start, ziel - start);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byKey(const Key('wunschliste_tisch')), matching: karte),
      findsOneWidget,
      reason: '$wo: Die Karte „$bild“ ist auf den Tisch zurückgesprungen.',
    );
    expect(
      find.byKey(Key('wunschliste_platz_$bild')),
      findsNothing,
      reason: '$wo: „$bild“ liegt nicht in der Reihe.',
    );
    expect(
      find.descendant(
        of: find.byKey(Key('wunschliste_fach_$fachNr')),
        matching: find.byType(GeldStueckWidget),
      ),
      findsNothing,
      reason: '$wo: Das Fach $fachNr bleibt leer.',
    );
    expect(
      wunschlisteGelegt(),
      fachNr,
      reason: '$wo: Kein Fach mehr gefüllt als vorher.',
    );
    expect(
      sichtbar('wunschliste_fach_dran'),
      isTrue,
      reason: '$wo: Das nächste Fach ist weiter dran.',
    );
    pruefeKosmoSpricht(zuvor, wo: '$wo (zurückgesprungen)');
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist ohne Vorwurf („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('billig'), contains('wenig'), contains('günstig')),
      reason: '$wo: Kosmo sagt, dass ein anderer Wunsch der billigste ist '
          '(„$satz“).',
    );
  }

  /// Tippt den Wunsch „[bild]“ in der Reihe als Sparziel an und wartet den
  /// ersten Frame – Herz, Kosmos Satz und der Beginn der Sonnen.
  Future<void> wunschlisteZielAntippen(String bild) async {
    final ziel = find.byKey(Key('wunschliste_ziel_$bild'));
    expect(
      ziel,
      findsOneWidget,
      reason: 'Der Wunsch „$bild“ ist in der Reihe als Sparziel antippbar.',
    );
    expect(
      ziel.hitTestable(),
      findsOneWidget,
      reason: 'Die Sparziel-Fläche von „$bild“ ist treffbar.',
    );
    await tester.tap(ziel);
    await tester.pump();
  }
}
