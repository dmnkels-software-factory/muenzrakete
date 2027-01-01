import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show pruefeBedienbarkeit, sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap2_kit.dart';
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP6 (Issue „Sechs neue Welten mit 18
/// Minispielen“): Kosmo hat Hunger auf dem Brauchwas.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]) und betreten den Brauchwas wie in AP4
/// ([SechsWeltenAp4Schritte.brauchwasBetreten]). Dazu kommen die Schritte und
/// Lesungen von „Kosmo hat Hunger“ – alles vom Bildschirm gelesen, nicht aus
/// dem Spielzustand:
///
/// - [kosmoHungerWerteJeStufe]: Zahl der Runden und der Teller je Runde je
///   Altersstufe – aus Tabelle 1 der Spezifikation (Spalten 1–3 auf die drei
///   Altersstufen der App).
/// - [snackIstGesund]: was auf den Tellern stehen kann – Allgemeinwissen
///   („Brot oder Bonbon?“: Brot und Apfel machen Kosmo satt und stark, Bonbon
///   und Schokolade sind Süßigkeiten), keine Annahme über die Oberfläche.
///   Die Teller tragen nur das Bild des Snacks; das Kind erkennt Brot und
///   Bonbon am Bild, der Test am Bild-Dateinamen.
/// - [SechsWeltenAp6Schritte.kosmoHungerOeffnen]: Die Kachel ist offen (kein
///   Schloss) und öffnet das Spiel.
/// - [SechsWeltenAp6Schritte.tellerAufDemTisch],
///   [SechsWeltenAp6Schritte.snackAuf], [SechsWeltenAp6Schritte.gesundeTeller],
///   [SechsWeltenAp6Schritte.suesseTeller]: was auf dem Tisch steht – die
///   Teller von links nach rechts und der Snack auf jedem als Bild.
/// - [SechsWeltenAp6Schritte.kosmoGesicht]: Kosmos Stimmung als Gesicht
///   („kosmo_hunger“, „kosmo_satt“ froh, „kosmo_zahnweh“);
///   [SechsWeltenAp6Schritte.folgeSymbol]: die Folge der Wahl neben Kosmo
///   („herz“, „zahnweh“ oder nichts);
///   [SechsWeltenAp6Schritte.reihenFach]: das Fach einer Runde in der
///   Stimmungs-Reihe („frage“ offen, „herz“ froh, „zahnweh“ Zahnweh) – im
///   Feld und im Fortschritts-Chip der Kopfzeile.
/// - [SechsWeltenAp6Schritte.suessigkeitWaehlen]: das Kind tippt einen süßen
///   Teller an – Kosmo lacht erst (kein Weiter), dann kommt die Zahnweh
///   (Zahn-Symbol, trauriges Gesicht, Kosmo erklärt ohne Vorwurf);
///   [SechsWeltenAp6Schritte.gesundWaehlen]: das Kind tippt einen gesunden
///   Teller an – Kosmo ist froh, ein Herz erscheint;
///   [SechsWeltenAp6Schritte.weiterTippen]: „Weiter!“ (nächste Runde) bzw.
///   „Fertig!“ (Belohnung „Kosmo ist satt!“).
/// - [SechsWeltenAp6Schritte.pruefeKosmoHungerOhneLesen]: keine Tastatur,
///   jeder Knopf trägt ein Bild, jeder Teller seinen Snack als Bild, Kosmo
///   ist ein Bild, die Folge, die Stimmungs-Reihe und die Demo kommen ohne
///   Text aus.
/// - [SechsWeltenAp6Schritte.pruefeKosmoHungerLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt.

/// Die Werte von „Kosmo hat Hunger“ je Altersstufe aus Tabelle 1 der
/// Spezifikation (Spalten 1–3 auf die drei Altersstufen der App: 6–7, 8–9,
/// 10 Jahre): „3 Runden, 2 Snacks“ / „4 Runden, 2 Snacks“ / „4 Runden,
/// 3 Snacks“.
typedef KosmoHungerStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Zahl der Runden (je Runde eine Folge für Kosmo).
  int runden,

  /// Zahl der Teller je Runde (= Auswahlmöglichkeiten).
  int snacks,
});

const List<KosmoHungerStufeWerte> kosmoHungerWerteJeStufe = [
  (alter: 7, runden: 3, snacks: 2),
  (alter: 9, runden: 4, snacks: 2),
  (alter: 10, runden: 4, snacks: 3),
];

/// Was auf den Tellern stehen kann (Allgemeinwissen, kein UI-Wissen): Schlüssel
/// = Name der Bild-Datei unter `assets/images/`, Wert = tut es Kosmo gut?
/// Brot und Apfel machen satt und stark; Bonbon und Schokolade sind
/// Süßigkeiten – davon bekommt Kosmo Zahnweh.
const Map<String, bool> snackIstGesund = {
  'brot': true,
  'apfel': true,
  'bonbon': false,
  'schokolade': false,
};

/// Der Bild-Name (Datei unter `assets/images/` ohne Ordner und Endung) des
/// Asset-Bilds [bild].
String assetNameVon(Image bild) {
  final pfad = (bild.image as AssetImage).assetName;
  final datei = pfad.substring(pfad.lastIndexOf('/') + 1);
  return datei.endsWith('.png') ? datei.substring(0, datei.length - 4) : datei;
}

/// Ein Bild mit einem Asset (`Image.asset`)?
bool _istAssetBild(Widget w) => w is Image && w.image is AssetImage;

/// Die vollen Sterne nach der Regel des Spielstands für [fehler] Fehlversuche
/// (0 Fehler → 3, 1–2 Fehler → 2, ab 3 → 1).
int sterneFuerFehler(int fehler) => fehler <= 0
    ? 3
    : fehler <= 2
    ? 2
    : 1;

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

/// Die Schritte und Lesungen der AP6-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp6Schritte on Ap5Lauf {
  static const String _tellerPraefix = 'kosmoHunger_teller_';
  static const String _bildPraefix = 'kosmoHunger_bild_';

  /// Der Eintrag von „Kosmo hat Hunger“ in der Datei auf dem „Gerät“ (`null`,
  /// solange der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiKosmoHunger() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.brauchwas.name];
    if (eintraege is! Map) return null;
    final hunger = eintraege['kosmoHunger'];
    return hunger is Map ? Map<String, Object?>.from(hunger) : null;
  }

  /// Öffnet „Kosmo hat Hunger“ über seine Kachel: Die Kachel ist offen (kein
  /// Schloss) und ein Tipp öffnet das Spiel.
  Future<void> kosmoHungerOeffnen({required String wo}) async {
    final kachel = ortKachel('kosmoHunger');
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Kachel „Kosmo hat Hunger“ steht auf dem Bildschirm.',
    );
    expect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason:
          '$wo: Die Kachel „Kosmo hat Hunger“ ist offen – kein Schloss, das '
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
      find.byKey(const Key('ort_screen_kosmoHunger')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Kachel öffnet „Kosmo hat Hunger“.',
    );
  }

  /// Die Bild-Namen der Asset-Bilder unter [bereich] (ohne Doppelte); leer,
  /// wenn kein Bild da ist.
  Set<String> assetNamenIn(Finder bereich) => {
    for (final e
        in find
            .descendant(
              of: bereich,
              matching: find.byWidgetPredicate(_istAssetBild),
            )
            .evaluate())
      assetNameVon(e.widget as Image),
  };

  /// Die Bild-Namen der Asset-Bilder in [bereich] in Reihenfolge des Baums
  /// (mit Doppelten).
  List<String> assetNamenInReihenfolge(Finder bereich) => [
    for (final e
        in find
            .descendant(
              of: bereich,
              matching: find.byWidgetPredicate(_istAssetBild),
            )
            .evaluate())
      assetNameVon(e.widget as Image),
  ];

  /// Die Teller auf dem Tisch (die Kacheln `kosmoHunger_teller_<id>` – nicht
  /// das Teller-Geschirr `kosmoHunger_teller_teller`), von links nach rechts.
  List<String> tellerAufDemTisch() {
    final elemente = find
        .byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key as ValueKey<String>).value.startsWith(_tellerPraefix) &&
              (w.key as ValueKey<String>).value != '${_tellerPraefix}teller',
        )
        .evaluate()
        .toList();
    String idVon(Element e) => ((e.widget.key as ValueKey<String>).value)
        .substring(_tellerPraefix.length);
    double links(Element e) =>
        tester.getRect(find.byElementPredicate((x) => identical(x, e))).left;
    elemente.sort((a, b) => links(a).compareTo(links(b)));
    return [for (final e in elemente) idVon(e)];
  }

  /// Der Teller mit dem Snack [id] – im Spiel die Tippfläche, im Intro und
  /// nach der Wahl die Karte.
  Finder teller(String id) => find.byKey(Key('$_tellerPraefix$id'));

  /// Der Snack auf dem Teller [id] als Bild-Name (das Bild `kosmoHunger_bild_<id>`
  /// trägt die Datei `<snack>.png`); `null`, wenn der Teller leer gegessen ist.
  String? snackAuf(String id) {
    final bild = find.byKey(Key('$_bildPraefix$id'));
    if (bild.evaluate().isEmpty) return null;
    final image = find.descendant(
      of: bild,
      matching: find.byWidgetPredicate(_istAssetBild),
    );
    expect(
      image,
      findsOneWidget,
      reason: 'Auf dem Teller „$id“ liegt der Snack als Bild.',
    );
    return assetNameVon(tester.widget<Image>(image));
  }

  /// Tut der Snack mit der [id] Kosmo gut? (Allgemeinwissen, [snackIstGesund].)
  bool istGesund(String id) {
    final gesund = snackIstGesund[id];
    expect(
      gesund,
      isNotNull,
      reason:
          'Der Snack „$id“ ist bekannt – Brot, Apfel, Bonbon oder Schokolade '
          '(das Kind erkennt ihn am Bild).',
    );
    return gesund!;
  }

  /// Die Teller auf dem Tisch, die Kosmo guttun (Brot, Apfel) – von links.
  List<String> gesundeTeller() => [
    for (final id in tellerAufDemTisch())
      if (istGesund(id)) id,
  ];

  /// Die Teller auf dem Tisch mit Süßigkeiten (Bonbon, Schokolade) – von links.
  List<String> suesseTeller() => [
    for (final id in tellerAufDemTisch())
      if (!istGesund(id)) id,
  ];

  /// Kosmos Gesicht, wie es gerade dasteht – der Bild-Name unter
  /// `kosmoHunger_kosmo`: „kosmo_hunger“ (hat Hunger), „kosmo_satt“ (froh) oder
  /// „kosmo_zahnweh“ (Zahnweh). Ohne Lesen: Das Kind sieht die Stimmung.
  String kosmoGesicht() {
    final gesichter = assetNamenIn(find.byKey(const Key('kosmoHunger_kosmo')));
    expect(
      gesichter,
      hasLength(1),
      reason:
          'Genau ein Kosmo-Gesicht steht da (gelesen: $gesichter) – der '
          'Blenden-Wechsel ist vorbei.',
    );
    final gesicht = gesichter.single;
    expect(
      gesicht,
      anyOf('kosmo_hunger', 'kosmo_satt', 'kosmo_zahnweh'),
      reason:
          'Kosmos Gesicht zeigt Hunger, Froh oder Zahnweh (gelesen: $gesicht).',
    );
    return gesicht;
  }

  /// Das Symbol der Folge neben Kosmo (`kosmoHunger_folge`): „herz“ (gesund),
  /// „zahnweh“ (Süßigkeit, zweiter Teil) oder `null` (noch keine Folge, oder
  /// Kosmo lacht erst).
  String? folgeSymbol() {
    final symbole = assetNamenIn(find.byKey(const Key('kosmoHunger_folge')));
    if (symbole.isEmpty) return null;
    expect(
      symbole,
      hasLength(1),
      reason:
          'Höchstens ein Folge-Symbol steht neben Kosmo (gelesen: $symbole).',
    );
    return symbole.single;
  }

  /// Der Inhalt eines Fachs [bereich] (einer Runde in der Stimmungs-Reihe
  /// oder im Fortschritts-Chip), gelesen von dem, was in ihm steht – dem Fach
  /// selbst oder einem Bild darin: das Fragezeichen-Symbol („frage“, offen),
  /// sonst das Bild „herz“ (froh) oder „zahnweh“ – nie Text.
  String _fachInhalt(Finder bereich, String name) {
    expect(bereich, findsOneWidget, reason: '$name steht da.');
    expect(
      find.descendant(of: bereich, matching: find.byType(Text), matchRoot: true),
      findsNothing,
      reason: '$name kommt ohne Text aus.',
    );
    final wurzel = tester.widget(bereich);
    final symbole = <Symbol>[
      if (wurzel is SymbolBild) wurzel.symbol,
      for (final e
          in find
              .descendant(of: bereich, matching: find.byType(SymbolBild))
              .evaluate())
        (e.widget as SymbolBild).symbol,
    ];
    final bilder = [
      for (final e
          in find
              .descendant(
                of: bereich,
                matching: find.byWidgetPredicate(_istAssetBild),
                matchRoot: true,
              )
              .evaluate())
        assetNameVon(e.widget as Image),
    ];
    final inhalte = {...symbole.map((s) => s.name), ...bilder};
    expect(
      inhalte,
      hasLength(1),
      reason: '$name zeigt genau ein Zeichen (gelesen: $inhalte).',
    );
    final inhalt = inhalte.single;
    expect(
      inhalt,
      anyOf('frage', 'herz', 'zahnweh'),
      reason:
          '$name zeigt das Fragezeichen (offen), ein Herz oder einen Zahn '
          '(gelesen: $inhalt).',
    );
    return inhalt;
  }

  /// Zahl der Fächer der Stimmungs-Reihe im Feld (`kosmoHunger_reihe_<i>`).
  int faecher() {
    var n = 0;
    while (sichtbar('kosmoHunger_reihe_$n')) {
      n++;
    }
    return n;
  }

  /// Das Fach [i] (0-basiert) der Stimmungs-Reihe im Feld – die Kachel
  /// `kosmoHunger_reihe_<i>` und was in ihr steht.
  String reihenFach(int i) => _fachInhalt(
    find.byKey(Key('kosmoHunger_reihe_$i')),
    'Das Fach $i der Stimmungs-Reihe im Feld',
  );

  /// Der Fortschritts-Chip der Kopfzeile (die Reihe `kosmoHunger_fortschritt`).
  Finder _fortschrittsChip() => find.byKey(const Key('kosmoHunger_fortschritt'));

  /// Zahl der Fächer im Fortschritts-Chip der Kopfzeile
  /// (`kosmoHunger_fortschritt_<i>` unter `kosmoHunger_fortschritt`).
  int fortschrittFelder() {
    var n = 0;
    while (find
        .descendant(
          of: _fortschrittsChip(),
          matching: find.byKey(Key('kosmoHunger_fortschritt_$n')),
        )
        .evaluate()
        .isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Das Feld [i] (0-basiert) des Fortschritts-Chips in der Kopfzeile –
  /// gelesen nur innerhalb des Chips (`kosmoHunger_fortschritt`).
  String fortschrittFeld(int i) => _fachInhalt(
    find.descendant(
      of: _fortschrittsChip(),
      matching: find.byKey(Key('kosmoHunger_fortschritt_$i')),
    ),
    'Das Feld $i des Fortschritts-Chips',
  );

  /// Die Stimmungs-Reihe im Feld von links – je Runde ein Fach.
  List<String> stimmungsReihe() => [
    for (var i = 0; i < faecher(); i++) reihenFach(i),
  ];

  /// Der Wortlaut des Knopfs `kosmoHunger_weiter` („Weiter!“ oder „Fertig!“);
  /// `null`, wenn kein Knopf steht.
  String? weiterLabel() {
    final knopf = find.byKey(const Key('kosmoHunger_weiter'));
    if (knopf.evaluate().isEmpty) return null;
    return tester.widget<PrimaryCtaButton>(knopf).label;
  }

  /// Die Symbol-Namen auf dem Knopf mit dem Schlüssel [schluessel].
  Set<String> symboleAuf(String schluessel) => {
    for (final e
        in find
            .descendant(
              of: find.byKey(Key(schluessel)),
              matching: find.byType(SymbolBild),
            )
            .evaluate())
      (e.widget as SymbolBild).symbol.name,
  };

  /// Der Bild-Name des Abzeichens der Belohnung (`kosmoHunger_abzeichen`):
  /// „kosmo_satt“ oder „kosmo_zahnweh“.
  String abzeichenBild() {
    final bilder = assetNamenIn(find.byKey(const Key('kosmoHunger_abzeichen')));
    expect(bilder, hasLength(1), reason: 'Die Belohnung trägt Kosmos Bild.');
    return bilder.single;
  }

  /// Das Kind tippt den Teller „[id]“ an – die IDs der Teller davor und danach
  /// stimmen mit [davor] überein, der Tipp trifft eine Fläche ≥ 48 dp und
  /// lässt Kosmo genau einen neuen Satz sagen.
  Future<void> _tippAufTeller(String id, {required String wo}) async {
    final kachel = teller(id);
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Der Teller „$id“ steht auf dem Tisch.',
    );
    expect(
      snackAuf(id),
      id,
      reason: '$wo: Auf dem Teller „$id“ liegt der Snack als Bild („$id“).',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Teller „$id“ ist treffbar.',
    );
    expect(
      tester.getSize(kachel).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Tippfläche des Tellers „$id“ ist ≥ 48 dp.',
    );
    expect(
      sichtbar('kosmoHunger_weiter'),
      isFalse,
      reason: '$wo: Vor der Wahl gibt es kein Weiter.',
    );
    await tester.tap(kachel);
  }

  /// Das Kind tippt die Süßigkeit „[id]“ an: Sie schmeckt Kosmo erst – er
  /// lacht (Gesicht „kosmo_satt“), der Teller ist leer, Kosmo sagt „Mmh,
  /// süß!“, noch kein Zahnweh-Symbol und kein Weiter (die Folge läuft); nach
  /// der Folge (1100 ms) bekommt Kosmo Zahnweh – trauriges Gesicht
  /// („kosmo_zahnweh“), das Zahnweh-Symbol neben ihm, das Fach [runde]
  /// (1-basiert) der Stimmungs-Reihe zeigt den Zahn (im Feld und im Chip),
  /// Kosmo erklärt ohne Vorwurf, „Weiter!“ steht da, keine Belohnung.
  Future<void> suessigkeitWaehlen(
    String id, {
    required int runde,
    required String wo,
  }) async {
    expect(
      istGesund(id),
      isFalse,
      reason: '$wo: „$id“ ist eine Süßigkeit (Allgemeinwissen).',
    );
    final zuvor = gesprochen.length;
    await _tippAufTeller(id, wo: wo);

    // Teil 1: Die Süßigkeit schmeckt Kosmo – er lacht.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      kosmoGesicht(),
      'kosmo_satt',
      reason:
          '$wo: Die Süßigkeit schmeckt Kosmo zuerst – er lacht (Gesicht '
          '„kosmo_satt“), ohne Lesen zu sehen.',
    );
    expect(
      snackAuf(id),
      isNull,
      reason: '$wo: Der Teller „$id“ ist leer gegessen.',
    );
    expect(
      folgeSymbol(),
      isNull,
      reason: '$wo: Noch kein Zahnweh-Symbol – die Folge läuft.',
    );
    expect(
      sichtbar('kosmoHunger_weiter'),
      isFalse,
      reason: '$wo: Während die Folge läuft, gibt es kein Weiter.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Keine Belohnung mitten in der Runde.',
    );
    pruefeKosmoSpricht(zuvor, wo: '$wo (Teil 1: Kosmo lacht)');
    final satz1 = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz1),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz1“).',
    );
    expect(
      satz1.toLowerCase(),
      contains('süß'),
      reason: '$wo: Kosmo sagt, dass die Süßigkeit ihm schmeckt („$satz1“).',
    );

    // Teil 2: Die Zahnweh kommt.
    await tester.pumpAndSettle();
    expect(
      kosmoGesicht(),
      'kosmo_zahnweh',
      reason:
          '$wo: Dann bekommt Kosmo Zahnweh – trauriges Gesicht („kosmo_zahnweh“): '
          'die Folge der Süßigkeit, ohne Lesen zu sehen.',
    );
    expect(
      folgeSymbol(),
      'zahnweh',
      reason: '$wo: Das Zahnweh-Symbol steht neben Kosmo – ohne Lesen: au!.',
    );
    expect(
      reihenFach(runde - 1),
      'zahnweh',
      reason:
          '$wo: Das Fach der Runde $runde in der Stimmungs-Reihe zeigt den Zahn.',
    );
    expect(
      fortschrittFeld(runde - 1),
      'zahnweh',
      reason:
          '$wo: Der Fortschritts-Chip in der Kopfzeile zeigt den Zahn für Runde $runde.',
    );
    expect(
      sichtbar('kosmoHunger_weiter'),
      isTrue,
      reason: '$wo: Nach der Folge steht der Weiter-Knopf.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Die Süßigkeit beendet die Runde nicht – erst „Weiter!“.',
    );
    pruefeKosmoSpricht(zuvor + 1, wo: '$wo (Teil 2: Zahnweh)');
    final satz2 = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz2),
      isTrue,
      reason: '$wo: Kosmos Satz ist ohne Vorwurf („$satz2“).',
    );
    expect(
      satz2.toLowerCase(),
      anyOf(contains('zahnweh'), contains('zähn')),
      reason:
          '$wo: Kosmo erklärt, dass die Süßigkeit Zahnweh bringt („$satz2“).',
    );
  }

  /// Das Kind tippt den gesunden Teller „[id]“ an: Kosmo ist satt und froh
  /// (Gesicht „kosmo_satt“), das Herz steht neben ihm, der Teller ist leer,
  /// das Fach [runde] (1-basiert) der Stimmungs-Reihe zeigt das Herz (im Feld
  /// und im Chip), Kosmo lobt den Snack beim Namen, „Weiter!“/„Fertig!“ steht
  /// da, keine Belohnung.
  Future<void> gesundWaehlen(
    String id, {
    required int runde,
    required String wo,
  }) async {
    expect(
      istGesund(id),
      isTrue,
      reason: '$wo: „$id“ ist gesund (Allgemeinwissen).',
    );
    final zuvor = gesprochen.length;
    await _tippAufTeller(id, wo: wo);
    await tester.pumpAndSettle();
    expect(
      kosmoGesicht(),
      'kosmo_satt',
      reason:
          '$wo: Vom „$id“ wird Kosmo satt und froh (Gesicht „kosmo_satt“) – '
          'ohne Lesen zu sehen.',
    );
    expect(
      folgeSymbol(),
      'herz',
      reason: '$wo: Das Herz steht neben Kosmo – ohne Lesen: gut für ihn.',
    );
    expect(
      snackAuf(id),
      isNull,
      reason: '$wo: Der Teller „$id“ ist leer gegessen.',
    );
    expect(
      reihenFach(runde - 1),
      'herz',
      reason:
          '$wo: Das Fach der Runde $runde in der Stimmungs-Reihe zeigt das Herz.',
    );
    expect(
      fortschrittFeld(runde - 1),
      'herz',
      reason:
          '$wo: Der Fortschritts-Chip in der Kopfzeile zeigt das Herz für Runde $runde.',
    );
    expect(
      sichtbar('kosmoHunger_weiter'),
      isTrue,
      reason: '$wo: Nach der Folge steht der Weiter-Knopf.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Erst „Weiter!“/„Fertig!“ beendet die Runde.',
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
      contains(id),
      reason: '$wo: Kosmo lobt den Teller beim Namen („$satz“).',
    );
  }

  /// Das Kind tippt „Weiter!“ – nicht die letzte Runde ([runde] < [runden]):
  /// Kosmo hat schon wieder Hunger (Gesicht „kosmo_hunger“), die Folge ist
  /// weg, frische Teller stehen da, das Fach der letzten Runde bleibt, kein
  /// Weiter vor der Wahl, Kosmo sagt einen kindgerechten Satz mit „Hunger“.
  Future<void> weiterTippen({
    required int runde,
    required int runden,
    required String wo,
  }) async {
    final knopf = find.byKey(const Key('kosmoHunger_weiter'));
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
    final letzte = runde >= runden;
    expect(
      weiterLabel(),
      letzte ? 'Fertig!' : 'Weiter!',
      reason:
          '$wo: In ${letzte ? 'der letzten Runde heißt der Knopf „Fertig!“' : 'der Runde $runde heißt der Knopf „Weiter!“'}.',
    );
    // Ohne Lesen unterscheidet das Kind die Knöpfe am Symbol.
    expect(
      symboleAuf('kosmoHunger_weiter'),
      letzte ? {'haken'} : {'pfeilRechtsAktion'},
      reason:
          '$wo: „${letzte ? 'Fertig!' : 'Weiter!'}“ trägt '
          '${letzte ? 'den Haken' : 'den Pfeil'} – ohne Lesen vom anderen Knopf '
          'zu unterscheiden.',
    );
    final tellerDavor = tellerAufDemTisch();
    final reiheDavor = stimmungsReihe();
    final zuvor = gesprochen.length;
    await tester.tap(knopf);
    await tester.pumpAndSettle();

    if (!letzte) {
      expect(
        kosmoGesicht(),
        'kosmo_hunger',
        reason: '$wo: „Weiter!“ – Kosmo hat schon wieder Hunger.',
      );
      expect(
        folgeSymbol(),
        isNull,
        reason: '$wo: Die Folge der letzten Runde ist weg.',
      );
      expect(
        tellerAufDemTisch(),
        hasLength(tellerDavor.length),
        reason:
            '$wo: Frische Teller stehen da – so viele wie in der Runde davor.',
      );
      for (final id in tellerAufDemTisch()) {
        expect(
          snackAuf(id),
          id,
          reason:
              '$wo: Auf dem Teller „$id“ liegt der Snack als Bild – ein frischer Teller.',
        );
      }
      expect(
        stimmungsReihe(),
        reiheDavor,
        reason:
            '$wo: Die Stimmungs-Reihe bleibt wie sie war (gelesen: $reiheDavor).',
      );
      expect(
        sichtbar('kosmoHunger_weiter'),
        isFalse,
        reason: '$wo: Vor der nächsten Wahl gibt es kein Weiter.',
      );
      expect(
        sichtbar('belohnung'),
        isFalse,
        reason: '$wo: Noch keine Belohnung – Runde ${runde + 1} von $runden.',
      );
      pruefeKosmoSpricht(zuvor, wo: '$wo (Weiter)');
      final satz = zuletztGesprochen();
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
      );
      expect(
        satz.toLowerCase(),
        contains('hunger'),
        reason: '$wo: Kosmo sagt, dass er schon wieder Hunger hat („$satz“).',
      );
      return;
    }

    // Die letzte Runde: „Fertig!“ bringt die Belohnung. Kosmos Gesicht auf
    // dem Abzeichen und sein Satz folgen der Stimmungs-Reihe: Mehr Zahnweh-
    // Runden als frohe → Kosmo mit Zahnweh, freundlicher Hinweis; sonst →
    // Kosmo satt, Kosmo jubelt.
    final zahnweh = reiheDavor.where((s) => s == 'zahnweh').length;
    final froh = reiheDavor.where((s) => s == 'herz').length;
    expect(
      froh + zahnweh,
      runden,
      reason:
          '$wo: Alle $runden Fächer der Stimmungs-Reihe sind gefüllt (gelesen: $reiheDavor).',
    );
    expect(
      sichtbar('belohnung'),
      isTrue,
      reason: '$wo: „Fertig!“ bringt die Belohnung.',
    );
    expect(
      find.text('Kosmo ist satt!'),
      findsOneWidget,
      reason: '$wo: Die Belohnung feiert den satten Kosmo.',
    );
    expect(
      abzeichenBild(),
      zahnweh > froh ? 'kosmo_zahnweh' : 'kosmo_satt',
      reason:
          '$wo: Das Abzeichen der Belohnung zeigt Kosmo '
          '${zahnweh > froh ? 'mit Zahnweh (mehr Zahnweh- als frohe Runden)' : 'satt und froh'} '
          '($froh froh, $zahnweh Zahnweh).',
    );
    expect(
      belohnungsSterne(),
      sterneFuerFehler(zahnweh),
      reason:
          '$wo: Die Belohnung zeigt ${sterneFuerFehler(zahnweh)} volle Stern(e) – '
          'Sterne nach der Regel des Spielstands (0 Fehler → 3, 1–2 Fehler → 2, '
          'ab 3 → 1); $zahnweh Süßigkeit(en).',
    );
    expect(
      sichtbar('kosmoHunger_weiter'),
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
      contains('satt'),
      reason: '$wo: Kosmo sagt, dass er satt ist („$satz“).',
    );
    if (zahnweh > froh) {
      expect(
        satz.toLowerCase(),
        anyOf(contains('zähn'), contains('zahnweh'), contains('weh')),
        reason: '$wo: Kosmo bleibt beim Zahnweh freundlich („$satz“).',
      );
      expect(
        satz.toLowerCase(),
        isNot(contains('juhu')),
        reason:
            '$wo: Mit mehr Zahnweh als frohen Runden jubelt Kosmo nicht („$satz“).',
      );
    } else {
      expect(
        satz.toLowerCase(),
        anyOf(contains('juhu'), contains('stark')),
        reason: '$wo: Kosmo jubelt („$satz“).',
      );
    }
  }

  /// Prüft, dass „Kosmo hat Hunger“ ohne Lesen spielbar ist: keine Tastatur;
  /// jeder Knopf, der gerade steht, trägt ein Bild; jeder Teller mit Snack
  /// trägt den Snack als Bild und das Geschirr als Bild; die Snacks einer
  /// Runde sehen paarweise verschieden aus (Brot statt Bonbon); Kosmo ist ein
  /// Bild (sein Gesicht zeigt die Stimmung); die Folge, die Fächer der
  /// Stimmungs-Reihe und der Fortschritts-Chip und die Bild-Demo neben Kosmo
  /// kommen ohne Text aus.
  void pruefeKosmoHungerOhneLesen({required String wo}) {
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
      'kosmoHunger_los',
      'kosmoHunger_weiter',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      if (!sichtbar(schluessel)) continue;
      knoepfe++;
      expect(
        bilderAuf(schluessel),
        isNotEmpty,
        reason:
            '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen '
            'erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    final teller = tellerAufDemTisch();
    expect(teller, isNotEmpty, reason: '$wo: Teller stehen auf dem Tisch.');
    final bilder = <String, Set<String>>{};
    for (final id in teller) {
      final kachel = this.teller(id);
      bilder[id] = assetNamenIn(kachel);
      expect(
        bilder[id],
        contains('teller'),
        reason: '$wo: Der Teller „$id“ zeigt das Geschirr als Bild.',
      );
      if (snackAuf(id) != null) {
        expect(
          bilder[id],
          contains(id),
          reason:
              '$wo: Der Teller „$id“ trägt den Snack als Bild – ohne Lesen als '
              'Brot, Apfel, Bonbon oder Schokolade zu erkennen.',
        );
        expect(
          snackIstGesund.containsKey(id),
          isTrue,
          reason:
              '$wo: Der Snack „$id“ ist ohne Lesen einer der bekannten Snacks.',
        );
      }
    }
    for (final a in teller) {
      for (final b in teller) {
        if (a == b) continue;
        expect(
          bilder[a],
          isNot(equals(bilder[b])),
          reason:
              '$wo: Die Teller „$a“ und „$b“ zeigen verschiedene Bilder – das '
              'Kind unterscheidet Brot und Bonbon ohne Lesen.',
        );
      }
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('kosmoHunger_kosmo')),
        matching: find.byWidgetPredicate(_istAssetBild),
      ),
      findsWidgets,
      reason: '$wo: Kosmo ist ein Bild – sein Gesicht zeigt die Stimmung.',
    );
    kosmoGesicht();
    folgeSymbol();
    for (var i = 0; i < faecher(); i++) {
      reihenFach(i);
    }
    for (var i = 0; i < fortschrittFelder(); i++) {
      fortschrittFeld(i);
    }
    for (final schluessel in const [
      'kosmoHunger_reihe',
      'kosmoHunger_fortschritt',
      'kosmoHunger_kopfzeile',
      'kosmoHunger_teller',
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
    final demo = find.byKey(const Key('kosmoHunger_demo'));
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
        reason: '$wo: Die Bild-Demo zeigt Bilder (Brot → Kosmo froh → Herz).',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Überlappung nur erlaubt, wenn das eine Element im anderen liegt (Vorfahre
  /// und Nachfahre) und vollständig enthalten ist; jede andere – Teilüberlappung
  /// oder zwei fremde Elemente – scheitert.
  void pruefeKosmoHungerLayout(String wo, {Finder? bereich}) {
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
