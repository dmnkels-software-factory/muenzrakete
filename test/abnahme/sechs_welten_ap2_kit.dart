import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'sechs_welten_ap1_kit.dart';
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP2 (Issue „Sechs neue Welten mit 18
/// Minispielen“): das Sparschwein-Rennen auf dem Wunschmond.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]) und betreten den Wunschmond wie in AP1
/// ([SechsWeltenAp1Schritte.wunschmondBetreten]). Dazu kommen die Schritte und
/// Lesungen des Rennens:
///
/// - [rennenWerteJeStufe]: Renndauer, Stationen, Münze je Station und Ziel
///   je Altersstufe – aus Tabelle 1 der Spezifikation (Spalten 1–3 auf die
///   drei Altersstufen der App) – dazu die Stücke, die das Kind davon sieht:
///   bis Stufe 2 zählbare 1-€-Stücke ohne Ziffer, ab Stufe 3 die größte Münze
///   mit Ziffer (Begründung zu Tabelle 1: „gezählt, nicht gerechnet“).
/// - [SechsWeltenAp2Schritte.rennenOeffnen]: Die Kachel des Rennens ist
///   offen (kein Schloss) und öffnet das Spiel.
/// - [SechsWeltenAp2Schritte.rennenAnzeige]: was ein Kind im Rennen sieht –
///   die Münze an der Station, das Gesparte im Schwein, der Zielbetrag (je
///   als Münzen), die Größe der Rakete auf dem Bildschirm und die Restsekunden
///   der Uhr – gelesen vom Bildschirm, nicht aus dem Spielzustand.
/// - [SechsWeltenAp2Schritte.kastenAufDemBildschirm]: Position und Größe der
///   Rakete auf dem Bildschirm – für das Abheben beim Ziel (Entwurf: „Ziel
///   erreicht → Rakete hebt ab“), das sich nur als Weg nach oben zeigt.
/// - [SechsWeltenAp2Schritte.fotografierenSofort]: Bildschirmfoto mitten in
///   einer Animation, ohne auf Ruhe zu warten.
/// - [SechsWeltenAp2Schritte.pruefeRennenMuenzen]: die drei Münz-Reihen
///   Stück für Stück, wie das Kind sie zählt.
/// - [SechsWeltenAp2Schritte.rennenEntscheiden]: „Sparen“ oder „Ausgeben“
///   tippen, [SechsWeltenAp2Schritte.pruefeRennenOhneLesen]: keine Tastatur,
///   jeder Knopf trägt ein Bild, Sparen und Ausgeben sind ohne Lesen
///   unterscheidbar.

/// Die Werte des Sparschwein-Rennens je Altersstufe aus Tabelle 1 der
/// Spezifikation (Spalten 1–3 auf die drei Altersstufen der App: 6–7, 8–9,
/// 10 Jahre). In jeder Stufe reicht das Geld aller Stationen für das Ziel,
/// auch mit einem Ausgeben (Annahme der Entwicklung, Tabelle 1).
typedef RennenStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Renndauer in Sekunden (das Zeitlimit des Rennens ab „Los!“).
  int zeitLimitSek,

  /// Zahl der Stationen (= Zahl der Entscheidungen).
  int stationen,

  /// Münze je Station in Cent.
  int stationCent,

  /// Zielbetrag in Cent.
  int zielCent,

  /// Die Münze an der Station als Stücke, die das Kind sieht (Tabelle 1,
  /// Begründung: bis Stufe 2 ganze Euro „gezählt, nicht gerechnet“ – ein Euro
  /// ist ein 1-€-Stück; ab Stufe 3 die größte Münze).
  List<int> stationStuecke,

  /// Der Zielbetrag am Stern als Stücke, die das Kind sieht – bis Stufe 2
  /// lauter 1-€-Stücke, damit es Ziel und Gespartes zählend vergleichen kann.
  List<int> zielStuecke,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen (Spezifikation: „Preise
  /// werden als Münzreihen und Piktogramme gezeigt, ab Stufe 3 zusätzlich als
  /// Ziffern“); bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<RennenStufeWerte> rennenWerteJeStufe = [
  (
    alter: 7,
    zeitLimitSek: 30,
    stationen: 3,
    stationCent: 100,
    zielCent: 200,
    stationStuecke: [100],
    zielStuecke: [100, 100],
    mitZiffer: false,
  ),
  (
    alter: 9,
    zeitLimitSek: 40,
    stationen: 4,
    stationCent: 100,
    zielCent: 300,
    stationStuecke: [100],
    zielStuecke: [100, 100, 100],
    mitZiffer: false,
  ),
  (
    alter: 10,
    zeitLimitSek: 50,
    stationen: 5,
    stationCent: 200,
    zielCent: 400,
    stationStuecke: [200],
    zielStuecke: [200, 200],
    mitZiffer: true,
  ),
];

/// Was ein Kind im Rennen sieht.
typedef RennenAnzeige = ({
  /// Die Münze an der Station als Münzsumme (Cent); 0, wenn keine da ist.
  int muenzeCent,

  /// Das Gesparte im Sparschwein als Münzsumme (Cent).
  int gespartCent,

  /// Der Zielbetrag als Münzsumme (Cent).
  int zielCent,

  /// Größe der Rakete des Kindes auf dem Bildschirm (dp); `null`, wenn keine
  /// Rakete zu sehen ist.
  Size? rakete,

  /// Die Restsekunden der Uhr; `null`, wenn keine Uhr steht.
  int? uhrSekunden,

  /// Steht der Knopf „Los!“?
  bool los,

  /// Steht ein Entscheidungs-Knopf („Sparen“ / „Ausgeben“)?
  bool entscheidung,

  /// Steht der Knopf „Nochmal“ im Spielfeld?
  bool nochmal,

  /// Steht die Belohnung?
  bool belohnung,
});

/// Ein Bild auf einem Knopf: eine Asset-Grafik (`asset:<Pfad>`) oder ein
/// Symbol (`symbol:<Name>`).
String _bildName(Widget w) => switch (w) {
  Image() => 'asset:${(w.image as AssetImage?)?.assetName ?? w.image}',
  SymbolBild() => 'symbol:${w.symbol.name}',
  _ => '',
};

/// Die Schritte und Lesungen der AP2-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp2Schritte on Ap5Lauf {
  /// Der Eintrag des Sparschwein-Rennens in der Datei auf dem „Gerät“
  /// (`null`, solange das Rennen keinen Fortschritt hat).
  Map<String, Object?>? dateiRennen() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.wunschmond.name];
    if (eintraege is! Map) return null;
    final rennen = eintraege['sparschweinRennen'];
    return rennen is Map ? Map<String, Object?>.from(rennen) : null;
  }

  /// Öffnet das Sparschwein-Rennen über seine Kachel: Die Kachel ist offen
  /// (kein Schloss) und ein Tipp öffnet das Spiel.
  Future<void> rennenOeffnen({required String wo}) async {
    final kachel = ortKachel('sparschweinRennen');
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Kachel des Sparschwein-Rennens steht auf dem Bildschirm.',
    );
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason: '$wo: Die Kachel des Sparschwein-Rennens ist offen – kein Schloss, '
          'das Rennen ist spielbar.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_sparschweinRennen')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Sparschwein-Rennen-Kachel öffnet das Rennen.',
    );
  }

  /// Summe der Münzen (Cent) in [bereich]: die Münz-Reihe (`muenz_<i>`) oder
  /// – ohne solche Schlüssel – alle Münzen-Bilder des Bereichs.
  int muenzenIn(Finder bereich) {
    final stuecke = muenzStueckeIn(bereich);
    if (stuecke.isNotEmpty) return stuecke.fold(0, (summe, cent) => summe + cent);
    var summe = 0;
    for (final w in find
        .descendant(of: bereich, matching: find.byType(GeldStueckWidget))
        .evaluate()) {
      summe += (w.widget as GeldStueckWidget).cent;
    }
    return summe;
  }

  /// Die Stücke der Münz-Reihe in [bereich] in Reihenfolge (`muenz_0`,
  /// `muenz_1`, …), jedes in Cent – so, wie das Kind sie sieht. Leer, wenn
  /// die Reihe den Platzhalter „noch nichts“ zeigt oder kein Bereich steht.
  List<int> muenzStueckeIn(Finder bereich) {
    final stuecke = <int>[];
    muenzreihe:
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break muenzreihe;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    return stuecke;
  }

  /// Die Ziffer („4 €“), die in der Münz-Reihe in [bereich] neben den Münzen
  /// steht (ab Stufe 3); `null`, wenn keine steht.
  String? zifferIn(Finder bereich) {
    final ziffer = find.descendant(
      of: bereich,
      matching: find.byKey(const Key('muenz_reihe_ziffer')),
    );
    if (ziffer.evaluate().isEmpty) return null;
    return tester.widget<Text>(ziffer).data;
  }

  /// Die Ziffer, die ab Stufe 3 neben einem Betrag in ganzen Euro steht.
  static String zifferVon(int cent) => '${cent ~/ 100} €';

  /// Prüft eine Münz-Reihe, wie das Kind sie sieht: sie besteht aus genau
  /// [stuecke] Stücken (in dieser Reihenfolge) und trägt – je nach Stufe –
  /// die Ziffer des Betrags oder keine.
  void pruefeMuenzReihe(
    Finder bereich, {
    required List<int> stuecke,
    required RennenStufeWerte stufe,
    required String wo,
  }) {
    final cent = stuecke.fold(0, (summe, stueck) => summe + stueck);
    final wie = stufe.mitZiffer ? 'die Stücke' : 'zählbare Stücke';
    expect(
      muenzStueckeIn(bereich),
      stuecke,
      reason: '$wo: Die Münz-Reihe zeigt $wie $stuecke – der Betrag '
          '${cent ~/ 100} € ist ohne Lesen und ohne Rechnen zu sehen '
          '(gelesen: ${muenzStueckeIn(bereich)}).',
    );
    final ziffer = stufe.mitZiffer ? zifferVon(cent) : null;
    expect(
      zifferIn(bereich),
      ziffer,
      reason: ziffer == null
          ? '$wo: Neben den Münzen steht keine Ziffer – bis Stufe 2 wird '
              'gezählt, nicht gelesen (gelesen: ${zifferIn(bereich)}).'
          : '$wo: Ab Stufe 3 steht die Ziffer „$ziffer“ neben den Münzen '
              '(gelesen: ${zifferIn(bereich)}).',
    );
  }

  /// Das Gesparte im Schwein nach [gespartStationen] Sparen: so viele Münzen
  /// wie Stationen gespart wurden – bis Stufe 2 lauter 1-€-Stücke, das Kind
  /// zählt Schwein gegen Stern (2 € am Stern sind zwei Münzen).
  void pruefeGespartImSchwein(
    RennenStufeWerte stufe, {
    required int gespartStationen,
    required String wo,
  }) {
    pruefeMuenzReihe(
      find.byKey(const Key('rennen_gespart')),
      stuecke: [
        for (var i = 0; i < gespartStationen; i++) ...stufe.stationStuecke,
      ],
      stufe: stufe,
      wo: '$wo (Schwein)',
    );
  }

  /// Prüft, was das Kind während der Fahrt an Münzen sieht: die Münze an der
  /// Station, der Zielbetrag am Stern und das Gesparte im Schwein (nach
  /// [gespartStationen] Sparen) – je die Stücke der Stufe aus Tabelle 1 und
  /// die Ziffer erst ab Stufe 3. Bis Stufe 2 sind alle Stücke 1-€-Stücke: Das
  /// Kind erkennt ohne Lesen und ohne Rechnen, wie viel im Schwein liegt und
  /// wie viele Münzen dem Ziel fehlen.
  void pruefeRennenMuenzen(
    RennenStufeWerte stufe, {
    required int gespartStationen,
    required String wo,
  }) {
    pruefeMuenzReihe(
      find.byKey(const Key('rennen_muenze')),
      stuecke: stufe.stationStuecke,
      stufe: stufe,
      wo: '$wo (Station)',
    );
    pruefeMuenzReihe(
      find.byKey(const Key('rennen_ziel')),
      stuecke: stufe.zielStuecke,
      stufe: stufe,
      wo: '$wo (Ziel)',
    );
    pruefeGespartImSchwein(
      stufe,
      gespartStationen: gespartStationen,
      wo: wo,
    );
  }

  /// Die Größe von [finder] auf dem Bildschirm – über die globalen Ecken
  /// des Render-Kastens gemessen, damit auch eine Rakete, die über eine
  /// Skalierungs-Stufe wächst, größer erscheint.
  Size? grosseAufDemBildschirm(Finder finder) {
    if (finder.evaluate().isEmpty) return null;
    final box = tester.renderObject<RenderBox>(finder.first);
    final lo = box.localToGlobal(Offset.zero);
    final hi = box.localToGlobal(box.size.bottomRight(Offset.zero));
    return Size((hi.dx - lo.dx).abs(), (hi.dy - lo.dy).abs());
  }

  /// Der Kasten von [finder] auf dem Bildschirm: globale Position und Größe
  /// über die Ecken des Render-Kastens gemessen – Transformationen
  /// eingerechnet, also das Wachsen (Skalierung) und das Abheben (Verschiebung
  /// nach oben) der Rakete. `null`, wenn nichts gefunden wird.
  Rect? kastenAufDemBildschirm(Finder finder) {
    if (finder.evaluate().isEmpty) return null;
    final box = tester.renderObject<RenderBox>(finder.first);
    final lo = box.localToGlobal(Offset.zero);
    final hi = box.localToGlobal(box.size.bottomRight(Offset.zero));
    return Rect.fromLTRB(lo.dx, lo.dy, hi.dx, hi.dy);
  }

  /// Bildschirmfoto mitten in einer Animation – ohne auf Ruhe zu warten
  /// (anders als [fotografieren], dessen `pumpAndSettle` eine laufende
  /// Animation beendet und danach Folgendes, z. B. die Belohnung, zeigt): Der
  /// gerade gebaute Frame wird festgehalten. Kein Prüfkriterium, darf keinen
  /// Test scheitern lassen.
  Future<void> fotografierenSofort(String name) async {
    try {
      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } catch (e) {
      debugPrint('Bildschirmfoto $name konnte nicht erstellt werden: $e');
    }
  }

  /// Liest das Rennen vom Bildschirm.
  RennenAnzeige rennenAnzeige() {
    final uhr = find.byKey(const Key('spiel_uhr_sekunden'));
    return (
      muenzeCent: muenzenIn(find.byKey(const Key('rennen_muenze'))),
      gespartCent: muenzenIn(find.byKey(const Key('rennen_gespart'))),
      zielCent: muenzenIn(find.byKey(const Key('rennen_ziel'))),
      rakete: grosseAufDemBildschirm(find.byKey(const Key('rennen_rakete'))),
      uhrSekunden: uhr.evaluate().isEmpty
          ? null
          : int.parse(tester.widget<Text>(uhr).data!),
      los: sichtbar('rennen_los'),
      entscheidung:
          sichtbar('rennen_sparen') || sichtbar('rennen_ausgeben'),
      nochmal: sichtbar('rennen_nochmal'),
      belohnung: sichtbar('belohnung'),
    );
  }

  /// Tippt im Rennen einen Entscheidungs-Knopf („rennen_sparen“ oder
  /// „rennen_ausgeben“) und wartet, bis der Bildschirm ruhig steht.
  Future<void> rennenEntscheiden(String schluessel, {required String wo}) async {
    expect(
      find.byKey(Key(schluessel)),
      findsOneWidget,
      reason: '$wo: Der Knopf „$schluessel“ steht auf dem Bildschirm – das '
          'Kind entscheidet.',
    );
    await tester.tap(find.byKey(Key(schluessel)));
    await tester.pumpAndSettle();
  }

  /// Die Bild-Namen ([_bildName]) auf dem Widget mit [schluessel].
  Set<String> bilderAuf(String schluessel) => {
    for (final e in find
        .descendant(
          of: find.byKey(Key(schluessel)),
          matching: find.byWidgetPredicate(
            (w) => w is Image || w is SymbolBild,
          ),
        )
        .evaluate())
      _bildName(e.widget),
  }..remove('');

  /// Prüft, dass das Rennen ohne Lesen spielbar ist: keine Tastatur, jeder
  /// Knopf, der gerade steht, trägt ein Bild, und „Sparen“ und „Ausgeben“
  /// sehen verschieden aus (das Kind unterscheidet sie ohne Wort).
  void pruefeRennenOhneLesen({required String wo}) {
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
      'rennen_los',
      'rennen_sparen',
      'rennen_ausgeben',
      'rennen_nochmal',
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
    if (sichtbar('rennen_sparen') && sichtbar('rennen_ausgeben')) {
      expect(
        bilderAuf('rennen_sparen'),
        isNot(equals(bilderAuf('rennen_ausgeben'))),
        reason: '$wo: „Sparen“ und „Ausgeben“ tragen verschiedene Bilder – '
            'das Kind unterscheidet sie ohne Lesen.',
      );
    }
  }
}
