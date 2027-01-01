import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show pruefeBedienbarkeit, sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP5 (Issue „Sechs neue Welten mit 18
/// Minispielen“): der Einkaufswagen mit begrenztem Geld auf dem Brauchwas.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]), betreten den Brauchwas wie in AP4 und
/// öffnen den Einkaufswagen über seine Kachel. Dazu kommen die Schritte und
/// Lesungen des Einkaufswagens – alles vom Bildschirm gelesen, nicht aus dem
/// Spielzustand:
///
/// - [einkaufswagenWerteJeStufe]: Budget, Zahl der Regal-Waren und Zahl der
///   Zettel-Artikel je Altersstufe – aus Tabelle 1 der Spezifikation (Spalten
///   1–3 auf die drei Altersstufen der App), dazu die Stücke, in denen das
///   Kind das Budget sieht (bis Stufe 2 zählbare 1-€-Stücke, ab Stufe 3 die
///   Standard-Stückelung mit Ziffer).
/// - [SechsWeltenAp5Schritte.einkaufswagenOeffnen]: Die Kachel ist offen (kein
///   Schloss) und öffnet das Spiel.
/// - [SechsWeltenAp5Schritte.warenImRegal], [SechsWeltenAp5Schritte.zettelIds],
///   [SechsWeltenAp5Schritte.warenImWagen], [SechsWeltenAp5Schritte.preisCent]:
///   was im Regal, auf dem Zettel und im Wagen liegt und was es kostet.
/// - [SechsWeltenAp5Schritte.budgetAnzeige],
///   [SechsWeltenAp5Schritte.summeAnzeige]: das Geld unter dem Geldsack (gold,
///   gedämpft = ausgegeben, rot = zu viel) und die Summe im Wagen (rote Karte,
///   wenn der Wagen mehr kostet als das Budget).
/// - [SechsWeltenAp5Schritte.wareLegen]: eine Regal-Ware tippen (in den Wagen);
///   [SechsWeltenAp5Schritte.wareZuruecklegen]: eine Ware im Wagen tippen (das
///   Umplanen); [SechsWeltenAp5Schritte.kasse]: der Kassen-Knopf (zu früh, zu
///   teuer oder geschafft).
/// - [SechsWeltenAp5Schritte.pruefeEinkaufswagenOhneLesen]: keine Tastatur,
///   jeder Knopf trägt ein Bild, jede Ware ihr Bild, der Zettel zeigt dieselben
///   Bilder wie das Regal (ohne Lesen zuordnen), die Demo kommt ohne Text aus.
/// - [SechsWeltenAp5Schritte.pruefeEinkaufswagenLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt.

/// Die Werte des Einkaufswagens je Altersstufe aus Tabelle 1 der Spezifikation
/// (Spalten 1–3 auf die drei Altersstufen der App: 6–7, 8–9, 10 Jahre):
/// „5 € Budget, 4 Artikel, 3 nötig“ / „8 €, 6 Artikel, 4 nötig“ / „12 €,
/// 8 Artikel, 5 nötig“.
typedef EinkaufswagenStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Geld für den Einkauf (Cent).
  int budgetCent,

  /// Zahl der Waren im Regal (= Auswahlmöglichkeiten).
  int artikel,

  /// Zahl der Waren auf dem Einkaufszettel (= das Nötige).
  int benoetigt,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen (Spezifikation: „Preise
  /// werden als Münzreihen und Piktogramme gezeigt, ab Stufe 3 zusätzlich als
  /// Ziffern“); bis Stufe 2 nicht.
  bool mitZiffer,

  /// Die Stücke, in denen das Kind das Budget sieht: bis Stufe 2 zählbare
  /// 1-€-Stücke (Tabelle 1: „gezählt, nicht gerechnet“), ab Stufe 3 die
  /// Standard-Stückelung (größte Münze zuerst).
  List<int> budgetStuecke,
});

const List<EinkaufswagenStufeWerte> einkaufswagenWerteJeStufe = [
  (
    alter: 7,
    budgetCent: 500,
    artikel: 4,
    benoetigt: 3,
    mitZiffer: false,
    budgetStuecke: [100, 100, 100, 100, 100],
  ),
  (
    alter: 9,
    budgetCent: 800,
    artikel: 6,
    benoetigt: 4,
    mitZiffer: false,
    budgetStuecke: [100, 100, 100, 100, 100, 100, 100, 100],
  ),
  (
    alter: 10,
    budgetCent: 1200,
    artikel: 8,
    benoetigt: 5,
    mitZiffer: true,
    budgetStuecke: [1000, 200],
  ),
];

/// Die Ziffer, die ab Stufe 3 neben einem Betrag in ganzen Euro steht.
String zifferVon(int cent) => '${cent ~/ 100} €';

/// Ein Bild auf einem Knopf: eine Asset-Grafik (`asset:<Pfad>`) oder ein
/// Symbol (`symbol:<Name>`).
String _bildName(Widget w) => switch (w) {
  Image() => 'asset:${(w.image as AssetImage?)?.assetName ?? w.image}',
  SymbolBild() => 'symbol:${w.symbol.name}',
  _ => '',
};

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

/// Die Schritte und Lesungen der AP5-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp5Schritte on Ap5Lauf {
  static const String _warePraefix = 'einkaufswagen_ware_';
  static const String _korbPraefix = 'einkaufswagen_korb_';
  static const String _zettelPraefix = 'einkaufswagen_zettel_';

  /// Der Eintrag des Einkaufswagens in der Datei auf dem „Gerät“ (`null`,
  /// solange der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiEinkaufswagen() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.brauchwas.name];
    if (eintraege is! Map) return null;
    final wagen = eintraege['einkaufswagen'];
    return wagen is Map ? Map<String, Object?>.from(wagen) : null;
  }

  /// Öffnet den Einkaufswagen über seine Kachel: Die Kachel ist offen (kein
  /// Schloss, nicht abgedunkelt) und ein Tipp öffnet das Spiel.
  Future<void> einkaufswagenOeffnen({required String wo}) async {
    final kachel = ortKachel('einkaufswagen');
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Kachel „Einkaufswagen“ steht auf dem Bildschirm.',
    );
    expect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason:
          '$wo: Die Kachel „Einkaufswagen“ ist offen – kein Schloss, das Spiel '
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
      find.byKey(const Key('ort_screen_einkaufswagen')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Einkaufswagen-Kachel öffnet das Spiel.',
    );
  }

  /// Die IDs der Regal-Ware mit dem Schlüssel-Präfix [praefix], die gerade
  /// stehen – von links nach rechts, oben nach unten.
  List<String> _idsMitPraefix(String praefix) {
    final elemente = find
        .byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key as ValueKey<String>).value.startsWith(praefix),
        )
        .evaluate()
        .toList();
    String idVon(Element e) =>
        ((e.widget.key as ValueKey<String>).value).substring(praefix.length);
    Rect rectVon(Element e) =>
        tester.getRect(find.byElementPredicate((x) => identical(x, e)));
    elemente.sort((a, b) {
      final ra = rectVon(a);
      final rb = rectVon(b);
      final zeile = ra.top.round().compareTo(rb.top.round());
      return zeile != 0 ? zeile : ra.left.compareTo(rb.left);
    });
    return [for (final e in elemente) idVon(e)];
  }

  /// Die IDs der Waren im Regal (die Tippflächen `einkaufswagen_ware_<id>`)
  /// in Regal-Reihenfolge – Waren im Wagen lassen ihren Platz als
  /// Fragezeichen, sie zählen nicht mehr.
  List<String> warenImRegal() => _idsMitPraefix(_warePraefix);

  /// Die IDs der Waren auf dem Einkaufszettel in Zettel-Reihenfolge (die
  /// Zettel-Plätze `einkaufswagen_zettel_<id>`, nicht die Haken
  /// `einkaufswagen_zettel_haken_<id>` darauf).
  List<String> zettelIds() =>
      _idsMitPraefix(_zettelPraefix)
          .where((id) => !id.startsWith('haken_'))
          .toList();

  /// Die IDs der Waren im Wagen (die Tippflächen `einkaufswagen_korb_<id>`)
  /// von links nach rechts – nicht die Bilder darauf
  /// (`einkaufswagen_korb_bild_<id>`).
  List<String> warenImWagen() =>
      _idsMitPraefix(_korbPraefix)
          .where((id) => !id.startsWith('bild_'))
          .toList();

  /// Zahl der leeren Plätze im Wagen (gedämpfte Fragezeichen).
  int wagenPlaetzeLeer() => find
      .descendant(
        of: find.byKey(const Key('einkaufswagen_korb')),
        matching: find.byWidgetPredicate(
          (w) => w is SymbolBild && w.symbol == Symbol.frage,
        ),
      )
      .evaluate()
      .length;

  /// Die Stücke der Münz-Reihe in [bereich] in Reihenfolge (`muenz_0`,
  /// `muenz_1`, …), jedes in Cent; leer, wenn die Reihe den Platzhalter
  /// „noch nichts“ zeigt.
  List<int> muenzStuecke(Finder bereich) {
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

  /// Wie weit sich [ziel] in den nächsten [frames] (je 60 ms) seitlich von
  /// seiner jetzigen Position entfernt (dp) – die größte Abweichung; 0, wenn
  /// es still steht. Pumpt die Frames dabei. Erwartet wird direkt nach dem
  /// Tipp und einem `pump()` aufgerufen zu werden (die Rückmeldung startet
  /// im darauffolgenden Frame).
  Future<double> huepft(Finder ziel, {int frames = 3}) async {
    final start = tester.getRect(ziel).left;
    var hoechste = 0.0;
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      if (ziel.evaluate().isEmpty) break;
      final abweichung = (tester.getRect(ziel).left - start).abs();
      if (abweichung > hoechste) hoechste = abweichung;
    }
    return hoechste;
  }

  /// Der Preis der Regal-Ware [id] als Summe der Münzen auf ihrer Kachel
  /// (Cent) – wie das Kind ihn zählt.
  int preisCent(String id) {
    final bereich = find.byKey(Key('einkaufswagen_preis_$id'));
    expect(
      bereich,
      findsOneWidget,
      reason: 'Die Ware „$id“ trägt ihren Preis.',
    );
    return muenzStuecke(bereich).fold(0, (summe, cent) => summe + cent);
  }

  /// Die Preise aller Regal-Waren (ID → Cent) – gelesen, solange alles im
  /// Regal liegt (Intro), damit später auch der Preis einer Ware im Wagen
  /// bekannt ist (ihr Regal-Platz zeigt dann ein Fragezeichen).
  Map<String, int> preiseImRegal() => {
    for (final id in warenImRegal()) id: preisCent(id),
  };

  /// Der Zettel-Ware [id] trägt den Haken (sie liegt im Wagen)?
  bool zettelHaken(String id) => sichtbar('${_zettelPraefix}haken_$id');

  /// Das Budget, wie das Kind es sieht: die Münzen unter dem Geldsack – die
  /// gold Stücke (Cent) in Reihenfolge, wie viele davon gedämpft sind (schon
  /// im Wagen ausgegeben; Stufen 1–2), wie viele rote Stücke danebenstehen
  /// (der Wagen kostet mehr als das Budget) und die Ziffer ab Stufe 3.
  ({List<int> stuecke, int gedaempft, int rot, String? ziffer})
  budgetAnzeige() {
    final bereich = find.byKey(const Key('einkaufswagen_budget_muenzen'));
    expect(bereich, findsOneWidget, reason: 'Die Geld-Zeile zeigt das Budget.');
    final grenze = bereich.evaluate().first;
    final stuecke = <int>[];
    var gedaempft = 0;
    for (final e
        in find
            .descendant(of: bereich, matching: find.byType(GeldStueckWidget))
            .evaluate()) {
      var rot = false;
      var opazitaet = 1.0;
      e.visitAncestorElements((a) {
        if (identical(a, grenze)) return false;
        final schluessel = a.widget.key;
        if (schluessel is ValueKey<String> &&
            schluessel.value.startsWith('einkaufswagen_zu_teuer_')) {
          rot = true;
          return false;
        }
        if (a.widget is Opacity) {
          opazitaet = (a.widget as Opacity).opacity;
          return false;
        }
        return true;
      });
      if (rot) continue;
      stuecke.add((e.widget as GeldStueckWidget).cent);
      if (opazitaet < 1) gedaempft++;
    }
    var rot = 0;
    while (sichtbar('einkaufswagen_zu_teuer_$rot')) {
      rot++;
    }
    return (
      stuecke: stuecke,
      gedaempft: gedaempft,
      rot: rot,
      ziffer: zifferIn(bereich),
    );
  }

  /// Die Summe im Wagen, wie das Kind sie sieht: die Münzen (Cent) in
  /// Reihenfolge, die Ziffer ab Stufe 3 und ob die Summen-Karte rot umrandet
  /// ist (der Wagen kostet mehr als das Budget).
  ({List<int> stuecke, String? ziffer, bool rot}) summeAnzeige() {
    final bereich = find.byKey(const Key('einkaufswagen_summe_muenzen'));
    expect(
      bereich,
      findsOneWidget,
      reason: 'Die Geld-Zeile zeigt die Wagen-Summe.',
    );
    final karte = tester.widget<DecoratedBox>(
      find.byKey(const Key('einkaufswagen_summe')),
    );
    final rand = (karte.decoration as BoxDecoration).border as Border;
    return (
      stuecke: muenzStuecke(bereich),
      ziffer: zifferIn(bereich),
      rot: rand.top.color == AppColors.fehler,
    );
  }

  /// Jede Münze der Geld-Zeile (Budget und Wagen-Summe) liegt vollständig in
  /// ihrer Karte – die Reihe läuft nicht über den Rand hinaus (bei acht
  /// 1-€-Stücken oder roten Münzen daneben).
  void pruefeGeldreiheInKarte({required String wo}) {
    for (final karte in const ['einkaufswagen_budget', 'einkaufswagen_summe']) {
      final karteRect = tester.getRect(find.byKey(Key(karte)));
      final muenzen = find
          .descendant(
            of: find.byKey(Key('${karte}_muenzen')),
            matching: find.byType(GeldStueckWidget),
          )
          .evaluate()
          .toList();
      for (final e in muenzen) {
        final rect = tester.getRect(
          find.byElementPredicate((x) => identical(x, e)),
        );
        expect(
          karteRect.contains(rect.topLeft) &&
              karteRect.contains(rect.bottomRight),
          isTrue,
          reason:
              '$wo: Jede Münze der Karte „$karte“ liegt vollständig in der Karte '
              '– die Reihe ragt nicht über den Rand hinaus ($rect in $karteRect; '
              '${muenzen.length} Stücke).',
        );
      }
    }
  }

  /// Zahl der Sterne im Fortschritts-Chip (einer je Zettel-Artikel).
  int fortschrittSterne() {
    var n = 0;
    while (sichtbar('einkaufswagen_fortschritt_$n')) {
      n++;
    }
    return n;
  }

  /// Zahl der vollen Sterne im Fortschritts-Chip (Zettel-Waren im Wagen).
  int fortschrittVoll() {
    var voll = 0;
    for (var i = 0; sichtbar('einkaufswagen_fortschritt_$i'); i++) {
      if (tester
              .widget<SymbolBild>(
                find.byKey(Key('einkaufswagen_fortschritt_$i')),
              )
              .symbol ==
          Symbol.stern) {
        voll++;
      }
    }
    return voll;
  }

  /// Die Asset-Pfade der Bilder in [bereich]; leer, wenn kein Bild da ist.
  Set<String> bilderIn(Finder bereich) => {
    for (final e
        in find
            .descendant(
              of: bereich,
              matching: find.byWidgetPredicate(
                (w) => w is Image && w.image is AssetImage,
              ),
            )
            .evaluate())
      ((e.widget as Image).image as AssetImage).assetName,
  };

  /// Die Bild-Namen ([_bildName]) auf dem Knopf mit dem Schlüssel
  /// [schluessel].
  Set<String> bilderAufKnopf(String schluessel) => {
    for (final e
        in find
            .descendant(
              of: find.byKey(Key(schluessel)),
              matching: find.byWidgetPredicate(
                (w) => w is Image || w is SymbolBild,
              ),
            )
            .evaluate())
      _bildName(e.widget),
  }..remove('');

  /// Das Kind tippt die Regal-Ware „[id]“ an: Sie wandert in den Wagen (ihr
  /// Regal-Platz wird frei), die Wagen-Summe steigt um ihren Preis, liegt sie
  /// auf dem Zettel, trägt der Zettel ihren Haken und der Fortschritts-Chip
  /// zählt; Kosmo sagt genau einen kindgerechten Satz – [erwartet] sagt, welchen:
  /// `rein` („Gut! Das steht auf dem Zettel.“), `wunsch` (ein Wunsch, nicht auf
  /// dem Zettel) oder `zuTeuer` (der Wagen kostet jetzt mehr als das Budget –
  /// die Summen-Karte wird rot und hüpft, rote Münzen stehen neben dem Budget).
  Future<void> wareLegen(
    String id, {
    required String wo,
    required String erwartet,
    bool mitZiffer = false,
  }) async {
    final kachel = find.byKey(Key('$_warePraefix$id'));
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Ware „$id“ liegt im Regal.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Ware „$id“ ist treffbar.',
    );
    final preis = preisCent(id);
    final summeDavor = summeAnzeige().stuecke.fold(0, (a, b) => a + b);
    final vollDavor = fortschrittVoll();
    final aufDemZettel = sichtbar('$_zettelPraefix$id');
    final zuvor = gesprochen.length;
    await tester.tap(kachel);
    await tester.pump();
    // Zu teuer: Die Summen-Karte hüpft – die Rückmeldung, ohne Lesen zu sehen
    // (jetzt umplanen); nach dem Hüpfer (endlich) steht sie wieder still.
    final huepfer = erwartet == 'zuTeuer'
        ? await huepft(find.byKey(const Key('einkaufswagen_summe')))
        : null;
    await tester.pumpAndSettle();
    expect(
      find.byKey(Key('$_korbPraefix$id')),
      findsOneWidget,
      reason: '$wo: „$id“ liegt im Wagen (Tippfläche zum Zurücklegen).',
    );
    expect(
      find.byKey(Key('${_korbPraefix}bild_$id')),
      findsOneWidget,
      reason: '$wo: „$id“ liegt mit ihrem Bild im Wagen.',
    );
    expect(
      find.byKey(Key('einkaufswagen_platz_$id')),
      findsOneWidget,
      reason: '$wo: Der Platz von „$id“ im Regal ist frei (Fragezeichen).',
    );
    expect(
      kachel,
      findsNothing,
      reason: '$wo: „$id“ liegt nicht mehr im Regal.',
    );
    expect(
      warenImWagen().last,
      id,
      reason: '$wo: „$id“ liegt als letzte im Wagen.',
    );
    final summe = summeAnzeige();
    expect(
      summe.stuecke.fold(0, (a, b) => a + b),
      summeDavor + preis,
      reason:
          '$wo: Die Wagen-Summe steigt um den Preis von „$id“ '
          '(${preis ~/ 100} €) auf ${(summeDavor + preis) ~/ 100} €.',
    );
    expect(
      summe.ziffer,
      mitZiffer ? zifferVon(summeDavor + preis) : null,
      reason:
          '$wo: Die Ziffer der Wagen-Summe (${mitZiffer ? 'ab Stufe 3' : 'bis Stufe 2 keine'}).',
    );
    expect(
      zettelHaken(id),
      aufDemZettel,
      reason:
          '$wo: ${aufDemZettel ? 'Der Zettel trägt bei „$id“ den Haken (im Wagen).' : 'Kein Haken – „$id“ steht nicht auf dem Zettel.'}',
    );
    expect(
      fortschrittVoll(),
      vollDavor + (aufDemZettel ? 1 : 0),
      reason:
          '$wo: Der Fortschritts-Chip zählt ${aufDemZettel ? 'hoch' : 'nicht'} – '
          '${aufDemZettel ? 'eine' : 'keine'} Zettel-Warde mehr im Wagen.',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    switch (erwartet) {
      case 'rein':
        expect(
          satz.toLowerCase(),
          anyOf(contains('gut'), contains('zettel'), contains('stimmt')),
          reason: '$wo: Kosmo lobt die Zettel-Ware („$satz“).',
        );
        expect(
          satz.toLowerCase(),
          isNot(contains('wunsch')),
          reason:
              '$wo: Kosmo erklärt nicht „Wunsch“ – die Ware steht auf dem Zettel („$satz“).',
        );
        expect(
          summe.rot,
          isFalse,
          reason: '$wo: Die Summen-Karte ist nicht rot – das Geld reicht noch.',
        );
      case 'wunsch':
        expect(
          satz.toLowerCase(),
          anyOf(contains('wunsch'), contains('nicht'), contains('zettel')),
          reason:
              '$wo: Kosmo sagt ohne Vorwurf, dass die Ware nicht auf dem Zettel steht („$satz“).',
        );
        expect(
          summe.rot,
          isFalse,
          reason:
              '$wo: Die Summen-Karte ist nicht rot – der Wunsch allein passt noch ins Budget.',
        );
      case 'zuTeuer':
        expect(
          satz.toLowerCase(),
          anyOf(contains('geld'), contains('reich'), contains('zurück')),
          reason: '$wo: Kosmo sagt, dass das Geld nicht reicht („$satz“).',
        );
        expect(
          summe.rot,
          isTrue,
          reason:
              '$wo: Die Summen-Karte ist rot umrandet – ohne Lesen: zu teuer.',
        );
        expect(
          huepfer,
          greaterThan(0.5),
          reason:
              '$wo: Die Summen-Karte hüpft nach dem Tipp – die Rückmeldung '
              'ohne Lesen: Das Geld reicht nicht, jetzt umplanen '
              '(gemessen: $huepfer dp).',
        );
        expect(
          budgetAnzeige().rot,
          greaterThan(0),
          reason:
              '$wo: Neben dem Budget stehen rote Münzen – ohne Lesen: so viel zu viel.',
        );
      default:
        fail('Unbekannte Erwartung „$erwartet“ – rein, wunsch oder zuTeuer.');
    }
  }

  /// Das Kind tippt die Ware „[id]“ im Wagen an: Sie liegt wieder im Regal
  /// (das Umplanen), die Wagen-Summe sinkt um ihren [preis]; [passtWieder]
  /// sagt, ob das Budget danach wieder reicht (Summe nicht rot, keine roten
  /// Münzen, Kosmo: „Wieder im Regal! Jetzt passt es wieder.“) oder nicht
  /// (Kosmo bleibt beim „Geld reicht nicht“).
  Future<void> wareZuruecklegen(
    String id, {
    required int preis,
    required bool passtWieder,
    required String wo,
    bool mitZiffer = false,
  }) async {
    final kachel = find.byKey(Key('$_korbPraefix$id'));
    expect(kachel, findsOneWidget, reason: '$wo: „$id“ liegt im Wagen.');
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: „$id“ ist im Wagen treffbar.',
    );
    expect(
      tester.getSize(kachel).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Tippfläche von „$id“ im Wagen ist ≥ 48 dp.',
    );
    final summeDavor = summeAnzeige().stuecke.fold(0, (a, b) => a + b);
    final vollDavor = fortschrittVoll();
    final aufDemZettel = sichtbar('$_zettelPraefix$id');
    final zuvor = gesprochen.length;
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      kachel,
      findsNothing,
      reason: '$wo: „$id“ liegt nicht mehr im Wagen.',
    );
    expect(
      find.byKey(Key('$_warePraefix$id')),
      findsOneWidget,
      reason: '$wo: „$id“ liegt wieder im Regal.',
    );
    expect(
      find.byKey(Key('einkaufswagen_platz_$id')),
      findsNothing,
      reason: '$wo: Der Regal-Platz von „$id“ ist wieder besetzt.',
    );
    expect(
      preisCent(id),
      preis,
      reason:
          '$wo: „$id“ liegt mit ihrem Preis (${preis ~/ 100} €) wieder im Regal.',
    );
    final summe = summeAnzeige();
    expect(
      summe.stuecke.fold(0, (a, b) => a + b),
      summeDavor - preis,
      reason:
          '$wo: Die Wagen-Summe sinkt um den Preis von „$id“ auf ${(summeDavor - preis) ~/ 100} €.',
    );
    expect(
      summe.ziffer,
      mitZiffer ? zifferVon(summeDavor - preis) : null,
      reason: '$wo: Die Ziffer der Wagen-Summe folgt.',
    );
    expect(
      summe.rot,
      !passtWieder,
      reason:
          '$wo: ${passtWieder ? 'Die Summen-Karte ist nicht mehr rot – das Geld reicht wieder.' : 'Die Summen-Karte bleibt rot.'}',
    );
    final budget = budgetAnzeige();
    expect(
      budget.rot,
      passtWieder ? 0 : greaterThan(0),
      reason:
          '$wo: ${passtWieder ? 'Keine roten Münzen mehr neben dem Budget.' : 'Rote Münzen bleiben.'}',
    );
    expect(
      zettelHaken(id),
      false,
      reason:
          '$wo: ${aufDemZettel ? 'Der Haken auf dem Zettel bei „$id“ ist weg.' : 'Weiter kein Haken bei „$id“.'}',
    );
    expect(
      fortschrittVoll(),
      vollDavor - (aufDemZettel ? 1 : 0),
      reason:
          '$wo: Der Fortschritts-Chip zählt die Zettel-Ware wieder als offen.',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    if (passtWieder) {
      expect(
        satz.toLowerCase(),
        anyOf(contains('regal'), contains('wieder'), contains('passt')),
        reason:
            '$wo: Kosmo sagt, dass die Ware wieder im Regal liegt und es jetzt passt („$satz“).',
      );
    } else {
      expect(
        satz.toLowerCase(),
        anyOf(contains('geld'), contains('reich'), contains('zurück')),
        reason:
            '$wo: Kosmo bleibt beim Hinweis, dass das Geld nicht reicht („$satz“).',
      );
    }
  }

  /// Das Kind tippt den Kassen-Knopf – [erwartet] sagt, was passiert:
  /// `fehltNoch` (es fehlt etwas vom Zettel) oder `zuTeuer` (der Wagen kostet
  /// mehr als das Budget): Der Knopf wackelt, keine Belohnung, Kosmo zeigt mit
  /// genau einem kindgerechten Satz auf die Lücke oder das fehlende Geld –
  /// ohne Lesen sieht das Kind beides auch: bei `fehltNoch` hüpfen die Bilder
  /// der fehlenden Zettel-Waren (die Lücke), bei `zuTeuer` hüpft die rote
  /// Summen-Karte; `geschafft`: Die Belohnung „Einkauf geschafft!“ mit dem
  /// Wagen-Bild und [sterne] Sternen erscheint, der Kassen-Knopf ist weg,
  /// Kosmo jubelt.
  Future<void> kasse({
    required String wo,
    required String erwartet,
    int? sterne,
  }) async {
    final knopf = find.byKey(const Key('einkaufswagen_kasse'));
    expect(
      knopf,
      findsOneWidget,
      reason: '$wo: Der Knopf „Zur Kasse!“ steht auf dem Bildschirm.',
    );
    expect(
      knopf.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Knopf „Zur Kasse!“ ist treffbar.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Vorher steht keine Belohnung.',
    );
    final zuvor = gesprochen.length;
    final vorher = tester.getRect(knopf);
    // Die Lücke vor dem Tipp: die Zettel-Waren ohne Haken (noch nicht im
    // Wagen) – ihre Bilder hüpfen, wenn die Kasse zu früh kommt.
    final fehlende = zettelIds().where((id) => !zettelHaken(id)).toList();
    final summeKarte = find.byKey(const Key('einkaufswagen_summe'));
    final karteVorher = tester.getRect(summeKarte).left;
    final zettelVorher = {
      for (final id in fehlende)
        id: tester.getRect(find.byKey(Key('$_zettelPraefix$id'))).left,
    };
    await tester.tap(knopf);
    await tester.pump();
    var wackelt = false;
    var huepftKarte = 0.0;
    var huepftZettel = 0.0;
    if (erwartet != 'geschafft') {
      // Das Wackeln: Der Knopf bewegt sich seitlich (ein paar Frames lang);
      // gleichzeitig hüpfen die Summen-Karte oder die Zettel-Bilder.
      for (var frame = 0; frame < 8; frame++) {
        await tester.pump(const Duration(milliseconds: 60));
        if (!sichtbar('einkaufswagen_kasse')) break;
        final rect = tester.getRect(
          find.byKey(const Key('einkaufswagen_kasse')),
        );
        if ((rect.left - vorher.left).abs() > 0.5) wackelt = true;
        final karteAb = (tester.getRect(summeKarte).left - karteVorher).abs();
        if (karteAb > huepftKarte) huepftKarte = karteAb;
        for (final id in fehlende) {
          final ziel = find.byKey(Key('$_zettelPraefix$id'));
          if (ziel.evaluate().isEmpty) continue;
          final ab = (tester.getRect(ziel).left - zettelVorher[id]!).abs();
          if (ab > huepftZettel) huepftZettel = ab;
        }
      }
    }
    await tester.pumpAndSettle();
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    switch (erwartet) {
      case 'fehltNoch':
        expect(
          wackelt,
          isTrue,
          reason: '$wo: Der Kassen-Knopf wackelt – ohne Lesen: noch nicht.',
        );
        expect(
          fehlende,
          isNotEmpty,
          reason: '$wo: Es fehlt mindestens eine Zettel-Ware (die Lücke).',
        );
        expect(
          huepftZettel,
          greaterThan(0.5),
          reason:
              '$wo: Die Bilder der fehlenden Zettel-Waren ($fehlende) hüpfen – '
              'ohne Lesen: Kosmo zeigt auf die Lücke (gemessen: $huepftZettel dp).',
        );
        expect(
          sichtbar('belohnung'),
          isFalse,
          reason: '$wo: Die Kasse zu früh bringt keine Belohnung.',
        );
        expect(
          sichtbar('einkaufswagen_kasse'),
          isTrue,
          reason: '$wo: Der Kassen-Knopf bleibt da – weiter einkaufen.',
        );
        expect(
          satz.toLowerCase(),
          anyOf(contains('fehlt'), contains('zettel'), contains('noch')),
          reason: '$wo: Kosmo zeigt auf die Lücke im Zettel („$satz“).',
        );
      case 'zuTeuer':
        expect(
          wackelt,
          isTrue,
          reason: '$wo: Der Kassen-Knopf wackelt – ohne Lesen: noch nicht.',
        );
        expect(
          summeAnzeige().rot,
          isTrue,
          reason: '$wo: Die Summen-Karte ist rot umrandet – ohne Lesen: zu teuer.',
        );
        expect(
          huepftKarte,
          greaterThan(0.5),
          reason:
              '$wo: Die Summen-Karte hüpft nach dem Tipp auf die Kasse – ohne '
              'Lesen: Das Geld reicht nicht, umplanen (gemessen: $huepftKarte dp).',
        );
        expect(
          sichtbar('belohnung'),
          isFalse,
          reason: '$wo: Die Kasse mit zu teurem Wagen bringt keine Belohnung.',
        );
        expect(
          sichtbar('einkaufswagen_kasse'),
          isTrue,
          reason: '$wo: Der Kassen-Knopf bleibt da – umplanen.',
        );
        expect(
          satz.toLowerCase(),
          anyOf(contains('geld'), contains('reich'), contains('zurück')),
          reason: '$wo: Kosmo sagt, dass das Geld nicht reicht („$satz“).',
        );
      case 'geschafft':
        expect(
          sichtbar('belohnung'),
          isTrue,
          reason: '$wo: Die Kasse bringt die Belohnung.',
        );
        expect(
          find.text('Einkauf geschafft!'),
          findsOneWidget,
          reason: '$wo: Die Belohnung feiert den Einkauf.',
        );
        expect(
          find.byKey(const Key('einkaufswagen_abzeichen')),
          findsOneWidget,
          reason: '$wo: Die Belohnung trägt ihr Bild (Einkaufswagen).',
        );
        expect(
          belohnungsSterne(),
          sterne,
          reason:
              '$wo: Die Belohnung zeigt $sterne vollen Stern(e) – Sterne nach der '
              'Regel des Spielstands (0 Fehler → 3, 1–2 Fehler → 2, ab 3 → 1).',
        );
        expect(
          sichtbar('einkaufswagen_kasse'),
          isFalse,
          reason: '$wo: Der Kassen-Knopf ist weg.',
        );
        expect(
          satz.toLowerCase(),
          anyOf(contains('juhu'), contains('zettel'), contains('geld')),
          reason: '$wo: Kosmo jubelt zum geschafften Einkauf („$satz“).',
        );
      default:
        fail(
          'Unbekannte Erwartung „$erwartet“ – fehltNoch, zuTeuer oder geschafft.',
        );
    }
  }

  /// Prüft, dass der Einkaufswagen ohne Lesen spielbar ist: keine Tastatur,
  /// jeder Knopf, der gerade steht, trägt ein Bild; jede Ware im Regal trägt
  /// ihr Bild und ihren Preis als Münzen; jede Zettel-Ware trägt ihr Bild –
  /// dasselbe wie im Regal (das Kind ordnet zu, ohne zu lesen); Waren im Wagen
  /// tragen ihr Bild; die Bild-Demo neben Kosmo kommt ohne Text aus.
  void pruefeEinkaufswagenOhneLesen({required String wo}) {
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
      'einkaufswagen_los',
      'einkaufswagen_kasse',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      if (!sichtbar(schluessel)) continue;
      knoepfe++;
      expect(
        bilderAufKnopf(schluessel),
        isNotEmpty,
        reason:
            '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen '
            'erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    for (final id in warenImRegal()) {
      expect(
        bilderIn(find.byKey(Key('einkaufswagen_bild_$id'))),
        isNotEmpty,
        reason: '$wo: Die Ware „$id“ trägt ihr Bild – ohne Lesen zu erkennen.',
      );
      expect(
        find.descendant(
          of: find.byKey(Key('einkaufswagen_preis_$id')),
          matching: find.byType(GeldStueckWidget),
        ),
        findsWidgets,
        reason:
            '$wo: Der Preis von „$id“ steht als Münzen da – ohne Lesen, ohne Rechnen.',
      );
    }
    final regal = warenImRegal();
    for (final id in zettelIds()) {
      final zettelBild = bilderIn(find.byKey(Key('einkaufswagen_zettel_$id')));
      expect(
        zettelBild,
        isNotEmpty,
        reason:
            '$wo: Die Zettel-Ware „$id“ trägt ihr Bild – das Nötige ist ohne Lesen zu sehen.',
      );
      if (regal.contains(id)) {
        expect(
          zettelBild,
          bilderIn(find.byKey(Key('einkaufswagen_bild_$id'))),
          reason:
              '$wo: Der Zettel zeigt bei „$id“ dasselbe Bild wie das Regal – das '
              'Kind ordnet ohne Lesen zu.',
        );
      }
    }
    for (final id in warenImWagen()) {
      expect(
        find.byKey(Key('${_korbPraefix}bild_$id')),
        findsOneWidget,
        reason: '$wo: Die Ware „$id“ im Wagen trägt ihr Bild.',
      );
    }
    final demo = find.byKey(const Key('einkaufswagen_demo'));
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
            (w) => w is Image || w is SymbolBild,
          ),
        ),
        findsWidgets,
        reason: '$wo: Die Bild-Demo zeigt Bilder.',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Überlappung nur erlaubt, wenn das eine Element im anderen liegt (Vorfahre
  /// und Nachfahre) und vollständig enthalten ist; jede andere – Teilüberlappung
  /// oder zwei fremde Elemente – scheitert.
  void pruefeEinkaufswagenLayout(String wo, {Finder? bereich}) {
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
