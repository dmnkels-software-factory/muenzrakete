import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
///   drei Altersstufen der App).
/// - [SechsWeltenAp2Schritte.rennenOeffnen]: Die Kachel des Rennens ist
///   offen (kein Schloss) und öffnet das Spiel.
/// - [SechsWeltenAp2Schritte.rennenAnzeige]: was ein Kind im Rennen sieht –
///   die Münze an der Station, das Gesparte im Schwein, der Zielbetrag (je
///   als Münzen), die Größe der Rakete auf dem Bildschirm und die Restsekunden
///   der Uhr – gelesen vom Bildschirm, nicht aus dem Spielzustand.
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
});

const List<RennenStufeWerte> rennenWerteJeStufe = [
  (alter: 7, zeitLimitSek: 30, stationen: 3, stationCent: 100, zielCent: 200),
  (alter: 9, zeitLimitSek: 40, stationen: 4, stationCent: 100, zielCent: 300),
  (alter: 10, zeitLimitSek: 50, stationen: 5, stationCent: 200, zielCent: 400),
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
    if (bereich.evaluate().isEmpty) return 0;
    var summe = 0;
    muenzreihe:
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break muenzreihe;
      summe += tester.widget<GeldStueckWidget>(muenze).cent;
    }
    if (summe > 0) return summe;
    for (final w in find
        .descendant(of: bereich, matching: find.byType(GeldStueckWidget))
        .evaluate()) {
      summe += (w.widget as GeldStueckWidget).cent;
    }
    return summe;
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
