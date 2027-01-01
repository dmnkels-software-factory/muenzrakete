import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show pruefeBedienbarkeit, sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart' show SechsWeltenAp6Schritte;
import 'sechs_welten_ap7_kit.dart' show SechsWeltenAp7Schritte;
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP8 (Issue „Sechs neue Welten mit 18
/// Minispielen“): „Große oder kleine Packung“ auf dem Schnäppchen-Stern.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]), betreten den Schnäppchen-Stern wie in
/// AP7 ([SechsWeltenAp7Schritte.schnaepchenSternBetreten]) und öffnen den Ort
/// über seine Kachel ([SechsWeltenAp8Schritte.packungOeffnen]). Alles, was
/// das Kind entscheidet, lesen die Tests vom Bildschirm – nicht aus dem
/// Spielzustand:
///
/// - [packungWerteJeStufe]: Zahl der Vergleiche je Altersstufe aus Tabelle 1
///   der Spezifikation (Spalten 1–3 auf die drei Altersstufen der App), dazu
///   die Betragsgrenzen des Konzepts (A2: 1–5 € / 1–10 € / 1–20 €) und die
///   Stücke, in denen das Kind die Preise sieht (bis Stufe 2 zählbare
///   1-€-Stücke ohne Ziffer, ab Stufe 3 die Standard-Stückelung mit Ziffer).
/// - [SechsWeltenAp8Schritte.stueckpreisAn] /
///   [SechsWeltenAp8Schritte.gesamtpreisAn]: was das Kind an der Packung
///   „gross“ oder „klein“ sieht – die Münzen des Preises je Stück bzw. des
///   Gesamtpreises in Reihenfolge und (ab Stufe 3) die Ziffer daneben;
///   [SechsWeltenAp8Schritte.guenstigePackung] und
///   [SechsWeltenAp8Schritte.teurePackung]: wo je Stück weniger Münzen
///   liegen – so, wie das Kind die günstigere Packung findet (Münzreihen
///   vergleichen, nicht rechnen).
/// - [SechsWeltenAp8Schritte.stueckeIn]: die Stück-Symbole im Inhalt einer
///   Packung; [SechsWeltenAp8Schritte.packungWare],
///   [SechsWeltenAp8Schritte.packungStueckBild]: die Ware als Bild in den
///   Packungen; [SechsWeltenAp8Schritte.packungsBild]: die Packung selbst
///   als Bild.
/// - [SechsWeltenAp8Schritte.packungFortschrittSterne] /
///   [SechsWeltenAp8Schritte.packungFortschrittVoll]: der Fortschritts-Chip
///   der Kopfzeile (je Vergleich ein Stern);
///   [SechsWeltenAp8Schritte.sternAufPackung],
///   [SechsWeltenAp8Schritte.packungFachMitStern]: die Stern-Rückmeldung.
/// - [SechsWeltenAp8Schritte.packungsWaehlbar]: lässt sich die Packung
///   antippen (im Spiel, vor der richtigen Wahl) oder steht sie nur da
///   (Intro, gelöst)?
/// - [SechsWeltenAp8Schritte.stueckpreisHervorgehoben]: trägt die
///   Stückpreis-Karte (`packung_stueckpreis_…`) den goldenen Rand (Rückmeldung
///   nach einem Fehlversuch – Entwurf: „beide Stückpreis-Reihen werden
///   hervorgehoben“)?
/// - [SechsWeltenAp8Schritte.packungFalschTippen]: das Kind tippt die teure
///   Packung an – sie wackelt, beide Stückpreise werden hervorgehoben,
///   derselbe Vergleich bleibt, Kosmo verweist ohne Vorwurf auf den Preis je
///   Stück; [SechsWeltenAp8Schritte.packungRichtigTippen]: das Kind tippt die
///   günstige Packung an – Stern, Fortschritt, Kosmo lobt, „Weiter!“/„Fertig!“;
///   [SechsWeltenAp8Schritte.packungWeiterTippen]: „Weiter!“ bringt den
///   nächsten Vergleich (neue Ware, Kosmo schweigt), „Fertig!“ die Belohnung
///   „Günstig gekauft!“; [SechsWeltenAp8Schritte.packungNochmalTippen]:
///   „Nochmal“ legt ein neues Spiel auf, gleich im Spiel.
/// - [SechsWeltenAp8Schritte.pruefePackungOhneLesen]: keine Tastatur, jeder
///   Knopf trägt ein Bild, Packungen, Inhalt und Preise sind Bilder bzw.
///   Münzen, kein Rechenausdruck auf dem Bildschirm.
/// - [SechsWeltenAp8Schritte.pruefePackungLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt.

/// Die beiden Packungen nach ihrem Namen (Schlüssel der Tippfläche
/// `packung_wahl_<name>`, Bild `packung_<name>.png`): die große links, die
/// kleine rechts. Welche davon je Stück günstiger ist, zieht der Zufall – für
/// die Abnahme über die Münz-Summen der Stückpreis-Karten gelesen.
const List<String> packungsNamen = ['gross', 'klein'];

/// Die Werte von „Große oder kleine Packung“ je Altersstufe: Tabelle 1 der
/// Spezifikation nennt die Zahl der Vergleiche („3 Vergleiche“ / „4
/// Vergleiche“ / „5 Vergleiche“ – Spalten 1–3 auf die drei Altersstufen der
/// App: 6–7, 8–9, 10 Jahre; die vierte Spalte hat in der App keine
/// Entsprechung). Die Betragsgrenzen der Gesamtpreise kommen aus dem Konzept
/// (A2: 1–5 € / 1–10 € / 1–20 €); Stückpreise liegen in 50-ct-Schritten (die
/// halbe Münze ist erlaubt, Entwurf Abschnitt 4), zwei Packungen eines
/// Vergleichs unterscheiden sich um mindestens 50 ct.
typedef PackungStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Zahl der Vergleiche je Spiel (Tabelle 1).
  int vergleiche,

  /// Größter vorkommender Gesamtpreis einer Packung (Cent): 5 / 10 / 20 €.
  int maxGesamtCent,

  /// Kleinster Preis je Stück (Cent): 50 ct.
  int minStueckCent,

  /// Kleinster Unterschied der Stückpreise zweier Packungen (Cent): 50 ct –
  /// die halbe Münze.
  int minUnterschiedCent,

  /// Die Stücke, in denen das Kind die Preise sieht: bis Stufe 2 zählbare
  /// 1-€-Stücke (Tabelle 1, Begründung: „gezählt, nicht gerechnet“) – bis zu
  /// einer halben Münze am Ende –, ab Stufe 3 die Standard-Stückelung.
  bool einEuroStuecke,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen (Spezifikation: „Preise
  /// werden als Münzreihen und Piktogramme gezeigt, ab Stufe 3 zusätzlich als
  /// Ziffern“); bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<PackungStufeWerte> packungWerteJeStufe = [
  (
    alter: 7,
    vergleiche: 3,
    maxGesamtCent: 500,
    minStueckCent: 50,
    minUnterschiedCent: 50,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 9,
    vergleiche: 4,
    maxGesamtCent: 1000,
    minStueckCent: 50,
    minUnterschiedCent: 50,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 10,
    vergleiche: 5,
    maxGesamtCent: 2000,
    minStueckCent: 50,
    minUnterschiedCent: 50,
    einEuroStuecke: false,
    mitZiffer: true,
  ),
];

/// Was das Kind an einer Preis-Karte einer Packung sieht: die Münzen des
/// Betrags in Reihenfolge (Cent) und – ab Stufe 3 – die Ziffer daneben.
typedef PackungPreis = ({List<int> stuecke, String? ziffer, int cent});

/// Rechenausdruck, der auf dem Bildschirm nichts zu suchen hat: das Kind
/// vergleicht nur Bilder (Münzreihen, Stück-Symbole), es rechnet nicht.
final RegExp rechenAusdruck = RegExp(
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

/// Die Schritte und Lesungen der AP8-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp8Schritte on Ap5Lauf {
  /// Der Eintrag von „Große oder kleine Packung“ in der Datei auf dem
  /// „Gerät“ (`null`, solange der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiPackung() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.schnaepchenStern.name];
    if (eintraege is! Map) return null;
    final packung = eintraege['packung'];
    return packung is Map ? Map<String, Object?>.from(packung) : null;
  }

  /// Öffnet „Große oder kleine Packung“ über seine Kachel: Die Kachel ist
  /// offen (kein Schloss) und ein Tipp öffnet das Spiel.
  Future<void> packungOeffnen({required String wo}) async {
    final kachel = ortKachel('packung');
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Kachel „Große oder kleine Packung“ steht auf dem Bildschirm.',
    );
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason:
          '$wo: Die Kachel „Große oder kleine Packung“ ist offen – kein '
          'Schloss, das Spiel ist spielbar.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kachel ist treffbar.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_packung')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Kachel öffnet „Große oder kleine Packung“.',
    );
  }

  // -------------------------------------------------------------------------
  // Lesungen: Packungen, Inhalt, Preise, Ware, Fortschritt
  // -------------------------------------------------------------------------

  /// Die Packung [name] – im Spiel die Tippfläche (`packung_wahl_<name>`),
  /// im Intro und nach der richtigen Wahl die stehende Karte.
  Finder packung(String name) => find.byKey(Key('packung_wahl_$name'));

  /// Die Bild-Namen der Packungs-Grafik (`packung_bild_<name>`).
  Set<String> packungsBild(String name) =>
      assetNamenIn(find.byKey(Key('packung_bild_$name')));

  /// Zahl der Stück-Symbole im Inhalt der Packung [name]
  /// (`packung_stueck_<name>_<j>`).
  int stueckeIn(String name) {
    var n = 0;
    while (find
        .descendant(
          of: find.byKey(Key('packung_inhalt_$name')),
          matching: find.byKey(Key('packung_stueck_${name}_$n')),
        )
        .evaluate()
        .isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Die Bild-Namen der Stück-Symbole im Inhalt der Packung [name] (ohne
  /// Doppelte) – die Ware der Packung.
  Set<String> packungWare(String name) =>
      assetNamenIn(find.byKey(Key('packung_inhalt_$name')));

  /// Der Bild-Name des einzelnen Stücks vor dem Stückpreis der Packung [name]
  /// (`packung_stueckpreis_bild_<name>`) – die Zeile „ein Stück kostet“.
  String packungStueckBild(String name) {
    final bilder = assetNamenIn(find.byKey(Key('packung_stueckpreis_bild_$name')));
    expect(
      bilder,
      hasLength(1),
      reason: 'Vor dem Stückpreis der $name Packung steht genau ein Stück als Bild '
          '(gelesen: $bilder).',
    );
    return bilder.single;
  }

  /// Was das Kind an der Preis-Karte [bereich] sieht: die Münzen in
  /// Reihenfolge (`muenz_0`, `muenz_1`, …, jedes in Cent) und – ab Stufe 3 –
  /// die Ziffer daneben.
  PackungPreis _preisAn(Finder bereich, {required String was}) {
    expect(bereich, findsOneWidget, reason: 'Die Karte „$was“ steht da.');
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    expect(
      stuecke,
      isNotEmpty,
      reason: '„$was“ steht als Münzen da – das Kind zählt sie, statt zu lesen.',
    );
    final ziffer = find.descendant(
      of: bereich,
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

  /// Was das Kind an der Packung [name] als Preis je Stück sieht
  /// (`packung_stueckpreis_<name>`).
  PackungPreis stueckpreisAn(String name) => _preisAn(
    find.byKey(Key('packung_stueckpreis_$name')),
    was: 'packung_stueckpreis_$name',
  );

  /// Was das Kind an der Packung [name] als Gesamtpreis sieht
  /// (`packung_preis_<name>`).
  PackungPreis gesamtpreisAn(String name) => _preisAn(
    find.byKey(Key('packung_preis_$name')),
    was: 'packung_preis_$name',
  );

  /// Die Packung mit dem günstigeren Preis je Stück – dort, wo je Stück
  /// weniger Münzen liegen (die kleinere Münzsumme der Stückpreis-Reihe): so,
  /// wie das Kind die Packung findet (Münzreihen vergleichen).
  String guenstigePackung() {
    final gross = stueckpreisAn('gross').cent;
    final klein = stueckpreisAn('klein').cent;
    expect(
      gross,
      isNot(klein),
      reason:
          'Die beiden Packungen kosten je Stück verschiedenes (gelesen: groß '
          '$gross, klein $klein Cent) – das Kind muss vergleichen.',
    );
    return gross < klein ? 'gross' : 'klein';
  }

  /// Die Packung mit dem teureren Preis je Stück (die größere Münzsumme).
  String teurePackung() => guenstigePackung() == 'gross' ? 'klein' : 'gross';

  /// Zeigt die Packung [name] den Stern der richtigen Wahl
  /// (`packung_stern_<name>`)?
  bool sternAufPackung(String name) => sichtbar('packung_stern_$name');

  /// Lässt sich die Packung [name] gerade antippen (im Spiel, bevor der
  /// Vergleich gelöst ist – die Tippfläche), oder steht sie nur da (Intro,
  /// nach der richtigen Wahl)?
  bool packungsWaehlbar(String name) =>
      tester.widget(packung(name)) is InkWell;

  /// Trägt die Stückpreis-Karte der Packung [name]
  /// (`packung_stueckpreis_<name>`) den goldenen Rand? Nach einem Fehlversuch
  /// hebt das Spiel beide Stückpreise hervor (Entwurf: „beide Stückpreis-
  /// Reihen werden hervorgehoben“), damit das Kind die Münzreihen noch einmal
  /// vergleicht.
  bool stueckpreisHervorgehoben(String name) {
    final bereich = find.byKey(Key('packung_stueckpreis_$name'));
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

  /// Zahl der Fächer der Waren-Reihe (eines je Vergleich: `packung_ware_<i>`).
  int packungWarenFaecher() {
    var n = 0;
    while (sichtbar('packung_ware_$n')) {
      n++;
    }
    return n;
  }

  /// Der Bild-Name der Ware im Fach [i] (0-basiert) der Waren-Reihe.
  String packungWareImFach(int i) {
    final bilder = assetNamenIn(find.byKey(Key('packung_ware_bild_$i')));
    expect(
      bilder,
      hasLength(1),
      reason:
          'Im Fach $i der Waren-Reihe steht genau eine Ware als Bild (gelesen: '
          '$bilder).',
    );
    return bilder.single;
  }

  /// Zeigt das Fach [i] der Waren-Reihe den Stern (Vergleich gelöst)?
  bool packungFachMitStern(int i) => sichtbar('packung_ware_stern_$i');

  /// Zahl der Sterne im Fortschritts-Chip der Kopfzeile (einer je Vergleich:
  /// `packung_fortschritt_<i>` unter `packung_fortschritt`).
  int packungFortschrittSterne() {
    final chip = find.byKey(const Key('packung_fortschritt'));
    var n = 0;
    while (find
        .descendant(
          of: chip,
          matching: find.byKey(Key('packung_fortschritt_$n')),
        )
        .evaluate()
        .isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Zahl der vollen Sterne im Fortschritts-Chip (gelöste Vergleiche).
  int packungFortschrittVoll() {
    final chip = find.byKey(const Key('packung_fortschritt'));
    var voll = 0;
    for (var i = 0; ; i++) {
      final stern = find.descendant(
        of: chip,
        matching: find.byKey(Key('packung_fortschritt_$i')),
      );
      if (stern.evaluate().isEmpty) break;
      if (tester.widget<SymbolBild>(stern).symbol == Symbol.stern) voll++;
    }
    return voll;
  }

  /// Der Wortlaut des Knopfs `packung_weiter` („Weiter!“ oder „Fertig!“);
  /// `null`, wenn kein Knopf steht.
  String? packungWeiterLabel() {
    final knopf = find.byKey(const Key('packung_weiter'));
    if (knopf.evaluate().isEmpty) return null;
    return tester.widget<PrimaryCtaButton>(knopf).label;
  }

  /// Der Bild-Name des Abzeichens der Belohnung (`packung_abzeichen`): die
  /// große Packung.
  String packungAbzeichenBild() {
    final bilder = assetNamenIn(find.byKey(const Key('packung_abzeichen')));
    expect(bilder, hasLength(1), reason: 'Die Belohnung trägt ihr Bild.');
    return bilder.single;
  }

  /// Trägt der Knopf mit dem Schlüssel [schluessel] ein Bild oder Symbol
  /// (ohne Lesen erkennbar)?
  bool knopfTraegtBild(String schluessel) => find
      .descendant(
        of: find.byKey(Key(schluessel)),
        matching: find.byWidgetPredicate((w) => w is Image || w is SymbolBild),
      )
      .evaluate()
      .isNotEmpty;

  // -------------------------------------------------------------------------
  // Schritte: tippen, wählen, weiter, nochmal
  // -------------------------------------------------------------------------

  /// Das Kind tippt die Packung [name] an: Die Tippfläche ist ≥ 48 dp und
  /// treffbar. Liefert, wie weit die Packung in den Frames nach dem Tipp
  /// seitlich ausschlägt (dp) – das Wackeln nach einem Fehlversuch –, und
  /// wartet, bis der Bildschirm ruhig steht.
  Future<double> _tippAufPackung(String name, {required String wo}) async {
    final flaeche = packung(name);
    expect(
      flaeche,
      findsOneWidget,
      reason: '$wo: Die $name Packung steht auf dem Bildschirm.',
    );
    expect(
      packungsWaehlbar(name),
      isTrue,
      reason: '$wo: Die $name Packung lässt sich antippen.',
    );
    expect(
      flaeche.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die $name Packung ist treffbar.',
    );
    expect(
      tester.getSize(flaeche).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Tippfläche der $name Packung ist ≥ 48 dp.',
    );
    final start = tester.getRect(flaeche).left;
    await tester.tap(flaeche);
    // Die Rückmeldung startet im darauffolgenden Frame; das Wackeln (450 ms)
    // in Frames je 60 ms messen.
    await tester.pump();
    var hoechste = 0.0;
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      if (flaeche.evaluate().isEmpty) break;
      final abweichung = (tester.getRect(flaeche).left - start).abs();
      if (abweichung > hoechste) hoechste = abweichung;
    }
    await tester.pumpAndSettle();
    return hoechste;
  }

  /// Das Kind tippt die teure Packung an – ein Fehlversuch: Die Packung
  /// wackelt (eine freundliche Bewegung, kein Vorwurf), beide Stückpreis-Karten
  /// tragen den goldenen Rand, kein Stern, kein Weiter, derselbe Vergleich
  /// bleibt (dieselbe Ware, dieselben Stückpreise), der Fortschritts-Chip
  /// zählt nicht, Kosmo verweist mit einem kindgerechten Satz auf den Preis je
  /// Stück, beide Packungen bleiben wählbar.
  Future<void> packungFalschTippen({required String wo}) async {
    final teuer = teurePackung();
    final stueckpreisDavor = {
      for (final n in packungsNamen) n: stueckpreisAn(n).stuecke,
    };
    final wareDavor = packungWare('gross');
    final vollDavor = packungFortschrittVoll();
    final zuvor = gesprochen.length;
    final ausschlag = await _tippAufPackung(teuer, wo: wo);

    expect(
      ausschlag,
      greaterThan(1),
      reason:
          '$wo: Die getippte ($teuer) Packung wackelt – die Rückmeldung ohne '
          'Vorwurf (größter Ausschlag $ausschlag dp).',
    );
    for (final n in packungsNamen) {
      expect(
        stueckpreisHervorgehoben(n),
        isTrue,
        reason:
            '$wo: Die Stückpreis-Karte der $n Packung ist hervorgehoben '
            '(goldener Rand um die Münzen): Das Kind vergleicht die Stückpreise '
            'noch einmal (Entwurf: „beide Stückpreis-Reihen werden '
            'hervorgehoben“).',
      );
      expect(
        stueckpreisAn(n).stuecke,
        stueckpreisDavor[n],
        reason: '$wo: Der Stückpreis der $n Packung ist unverändert – derselbe Vergleich.',
      );
      expect(
        sternAufPackung(n),
        isFalse,
        reason: '$wo: Kein Stern auf der $n Packung – noch nicht gelöst.',
      );
      expect(
        packungsWaehlbar(n),
        isTrue,
        reason: '$wo: Die $n Packung bleibt wählbar – das Kind versucht es noch einmal.',
      );
    }
    expect(
      packungWare('gross'),
      wareDavor,
      reason: '$wo: Dieselbe Ware steht in den Packungen – derselbe Vergleich.',
    );
    expect(
      packungFortschrittVoll(),
      vollDavor,
      reason: '$wo: Der Fortschritts-Chip zählt den Fehlversuch nicht als gelöst.',
    );
    expect(
      sichtbar('packung_weiter'),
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
      contains('stück'),
      reason: '$wo: Kosmo verweist auf den Preis je Stück („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('münz'),
      reason: '$wo: Kosmo sagt: schau auf die Münzen („$satz“).',
    );
  }

  /// Das Kind tippt die günstige Packung an – der Vergleich [vergleich]
  /// (1-basiert) ist gelöst: Ein Stern springt auf die Packung (nicht auf die
  /// andere), der Fortschritts-Chip zählt [vergleich] volle Sterne, das Fach
  /// der Waren-Reihe zeigt den Stern, Kosmo lobt mit genau einem Satz,
  /// „Weiter!“ bzw. „Fertig!“ steht da, die Packungen lassen sich nicht mehr
  /// antippen, keine Hervorhebung mehr, keine Belohnung vor „Weiter“.
  Future<void> packungRichtigTippen({
    required int vergleich,
    required String wo,
  }) async {
    final guenstig = guenstigePackung();
    final teuer = teurePackung();
    expect(
      sternAufPackung(guenstig) || sternAufPackung(teuer),
      isFalse,
      reason: '$wo: Vor der Wahl trägt keine Packung einen Stern.',
    );
    final zuvor = gesprochen.length;
    await _tippAufPackung(guenstig, wo: wo);

    expect(
      sternAufPackung(guenstig),
      isTrue,
      reason:
          '$wo: Auf der $guenstig Packung (je Stück weniger Münzen) springt der '
          'Stern – richtig, ohne Lesen zu sehen.',
    );
    expect(
      sternAufPackung(teuer),
      isFalse,
      reason: '$wo: Die $teuer Packung trägt keinen Stern.',
    );
    expect(
      packungFortschrittVoll(),
      vergleich,
      reason:
          '$wo: Der Fortschritts-Chip zählt $vergleich vollen Stern(e) – '
          'Vergleich $vergleich gelöst.',
    );
    expect(
      packungFachMitStern(vergleich - 1),
      isTrue,
      reason: '$wo: Das Fach ${vergleich - 1} der Waren-Reihe zeigt den Stern.',
    );
    expect(
      sichtbar('packung_weiter'),
      isTrue,
      reason: '$wo: Nach der richtigen Wahl steht der Weiter-Knopf.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason:
          '$wo: Erst „Weiter!“/„Fertig!“ bringt den nächsten Vergleich oder '
          'die Belohnung.',
    );
    for (final n in packungsNamen) {
      expect(
        packungsWaehlbar(n),
        isFalse,
        reason: '$wo: Die $n Packung lässt sich nach der Lösung nicht mehr antippen.',
      );
      expect(
        stueckpreisHervorgehoben(n),
        isFalse,
        reason: '$wo: Die Stückpreis-Karte der $n Packung ist nicht mehr hervorgehoben.',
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
  /// (der letzte): „Weiter!“ bringt den nächsten Vergleich – eine andere Ware
  /// in beiden Packungen und im Fach der Waren-Reihe, frische Stückpreise ohne
  /// Hervorhebung, kein Stern, kein Weiter, beide Packungen wählbar, der Chip
  /// zeigt die gelösten Sterne, Kosmo schweigt; „Fertig!“ bringt die Belohnung
  /// „Günstig gekauft!“ mit [sterne] Sternen, dem Packungs-Bild und Kosmos
  /// Jubel, alle Sterne des Chips voll.
  Future<void> packungWeiterTippen({
    required int vergleich,
    required int vergleiche,
    required String wo,
    int sterne = 0,
  }) async {
    final knopf = find.byKey(const Key('packung_weiter'));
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
      packungWeiterLabel(),
      letzte ? 'Fertig!' : 'Weiter!',
      reason:
          '$wo: In ${letzte ? 'dem letzten Vergleich heißt der Knopf „Fertig!“' : 'dem Vergleich $vergleich heißt der Knopf „Weiter!“'}.',
    );
    // Ohne Lesen unterscheidet das Kind die Knöpfe am Symbol.
    expect(
      symboleAuf('packung_weiter'),
      letzte ? {'haken'} : {'pfeilRechtsAktion'},
      reason:
          '$wo: „${letzte ? 'Fertig!' : 'Weiter!'}“ trägt '
          '${letzte ? 'den Haken' : 'den Pfeil'} – ohne Lesen vom anderen Knopf '
          'zu unterscheiden.',
    );
    final wareDavor = packungWareImFach(vergleich - 1);
    final zuvor = gesprochen.length;
    await tester.tap(knopf);
    await tester.pumpAndSettle();

    if (!letzte) {
      expect(
        gesprochen.length,
        zuvor,
        reason: '$wo: Der nächste Vergleich hat keinen eigenen Satz – Kosmo schweigt.',
      );
      final neueWare = packungWareImFach(vergleich);
      expect(
        neueWare,
        isNot(wareDavor),
        reason:
            '$wo: Der nächste Vergleich zeigt eine andere Ware ($neueWare statt '
            '$wareDavor).',
      );
      for (final n in packungsNamen) {
        expect(
          packungWare(n),
          {neueWare},
          reason: '$wo: In der $n Packung liegt die neue Ware als Stück-Symbole – '
              'in beiden Packungen dieselbe.',
        );
        expect(
          packungStueckBild(n),
          neueWare,
          reason: '$wo: Vor dem Stückpreis der $n Packung steht die neue Ware als Bild.',
        );
        expect(
          sternAufPackung(n),
          isFalse,
          reason: '$wo: Kein Stern auf der $n Packung – der neue Vergleich ist offen.',
        );
        expect(
          stueckpreisHervorgehoben(n),
          isFalse,
          reason: '$wo: Die Stückpreis-Karte der $n Packung ist nicht mehr hervorgehoben.',
        );
        expect(
          packungsWaehlbar(n),
          isTrue,
          reason: '$wo: Die $n Packung ist wieder wählbar.',
        );
      }
      expect(
        packungFachMitStern(vergleich - 1),
        isTrue,
        reason: '$wo: Das Fach des gelösten Vergleichs zeigt weiter den Stern.',
      );
      expect(
        packungFachMitStern(vergleich),
        isFalse,
        reason: '$wo: Das Fach des neuen Vergleichs hat keinen Stern.',
      );
      expect(
        packungFortschrittSterne(),
        vergleiche,
        reason: '$wo: Der Fortschritts-Chip zeigt weiter $vergleiche Sterne.',
      );
      expect(
        packungFortschrittVoll(),
        vergleich,
        reason: '$wo: Der Fortschritts-Chip zählt $vergleich vollen Stern(e).',
      );
      expect(
        sichtbar('packung_weiter'),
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
      find.text('Günstig gekauft!'),
      findsOneWidget,
      reason: '$wo: Die Belohnung feiert die günstige Packung.',
    );
    expect(
      belohnungsSterne(),
      sterne,
      reason:
          '$wo: Die Belohnung zeigt $sterne volle Stern(e) – Sterne nach der '
          'Regel des Spielstands (0 Fehler → 3, 1–2 Fehler → 2, ab 3 → 1).',
    );
    expect(
      packungAbzeichenBild(),
      'packung_gross',
      reason: '$wo: Das Abzeichen der Belohnung zeigt die Packung als Bild.',
    );
    expect(
      packungFortschrittVoll(),
      vergleiche,
      reason: '$wo: Alle $vergleiche Sterne des Fortschritts-Chips sind voll.',
    );
    expect(
      sichtbar('packung_weiter'),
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
  /// auf den Packungen, keine Hervorhebung, kein Weiter, beide Packungen
  /// wählbar, kein Fach mit Stern, Kosmo sagt die Regel ([satzIntro] – derselbe
  /// Satz wie im Intro).
  Future<void> packungNochmalTippen({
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
      sichtbar('packung_los'),
      isFalse,
      reason: '$wo: Kein neues Intro – das Spiel ist gleich im Spiel.',
    );
    expect(
      packungFortschrittSterne(),
      vergleiche,
      reason: '$wo: Der Fortschritts-Chip zeigt $vergleiche Sterne.',
    );
    expect(
      packungFortschrittVoll(),
      0,
      reason: '$wo: Alle Sterne des Chips sind leer – ein neues Spiel.',
    );
    for (var i = 0; i < vergleiche; i++) {
      expect(
        packungFachMitStern(i),
        isFalse,
        reason: '$wo: Das Fach $i der Waren-Reihe hat keinen Stern.',
      );
    }
    for (final n in packungsNamen) {
      expect(
        sternAufPackung(n),
        isFalse,
        reason: '$wo: Kein Stern auf der $n Packung.',
      );
      expect(
        stueckpreisHervorgehoben(n),
        isFalse,
        reason: '$wo: Die Stückpreis-Karte der $n Packung ist nicht hervorgehoben.',
      );
      expect(
        packungsWaehlbar(n),
        isTrue,
        reason: '$wo: Die $n Packung ist gleich wählbar.',
      );
    }
    expect(
      sichtbar('packung_weiter'),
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

  // -------------------------------------------------------------------------
  // Prüfungen: Werte je Stufe, ohne Lesen, Layout
  // -------------------------------------------------------------------------

  /// Prüft den laufenden Vergleich – gelesen als Stück-Symbole und Münz-Reihen
  /// der beiden Packungen – gegen die Werte der Stufe: Die große Packung hat
  /// mehr Stücke als die kleine; die Stückpreise liegen im 50-ct-Schritt ab
  /// [PackungStufeWerte.minStueckCent], sind verschieden und unterscheiden
  /// sich um mindestens [PackungStufeWerte.minUnterschiedCent]; die
  /// Gesamtpreise liegen zwischen 1 € und
  /// [PackungStufeWerte.maxGesamtCent] und sind so groß wie Stückzahl ×
  /// Stückpreis (die Bilder zeigen zusammen, was in der Packung ist – das
  /// Kind rechnet das nicht, es sieht es); bis Stufe 2 lauter 1-€-Stücke (je
  /// Stückpreis höchstens eine halbe Münze am Ende) ohne Ziffer, Gesamtpreise
  /// in ganzen Euro; ab Stufe 3 die Standard-Stückelung mit der Ziffer des
  /// Betrags daneben. Liefert die Namen der günstigeren und der teureren
  /// Packung.
  ({String guenstig, String teuer}) pruefePackungVergleich(
    PackungStufeWerte stufe, {
    required String wo,
  }) {
    final stueck = {for (final n in packungsNamen) n: stueckpreisAn(n)};
    final gesamt = {for (final n in packungsNamen) n: gesamtpreisAn(n)};
    final stuecke = {for (final n in packungsNamen) n: stueckeIn(n)};
    expect(
      stuecke['gross'],
      greaterThan(stuecke['klein']!),
      reason:
          '$wo: Die große Packung zeigt mehr Stück-Symbole als die kleine '
          '(${stuecke['gross']} vs. ${stuecke['klein']}) – ohne Lesen als die '
          'große zu erkennen.',
    );
    for (final n in packungsNamen) {
      final p = stueck[n]!;
      final g = gesamt[n]!;
      expect(
        stuecke[n],
        greaterThan(0),
        reason: '$wo: In der $n Packung liegt mindestens ein Stück als Symbol.',
      );
      expect(
        p.cent,
        greaterThanOrEqualTo(stufe.minStueckCent),
        reason:
            '$wo: Ein Stück der $n Packung kostet mindestens 50 ct (gelesen: '
            '${p.stuecke}).',
      );
      expect(
        p.cent % 50,
        0,
        reason:
            '$wo: Der Stückpreis der $n Packung liegt im 50-ct-Schritt – die '
            'halbe Münze ist die feinste Einheit (gelesen: ${p.cent} Cent).',
      );
      expect(
        g.cent,
        greaterThanOrEqualTo(100),
        reason:
            '$wo: Die $n Packung kostet mindestens 1 € (Konzept A2; gelesen: '
            '${g.stuecke}).',
      );
      expect(
        g.cent,
        lessThanOrEqualTo(stufe.maxGesamtCent),
        reason:
            '$wo: Die $n Packung kostet höchstens ${stufe.maxGesamtCent ~/ 100} € '
            '(Konzept A2, ${stufe.alter} Jahre; gelesen: ${g.stuecke}).',
      );
      expect(
        g.cent,
        stuecke[n]! * p.cent,
        reason:
            '$wo: Der Gesamtpreis der $n Packung (${g.cent} Cent) ist Stückzahl '
            '× Stückpreis (${stuecke[n]} × ${p.cent} Cent) – die Bilder zeigen '
            'zusammen, was in der Packung ist.',
      );
      if (stufe.einEuroStuecke) {
        expect(
          p.stuecke.where((c) => c == 50).length,
          lessThanOrEqualTo(1),
          reason:
              '$wo: Der Stückpreis der $n Packung besteht aus 1-€-Stücken und '
              'höchstens einer halben Münze – das Kind zählt sie (Tabelle 1: bis '
              'Stufe 2 ganze Euro, gezählt; gelesen: ${p.stuecke}).',
        );
        expect(
          p.stuecke.every((c) => c == 100 || c == 50),
          isTrue,
          reason:
              '$wo: Der Stückpreis der $n Packung besteht nur aus 1-€-Stücken '
              'und höchstens einer halben Münze (gelesen: ${p.stuecke}).',
        );
        expect(
          g.stuecke,
          everyElement(100),
          reason:
              '$wo: Der Gesamtpreis der $n Packung besteht aus 1-€-Stücken – '
              'ganze Euro, gezählt, nicht gerechnet (Tabelle 1: bis Stufe 2; '
              'gelesen: ${g.stuecke}).',
        );
        expect(
          p.ziffer,
          isNull,
          reason:
              '$wo: Neben den Münzen des Stückpreises steht keine Ziffer – bis '
              'Stufe 2 wird gezählt, nicht gelesen (gelesen: ${p.ziffer}).',
        );
        expect(
          g.ziffer,
          isNull,
          reason:
              '$wo: Neben den Münzen des Gesamtpreises steht keine Ziffer – bis '
              'Stufe 2 wird gezählt, nicht gelesen (gelesen: ${g.ziffer}).',
        );
      } else {
        expect(
          p.ziffer,
          MuenzReihe.kurz(p.cent),
          reason:
              '$wo: Ab Stufe 3 steht die Ziffer „${MuenzReihe.kurz(p.cent)}“ neben '
              'den Münzen des Stückpreises der $n Packung (gelesen: ${p.ziffer}).',
        );
        expect(
          g.ziffer,
          MuenzReihe.kurz(g.cent),
          reason:
              '$wo: Ab Stufe 3 steht die Ziffer „${MuenzReihe.kurz(g.cent)}“ neben '
              'den Münzen des Gesamtpreises der $n Packung (gelesen: ${g.ziffer}).',
        );
      }
    }
    final gross = stueck['gross']!.cent;
    final klein = stueck['klein']!.cent;
    expect(
      gross,
      isNot(klein),
      reason: '$wo: Die beiden Packungen kosten je Stück verschiedenes ($gross / $klein).',
    );
    expect(
      (gross - klein).abs(),
      greaterThanOrEqualTo(stufe.minUnterschiedCent),
      reason:
          '$wo: Der Stückpreis-Unterschied beträgt mindestens '
          '${stufe.minUnterschiedCent} Cent – die halbe Münze (gelesen: '
          '${(gross - klein).abs()} Cent).',
    );
    return (
      guenstig: gross < klein ? 'gross' : 'klein',
      teuer: gross < klein ? 'klein' : 'gross',
    );
  }

  /// Prüft, dass „Große oder kleine Packung“ ohne Lesen und ohne Rechnen
  /// spielbar ist: keine Tastatur; jeder Knopf, der gerade steht, trägt ein
  /// Bild; die Packungen sind Bilder (groß und klein – verschiedene); der
  /// Inhalt einer Packung ist dieselbe Ware wie das Stück vor dem Stückpreis;
  /// Gesamtpreis und Stückpreis stehen als Münzen da – bis Stufe 2 ohne jeden
  /// Text in den Packungs-Karten, ab Stufe 3 nur die Ziffern daneben; der
  /// Fortschritts-Chip zeigt nur Sterne (voll oder leer); Waren-Reihe und die
  /// Bild-Demo neben Kosmo kommen ohne Text aus; auf dem ganzen Bildschirm
  /// steht kein Rechenausdruck.
  void pruefePackungOhneLesen({
    required PackungStufeWerte stufe,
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
      'packung_los',
      'packung_weiter',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      if (!sichtbar(schluessel)) continue;
      knoepfe++;
      expect(
        knopfTraegtBild(schluessel),
        isTrue,
        reason: '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    final zeile = find.byKey(const Key('packung_packungen'));
    if (zeile.evaluate().isEmpty) return;
    expect(
      packungsBild('gross'),
      {'packung_gross'},
      reason:
          '$wo: Die große Packung zeigt ihre Packungs-Grafik – ohne Lesen als '
          'die große zu erkennen.',
    );
    expect(
      packungsBild('klein'),
      {'packung_klein'},
      reason:
          '$wo: Die kleine Packung zeigt ihre Packungs-Grafik – ohne Lesen als '
          'die kleine zu erkennen.',
    );
    expect(
      tester.getRect(packung('gross')).left,
      lessThan(tester.getRect(packung('klein')).left),
      reason: '$wo: Die große Packung steht links, die kleine rechts.',
    );
    for (final n in packungsNamen) {
      final ware = packungWare(n);
      expect(
        ware,
        hasLength(1),
        reason:
            '$wo: Der Inhalt der $n Packung zeigt genau eine Ware als Stück-'
            'Symbole (gelesen: $ware).',
      );
      expect(
        packungStueckBild(n),
        ware.single,
        reason:
            '$wo: Vor dem Stückpreis der $n Packung steht dieselbe Ware wie im '
            'Inhalt – „ein Stück kostet“ nur als Bild.',
      );
      for (final karte in ['packung_preis_$n', 'packung_stueckpreis_$n']) {
        expect(
          find.descendant(
            of: find.byKey(Key(karte)),
            matching: find.byType(GeldStueckWidget),
          ),
          findsWidgets,
          reason:
              '$wo: Die Karte „$karte“ zeigt den Preis als Münzen – das Kind '
              'zählt bzw. vergleicht sie, statt zu lesen oder zu rechnen.',
        );
      }
      // Die Zeile „ein Stück kostet“: Stück-Bild → Pfeil → Münzen – kein Text.
      final stueckpreis = find.byKey(Key('packung_stueckpreis_$n'));
      expect(
        find.descendant(
          of: stueckpreis,
          matching: find.byWidgetPredicate(
            (w) => w is SymbolBild && w.symbol == Symbol.pfeilRechts,
          ),
        ),
        findsOneWidget,
        reason:
            '$wo: Die Stückpreis-Zeile der $n Packung zeigt Stück → Pfeil → '
            'Münzen als Bilder.',
      );
    }
    expect(
      packungWare('gross'),
      packungWare('klein'),
      reason:
          '$wo: Beide Packungen enthalten dieselbe Ware – das Kind vergleicht '
          'nur die Preise je Stück.',
    );
    final texte = find
        .descendant(of: zeile, matching: find.byType(Text))
        .evaluate()
        .length;
    expect(
      texte,
      stufe.mitZiffer ? 4 : 0,
      reason: stufe.mitZiffer
          ? '$wo: In den Packungs-Karten steht nur die Ziffer der vier Preise – '
                'sonst nichts zu lesen.'
          : '$wo: In den Packungs-Karten steht kein Text – Packung, Stücke und '
                'Münzen sagen alles.',
    );
    for (var i = 0; i < packungFortschrittSterne(); i++) {
      expect(
        tester.widget<SymbolBild>(find.byKey(Key('packung_fortschritt_$i'))).symbol,
        anyOf(Symbol.stern, Symbol.sternLeer),
        reason: '$wo: Der Fortschritts-Chip zeigt im Fach $i einen Stern – voll '
            'oder leer, ohne Text.',
      );
    }
    for (final schluessel in const [
      'packung_fortschritt',
      'packung_warenreihe',
    ]) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      expect(
        find.descendant(of: bereich, matching: find.byType(Text)),
        findsNothing,
        reason: '$wo: „$schluessel“ kommt ohne Text aus – nur Bilder und Symbole.',
      );
    }
    final demo = find.byKey(const Key('packung_demo'));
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
        reason: '$wo: Die Bild-Demo zeigt Bilder (Stück → teurer → billiger → Stern).',
      );
    }
    // Kein Rechenausdruck auf dem ganzen Bildschirm (auch Kosmos Satz und die
    // Knöpfe nicht): Das Kind vergleicht nur Bilder.
    for (final e
        in find
            .descendant(
              of: find.byKey(const Key('ort_screen_packung')),
              matching: find.byType(Text),
            )
            .evaluate()) {
      final text = (e.widget as Text).data ?? '';
      expect(
        rechenAusdruck.hasMatch(text),
        isFalse,
        reason: '$wo: Auf dem Bildschirm steht kein Rechenausdruck („$text“).',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Überlappung nur erlaubt, wenn das eine Element im anderen liegt (Vorfahre
  /// und Nachfahre) und vollständig enthalten ist; jede andere – Teilüberlappung
  /// oder zwei fremde Elemente – scheitert.
  void pruefePackungLayout(String wo, {Finder? bereich}) {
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
