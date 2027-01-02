import 'package:flutter/rendering.dart' show RenderAnimatedOpacityMixin;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart' show SechsWeltenAp6Schritte;
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP10 (Issue „Sechs neue Welten mit 18
/// Minispielen“): den Fleißstern betreten und die drei Jobs spielen.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]), betreten den Fleißstern wie in AP7 den
/// Schnäppchen-Stern ([SechsWeltenAp10Schritte.fleissSternBetreten]) und
/// öffnen den Ort über seine Kachel ([SechsWeltenAp10Schritte.jobsOeffnen]).
/// Alles, was das Kind entscheidet, lesen die Tests vom Bildschirm – nicht aus
/// dem Spielzustand:
///
/// - [jobsWerteJeStufe]: Tempo und Lohn je Altersstufe aus Tabelle 1 der
///   Spezifikation (Spalten 1–3 auf die drei Altersstufen der App) – Zeitlimit
///   je Job, Zahl der Einheiten, Lohn je Einheit –, dazu die Stücke, in denen
///   das Kind den Lohn sieht.
/// - [SechsWeltenAp10Schritte.uhrSekunden]: die Zahl auf der Uhr im Kopf
///   (Restsekunden); [SechsWeltenAp10Schritte.lohnCent]: die Münzsumme im
///   Lohntopf; [SechsWeltenAp10Schritte.jobsFortschrittVoll]: die vollen
///   Sterne je Job.
/// - [SechsWeltenAp10Schritte.farbIndex]: der Farbpunkt am Paket bzw. an einer
///   Kiste – so, wie das Kind ihn vergleicht (gleiche Farbe → dieselbe Kiste);
///   [SechsWeltenAp10Schritte.richtigeKiste] /
///   [SechsWeltenAp10Schritte.falscheKiste].
/// - [SechsWeltenAp10Schritte.jobWaehlen]: einen Job antippen – die Uhr
///   erscheint mit dem Zeitlimit, Kosmo erklärt den Job;
///   [SechsWeltenAp10Schritte.einheitTippen]: Blume gießen / Fleck putzen;
///   [SechsWeltenAp10Schritte.sichtbarkeitEinheit]: wie sichtbar das Bild
///   einer Einheit auf dem Bildschirm ankommt (der weggeputzte Fleck
///   verschwindet, die gegossene Blume blüht auf) – der Fortschritt in der
///   Szene ohne Lesen ([SechsWeltenAp10Schritte.pruefeEinheitenSichtbar]);
///   [SechsWeltenAp10Schritte.falscheKisteTippen]: der Fehlversuch mit dem
///   Wackler; [SechsWeltenAp10Schritte.richtigeKisteTippen].
/// - [SechsWeltenAp10Schritte.uhrAblaufenLassen]: die Uhr läuft ab – Kosmo
///   bietet „Nochmal“ an; [SechsWeltenAp10Schritte.nochmalTippen];
///   [SechsWeltenAp10Schritte.pruefeLohnImTopf]: jeder Lohn bleibt im Topf,
///   auch nach abgebrochenen Jobs (viel Lohn), zählbar und am rechten Rand die
///   Fortschritts-Spalte.
/// - [SechsWeltenAp10Schritte.pruefeJobsOhneLesen]: keine Tastatur, jeder
///   Knopf trägt ein Bild, die Jobs sind Bilder, der Lohn sind Münzen, der
///   Fortschritt nur Sterne; kein Rechenausdruck.
/// - [SechsWeltenAp10Schritte.pruefeJobsLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt – abgeschaltete Flächen (unter einem
///   `IgnorePointer`: Job-Kacheln im Intro, erledigte Einheiten, Kisten nach
///   Ablauf der Uhr) sind keine Touch-Ziele und müssen nur untreffbar sein.

/// Orts-IDs des Fleißsterns in Anzeige-Reihenfolge (Welt-Katalog: Jobs,
/// Fleiß-Uhr, Limonadenstand).
const List<String> fleissSternOrte = ['jobs', 'fleissUhr', 'limonadenstand'];

/// Die drei Jobs nach ihrem Kürzel in den Schlüsseln (`jobs_kachel_<name>`,
/// `jobs_szene_<name>`): Blumen gießen, Roboter putzen, Pakete sortieren.
const List<String> jobsNamen = ['blumen', 'roboter', 'pakete'];

/// Die Werte der Jobs je Altersstufe aus Tabelle 1 der Spezifikation (Zeile
/// „Jobs (je Job)“, Spalten 1–3 auf die drei Altersstufen der App: 6–7, 8–9,
/// 10 Jahre): „60 s, 3 Einheiten, 1 € je Einheit“ / „50 s, 4 Einheiten, 1 €“ /
/// „45 s, 5 Einheiten, 2 €“.
typedef JobsStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Zeitlimit je Job in Sekunden (Tempo): 60 / 50 / 45.
  int zeitLimitSekunden,

  /// Zahl der Einheiten je Job (Blumen, Flecken, Pakete): 3 / 4 / 5.
  int einheiten,

  /// Lohn je erledigter Einheit (Cent): 1 / 1 / 2 €.
  int lohnCentJeEinheit,

  /// Die Stücke, in denen das Kind den Lohn sieht: bis Stufe 2 zählbare
  /// 1-€-Stücke ohne Ziffer (Tabelle 1, Begründung: „gezählt, nicht
  /// gerechnet“), ab Stufe 3 die Standard-Stückelung mit der Ziffer daneben
  /// (Spezifikation: „ab Stufe 3 zusätzlich als Ziffern“).
  bool einEuroStuecke,

  /// Steht ab Stufe 3 die Ziffer neben den Münzen; bis Stufe 2 nicht.
  bool mitZiffer,
});

const List<JobsStufeWerte> jobsWerteJeStufe = [
  (
    alter: 7,
    zeitLimitSekunden: 60,
    einheiten: 3,
    lohnCentJeEinheit: 100,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 9,
    zeitLimitSekunden: 50,
    einheiten: 4,
    lohnCentJeEinheit: 100,
    einEuroStuecke: true,
    mitZiffer: false,
  ),
  (
    alter: 10,
    zeitLimitSekunden: 45,
    einheiten: 5,
    lohnCentJeEinheit: 200,
    einEuroStuecke: false,
    mitZiffer: true,
  ),
];

/// Rechenausdruck, der auf dem Bildschirm nichts zu suchen hat: Das Kind
/// tippt Arbeitsschritte an, es rechnet nicht.
final RegExp jobsRechenAusdruck = RegExp(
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

/// Die Schritte und Lesungen der AP10-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp10Schritte on Ap5Lauf {
  /// Der Eintrag von „Jobs“ in der Datei auf dem „Gerät“ (`null`, solange der
  /// Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiJobs() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.fleissStern.name];
    if (eintraege is! Map) return null;
    final jobs = eintraege['jobs'];
    return jobs is Map ? Map<String, Object?>.from(jobs) : null;
  }

  /// Betritt den Fleißstern wie ein Kind: Der Planet an Stelle 5 trägt kein
  /// Schloss (freigeschaltet – der Schnäppchen-Stern ist geschafft), die
  /// beiden Planeten dahinter bleiben gesperrt; das Kind tippt ihn an, Kosmo
  /// antwortet mit einem Satz, unter der Leiste steht „Fleißstern“, und die
  /// drei Orte stehen als Kacheln da. Liefert Kosmos Satz.
  Future<String> fleissSternBetreten({required String wo}) async {
    expect(
      find.byKey(const Key('planet_gesperrt_fleissStern')),
      findsNothing,
      reason: '$wo: Der Fleißstern ist freigeschaltet – nicht als gesperrt markiert.',
    );
    expect(
      schlossAn(5),
      findsNothing,
      reason: '$wo: Der Fleißstern trägt kein Schloss.',
    );
    for (var stelle = 6; stelle <= 7; stelle++) {
      expect(
        schlossAn(stelle),
        findsOneWidget,
        reason: '$wo: Der Planet an Stelle $stelle bleibt gesperrt.',
      );
    }
    final zuvor = gesprochen.length;
    await planetAntippen(5);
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
      find.text('Fleißstern'),
      findsOneWidget,
      reason:
          '$wo: Unter der Planeten-Reihe steht der Name „Fleißstern“ – der '
          'Planet ist betreten.',
    );
    for (final ort in fleissSternOrte) {
      expect(
        ortKachel(ort),
        findsOneWidget,
        reason: '$wo: Der Fleißstern zeigt den Ort „$ort“.',
      );
    }
    return satz;
  }

  /// Öffnet „Jobs“ über seine Kachel: Die Kachel ist offen (kein Schloss) und
  /// ein Tipp öffnet das Spiel.
  Future<void> jobsOeffnen({required String wo}) async {
    final kachel = ortKachel('jobs');
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Kachel „Jobs“ steht auf dem Bildschirm.',
    );
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason:
          '$wo: Die Kachel „Jobs“ ist offen – kein Schloss, das Spiel ist '
          'spielbar.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kachel „Jobs“ ist treffbar.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_screen_jobs')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Kachel öffnet „Jobs“.',
    );
  }

  // -------------------------------------------------------------------------
  // Lesungen: Fortschritt, Lohntopf, Uhr, Job-Wahl, Einheiten, Pakete
  // -------------------------------------------------------------------------

  /// Das Symbol im Fortschritts-Chip für den Job [i] (0 Blumen, 1 Roboter,
  /// 2 Pakete): voller Stern (erledigt), Tipphand (läuft) oder leerer Stern.
  Symbol jobSymbol(int i) =>
      tester.widget<SymbolBild>(find.byKey(Key('jobs_fortschritt_$i'))).symbol;

  /// Zahl der vollen Sterne im Fortschritts-Chip (erledigte Jobs).
  int jobsFortschrittVoll() => [
    for (var i = 0; i < jobsNamen.length; i++)
      if (jobSymbol(i) == Symbol.stern) i,
  ].length;

  /// Die Münzen im Lohntopf (`jobs_lohn`) in Reihenfolge (Cent).
  List<int> lohnStuecke() {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: find.byKey(const Key('jobs_lohn')),
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    return stuecke;
  }

  /// Der Lohn im Topf als Münzsumme (Cent) – so, wie das Kind ihn zählt.
  int lohnCent() => lohnStuecke().fold(0, (summe, cent) => summe + cent);

  /// Die Ziffer neben den Münzen des Lohns (`null`, wenn keine steht).
  String? lohnZiffer() {
    final ziffer = find.descendant(
      of: find.byKey(const Key('jobs_lohn')),
      matching: find.byKey(const Key('muenz_reihe_ziffer')),
    );
    return ziffer.evaluate().isEmpty
        ? null
        : tester.widget<Text>(ziffer).data;
  }

  /// Zeigt der Lohntopf den Platzhalter „noch nichts“ (leerer Stern)?
  bool lohnLeer() => find
      .descendant(
        of: find.byKey(const Key('jobs_lohn')),
        matching: find.byKey(const Key('muenz_reihe_leer')),
      )
      .evaluate()
      .isNotEmpty;

  /// Steht die Uhr im Kopf (läuft ein Job)?
  bool uhrDa() => sichtbar('spiel_uhr');

  /// Die Zahl auf der Uhr (Restsekunden), wie das Kind sie sieht.
  int uhrSekunden() => int.parse(
    tester.widget<Text>(find.byKey(const Key('spiel_uhr_sekunden'))).data!,
  );

  /// Lässt sich die Job-Kachel [job] gerade antippen (in der Wahl), oder
  /// steht sie nur da (Intro, erledigt)?
  bool kachelWaehlbar(String job) =>
      tester.widget(find.byKey(Key('jobs_kachel_fläche_$job'))) is GestureDetector;

  /// Trägt die Job-Kachel [job] den Haken (Job erledigt)?
  bool kachelHaken(String job) => sichtbar('jobs_kachel_haken_$job');

  /// Die Asset-Bilder auf der Job-Kachel [job] (`jobs_kachel_bild_<job>`).
  Set<String> kachelBild(String job) =>
      assetNamenIn(find.byKey(Key('jobs_kachel_bild_$job')));

  /// Steht die Szene des Jobs [job] (`jobs_szene_<job>`)?
  bool szeneDa(String job) => sichtbar('jobs_szene_$job');

  /// Zahl der Einheiten in der Szene (Blumen bzw. Flecken: `jobs_einheit_<i>`).
  int einheitenInSzene() {
    var n = 0;
    while (sichtbar('jobs_einheit_$n')) {
      n++;
    }
    return n;
  }

  /// Lässt sich die Einheit [i] antippen (die nächste), oder steht sie nur da?
  bool einheitTippbar(int i) =>
      tester.widget(find.byKey(Key('jobs_einheit_$i'))) is GestureDetector;

  /// Das Symbol der Einheit [i] im Lohntopf (`jobs_einheit_stern_<i>`):
  /// Haken (erledigt) oder leerer Stern.
  Symbol einheitenStern(int i) => tester
      .widget<SymbolBild>(find.byKey(Key('jobs_einheit_stern_$i')))
      .symbol;

  /// Zahl der Einheiten-Sternchen im Lohntopf – so viele Einheiten hat der Job.
  int einheitenSternchen() {
    var n = 0;
    while (sichtbar('jobs_einheit_stern_$n')) {
      n++;
    }
    return n;
  }

  /// Zahl der erledigten Einheiten im Lohntopf (Haken).
  int einheitenErledigt() {
    var n = 0;
    for (var i = 0; i < einheitenSternchen(); i++) {
      if (einheitenStern(i) == Symbol.haken) n++;
    }
    return n;
  }

  /// Wie sichtbar das Bild der Einheit [i] (Blume bzw. Fleck) gerade auf den
  /// Bildschirm kommt: 1 heißt voll zu sehen, 0 heißt unsichtbar – die
  /// Deckkraft aller Schaltstufen zwischen dem Bild und dem Bildschirm
  /// multipliziert (der gerenderte Stand nach der Animation, nicht der
  /// Spielzustand): So sieht das Kind die Szene.
  double sichtbarkeitEinheit(int i) {
    final bild = find.descendant(
      of: find.byKey(Key('jobs_einheit_$i')),
      matching: find.byType(Image),
    );
    expect(bild, findsOneWidget, reason: 'Die Einheit $i zeigt genau ein Bild.');
    var deckkraft = 1.0;
    tester.element(bild).visitAncestorElements((vorfahre) {
      final render = vorfahre.renderObject;
      if (render is RenderAnimatedOpacityMixin) deckkraft *= render.opacity.value;
      return true;
    });
    return deckkraft;
  }

  /// Prüft, was das Kind in der Szene sieht – der Fortschritt ohne Lesen
  /// (Entwurf, Welt 5: Blumen gießen „tippen → Blume blüht“, Roboter putzen
  /// „Flecken wegwischen, putzend glänzt der Roboter“): [erledigt] Einheiten
  /// sind schon erledigt.
  /// - Roboter putzen: Die weggeputzten Flecken sind aus der Szene
  ///   verschwunden, die offenen stehen voll sichtbar da – das Kind sieht auf
  ///   einen Blick, was noch zu putzen ist.
  /// - Blumen gießen: Die gegossenen Blumen blühen hell (voll sichtbar), die
  ///   Knospen daneben bleiben gedämpft.
  void pruefeEinheitenSichtbar(String job, {required int erledigt, required String wo}) {
    expect(szeneDa(job), isTrue, reason: '$wo: Die Szene „$job“ steht da.');
    final n = einheitenInSzene();
    expect(n, greaterThan(erledigt), reason: '$wo: In der Szene stehen noch offene Einheiten.');
    for (var i = 0; i < n; i++) {
      final sichtbar = sichtbarkeitEinheit(i);
      final fertig = i < erledigt;
      if (job == 'roboter') {
        expect(
          sichtbar,
          fertig ? closeTo(0, 0.01) : closeTo(1, 0.01),
          reason: fertig
              ? '$wo: Der weggeputzte Fleck $i ist aus der Szene verschwunden – ohne Lesen '
                  'zu sehen, dass er weg ist (Deckkraft $sichtbar).'
              : '$wo: Der offene Fleck $i steht voll sichtbar da – das Kind sieht, was '
                  'noch zu putzen ist (Deckkraft $sichtbar).',
        );
      } else {
        expect(
          sichtbar,
          fertig ? closeTo(1, 0.01) : inInclusiveRange(0.2, 0.9),
          reason: fertig
              ? '$wo: Die gegossene Blume $i blüht hell – voll sichtbar (Deckkraft $sichtbar).'
              : '$wo: Die Knospe $i bleibt gedämpft – erst das Gießen lässt sie aufblühen '
                  '(Deckkraft $sichtbar).',
        );
      }
    }
  }

  /// Der Kisten-Index des Farbpunkts am Paket (`jobs_paket_farbe`) bzw. an
  /// der Kiste [i] (`jobs_kiste_farbe_$i`): die Farbe des Punkts ist eine
  /// Bereichsfarbe – das Kind vergleicht die Farben.
  int farbIndex(Key punkt) {
    final container = tester.widget<Container>(find.byKey(punkt));
    final farbe = (container.decoration as BoxDecoration).color!;
    for (var i = 0; i < AppColors.bereiche.length; i++) {
      if (AppColors.bereich(i) == farbe) return i;
    }
    fail('Der Farbpunkt $punkt hat keine Bereichsfarbe: $farbe');
  }

  /// Der Farbpunkt des Pakets (Kisten-Index).
  int paketFarbe() => farbIndex(const Key('jobs_paket_farbe'));

  /// Die Zahl der Kisten (`jobs_kiste_<i>`).
  int kisten() {
    var n = 0;
    while (sichtbar('jobs_kiste_$n')) {
      n++;
    }
    return n;
  }

  /// Lässt sich die Kiste [i] antippen (im Spiel), oder steht sie nur da
  /// (nach Ablauf der Uhr)?
  bool kisteTippbar(int i) =>
      tester.widget(find.byKey(Key('jobs_kiste_fläche_$i'))) is GestureDetector;

  /// Die Kiste mit demselben Farbpunkt wie das Paket – die richtige Kiste.
  /// Genau eine Kiste muss sie sein (sonst wäre die Aufgabe nicht lösbar).
  int richtigeKiste() {
    final paket = paketFarbe();
    final treffer = [
      for (var i = 0; i < kisten(); i++)
        if (farbIndex(Key('jobs_kiste_farbe_$i')) == paket) i,
    ];
    expect(
      treffer,
      hasLength(1),
      reason:
          'Genau eine Kiste trägt den Farbpunkt des Pakets (gelesen: Paket '
          '$paket, Kisten $treffer) – das Kind findet sie durch Vergleichen.',
    );
    return treffer.single;
  }

  /// Eine Kiste mit einem anderen Farbpunkt als das Paket – die falsche Kiste.
  int falscheKiste() {
    final paket = paketFarbe();
    final andere = [
      for (var i = 0; i < kisten(); i++)
        if (farbIndex(Key('jobs_kiste_farbe_$i')) != paket) i,
    ];
    expect(
      andere,
      isNotEmpty,
      reason: 'Es gibt eine Kiste mit anderem Farbpunkt als dem Paket ($paket).',
    );
    return andere.first;
  }

  /// Das Wort am Knopf mit dem Schlüssel [schluessel] (`null`, wenn keiner steht).
  String? knopfLabel(String schluessel) {
    final knopf = find.byKey(Key(schluessel));
    if (knopf.evaluate().isEmpty) return null;
    return tester.widget<PrimaryCtaButton>(knopf).label;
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
  // Prüfungen: Intro, Job-Szene, Lohn, ohne Lesen, Layout
  // -------------------------------------------------------------------------

  /// Prüft den Lohn im Topf gegen die Werte der Stufe: Die Münzsumme ist
  /// [cent]; bis Stufe 2 zählbare 1-€-Stücke ohne Ziffer, ab Stufe 3 die
  /// Ziffer des Betrags daneben.
  void pruefeLohn(JobsStufeWerte stufe, int cent, {required String wo}) {
    final stuecke = lohnStuecke();
    expect(
      stuecke.fold(0, (summe, c) => summe + c),
      cent,
      reason: '$wo: Im Topf liegen ${MuenzReihe.kurz(cent)} (gelesen: $stuecke).',
    );
    if (cent == 0) {
      expect(
        lohnLeer(),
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
      expect(lohnZiffer(), isNull, reason: '$wo: Bis Stufe 2 steht keine Ziffer daneben.');
    } else if (cent > 0) {
      expect(
        lohnZiffer(),
        MuenzReihe.kurz(cent),
        reason:
            '$wo: Ab Stufe 3 steht die Ziffer „${MuenzReihe.kurz(cent)}“ neben '
            'den Münzen (gelesen: ${lohnZiffer()}).',
      );
    }
  }

  /// Prüft, dass der Lohn im Topf bleibt, egal wie viel darin liegt (jeder
  /// abgebrochene Job lässt seinen Lohn stehen): Jedes Stück liegt
  /// vollständig im Topf (`jobs_lohntopf`), ist auf dem Bildschirm und mindestens
  /// [mindestens] dp hoch und breit – zählbar, nicht zusammengequetscht; die
  /// Fortschritts-Spalte (Balken und Sternchen) steht weiter am rechten Rand
  /// des Topfes, ohne von der Münz-Reihe verdrängt zu werden.
  void pruefeLohnImTopf({required double mindestens, required String wo}) {
    final topf = tester.getRect(find.byKey(const Key('jobs_lohntopf')));
    final bildschirm = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
    final stuecke = lohnStuecke();
    expect(stuecke, isNotEmpty, reason: '$wo: Es liegt Lohn im Topf.');
    for (var i = 0; i < stuecke.length; i++) {
      final stueck = find.descendant(
        of: find.byKey(const Key('jobs_lohn')),
        matching: find.byKey(Key('muenz_$i')),
      );
      expect(stueck, findsOneWidget, reason: '$wo: Stück $i steht da.');
      final rect = tester.getRect(stueck);
      expect(
        topf.contains(rect.topLeft) && topf.contains(rect.bottomRight),
        isTrue,
        reason: '$wo: Stück $i liegt vollständig im Topf ($rect in $topf).',
      );
      expect(
        bildschirm.contains(rect.topLeft) && bildschirm.contains(rect.bottomRight),
        isTrue,
        reason: '$wo: Stück $i liegt auf dem Bildschirm ($rect).',
      );
      expect(
        rect.height,
        greaterThanOrEqualTo(mindestens),
        reason: '$wo: Stück $i ist nur ${rect.height} dp hoch – zählbar ab $mindestens dp.',
      );
      expect(
        rect.width,
        greaterThanOrEqualTo(mindestens),
        reason: '$wo: Stück $i ist nur ${rect.width} dp breit – zählbar ab $mindestens dp.',
      );
    }
    final spalte = tester.getRect(find.byKey(const Key('jobs_einheiten')));
    expect(
      topf.contains(spalte.topLeft) && topf.contains(spalte.bottomRight),
      isTrue,
      reason: '$wo: Der Fortschritts-Balken liegt vollständig im Topf ($spalte in $topf).',
    );
    for (var i = 0; i < einheitenSternchen(); i++) {
      final stern = tester.getRect(find.byKey(Key('jobs_einheit_stern_$i')));
      expect(
        topf.contains(stern.topLeft) && topf.contains(stern.bottomRight),
        isTrue,
        reason: '$wo: Das Sternchen $i liegt vollständig im Topf ($stern in $topf).',
      );
      expect(
        stern.width,
        greaterThanOrEqualTo(20),
        reason: '$wo: Das Sternchen $i ist nicht zusammengequetscht ($stern).',
      );
    }
  }

  /// Prüft die laufende Job-Szene gegen die Werte der Stufe: So viele
  /// Einheiten wie die Stufe verlangt, nur die nächste tippbar, die
  /// erledigten mit Haken im Topf, die Uhr steht da; beim Pakete sortieren
  /// mindestens zwei Kisten mit paarweise verschiedenen Farbpunkten und genau
  /// einer mit dem Farbpunkt des Pakets.
  void pruefeJobSzene(JobsStufeWerte stufe, String job, {required String wo}) {
    expect(
      szeneDa(job),
      isTrue,
      reason: '$wo: Die Szene „$job“ steht da.',
    );
    expect(uhrDa(), isTrue, reason: '$wo: Die Uhr im Kopf läuft.');
    expect(
      einheitenSternchen(),
      stufe.einheiten,
      reason:
          '$wo: Der Topf zählt ${stufe.einheiten} Einheiten (Tabelle 1, '
          '${stufe.alter} Jahre).',
    );
    if (job != 'pakete') {
      expect(
        einheitenInSzene(),
        stufe.einheiten,
        reason:
            '$wo: In der Szene „$job“ stehen ${stufe.einheiten} Einheiten '
            '(Tabelle 1, ${stufe.alter} Jahre).',
      );
      final erledigt = einheitenErledigt();
      for (var i = 0; i < stufe.einheiten; i++) {
        expect(
          einheitTippbar(i),
          i == erledigt,
          reason:
              '$wo: Nur die nächste Einheit ($i nach $erledigt erledigten) '
              'lässt sich antippen – erledigte und spätere nicht.',
        );
      }
      // Was das Kind von den erledigten Einheiten sieht: Flecken weg,
      // Blumen aufgeblüht.
      pruefeEinheitenSichtbar(job, erledigt: erledigt, wo: wo);
      return;
    }
    final kistenZahl = kisten();
    expect(
      kistenZahl,
      greaterThanOrEqualTo(2),
      reason: '$wo: Das Paket hat mindestens zwei Kisten zur Auswahl.',
    );
    final farben = [
      for (var i = 0; i < kistenZahl; i++) farbIndex(Key('jobs_kiste_farbe_$i')),
    ];
    expect(
      farben.toSet(),
      hasLength(kistenZahl),
      reason:
          '$wo: Jede Kiste trägt einen anderen Farbpunkt – das Kind findet die '
          'richtige durch Vergleichen (gelesen: $farben).',
    );
    expect(
      farben.contains(paketFarbe()),
      isTrue,
      reason: '$wo: Eine Kiste trägt den Farbpunkt des Pakets.',
    );
    for (var i = 0; i < kistenZahl; i++) {
      expect(
        kisteTippbar(i),
        isTrue,
        reason: '$wo: Die Kiste $i lässt sich antippen.',
      );
    }
  }

  /// Prüft, dass die Jobs ohne Lesen und ohne Rechnen spielbar sind: keine
  /// Tastatur; jeder Knopf, der gerade steht, trägt ein Bild; die Job-Kacheln
  /// tragen drei verschiedene Bilder; die Einheiten sind Bilder (Blume,
  /// Fleck), Paket und Kisten Bilder; der Lohn steht als Münzen (oder als
  /// Platzhalter) da – bis Stufe 2 ohne Ziffer; der Fortschritt zeigt nur
  /// Sterne; Demo und Lohntopf kommen ohne Text aus; auf dem ganzen Bildschirm
  /// steht kein Rechenausdruck.
  void pruefeJobsOhneLesen({required JobsStufeWerte stufe, required String wo}) {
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
      'jobs_los',
      'jobs_nochmal',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      if (!sichtbar(schluessel)) continue;
      knoepfe++;
      expect(
        knopfTraegtBild(schluessel),
        isTrue,
        reason:
            '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen erkennbar.',
      );
    }
    expect(knoepfe, greaterThan(0), reason: '$wo: Es steht ein Knopf da.');
    // Stehen die Job-Kacheln da (Intro, Wahl, Feier), tragen alle drei ein
    // Bild – und paarweise verschiedene.
    if (sichtbar('jobs_kachel_fläche_${jobsNamen.first}')) {
      final bilder = {for (final job in jobsNamen) job: kachelBild(job)};
      for (final job in jobsNamen) {
        expect(
          bilder[job],
          isNotEmpty,
          reason:
              '$wo: Die Kachel „$job“ trägt ein Bild – ohne Lesen als dieser Job '
              'zu erkennen.',
        );
      }
      for (final a in jobsNamen) {
        for (final b in jobsNamen) {
          if (a == b) continue;
          expect(
            bilder[a]!.intersection(bilder[b]!),
            isEmpty,
            reason:
                '$wo: „$a“ und „$b“ zeigen verschiedene Bilder – die drei Jobs '
                'sind ohne Lesen unterscheidbar (gelesen: $bilder).',
          );
        }
      }
    }
    for (var i = 0; i < einheitenInSzene(); i++) {
      expect(
        assetNamenIn(find.byKey(Key('jobs_einheit_$i'))),
        isNotEmpty,
        reason: '$wo: Die Einheit $i ist ein Bild (Blume bzw. Fleck).',
      );
    }
    for (var i = 0; i < kisten(); i++) {
      expect(
        assetNamenIn(find.byKey(Key('jobs_kiste_$i'))),
        isNotEmpty,
        reason: '$wo: Die Kiste $i ist ein Bild.',
      );
    }
    if (sichtbar('jobs_paket')) {
      expect(
        assetNamenIn(find.byKey(const Key('jobs_paket'))),
        isNotEmpty,
        reason: '$wo: Das Paket ist ein Bild.',
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('jobs_lohn')),
        matching: find.byWidgetPredicate(
          (w) => w is GeldStueckWidget || w.key == const Key('muenz_reihe_leer'),
        ),
      ),
      findsWidgets,
      reason: '$wo: Der Lohn steht als Münzen oder als Platzhalter da – ohne Text.',
    );
    if (!stufe.mitZiffer) {
      expect(
        find.descendant(
          of: find.byKey(const Key('jobs_lohntopf')),
          matching: find.byType(Text),
        ),
        findsNothing,
        reason: '$wo: Der Lohntopf kommt ohne Text aus – bis Stufe 2 wird gezählt.',
      );
    }
    for (var i = 0; i < jobsNamen.length; i++) {
      expect(
        jobSymbol(i),
        anyOf(Symbol.stern, Symbol.sternLeer, Symbol.tippen),
        reason: '$wo: Der Fortschritts-Chip zeigt im Fach $i einen Stern – voll, '
            'leer oder die Tipphand, ohne Text.',
      );
    }
    for (final schluessel in const ['jobs_fortschritt', 'jobs_demo', 'jobs_einheiten']) {
      final bereich = find.byKey(Key(schluessel));
      if (bereich.evaluate().isEmpty) continue;
      expect(
        find.descendant(of: bereich, matching: find.byType(Text)),
        findsNothing,
        reason: '$wo: „$schluessel“ kommt ohne Text aus – nur Bilder und Symbole.',
      );
    }
    final demo = find.byKey(const Key('jobs_demo'));
    if (demo.evaluate().isNotEmpty) {
      expect(
        find.descendant(
          of: demo,
          matching: find.byWidgetPredicate(
            (w) => w is Image || w is SymbolBild || w is GeldStueckWidget,
          ),
        ),
        findsWidgets,
        reason: '$wo: Die Bild-Demo zeigt Bilder (Gießkanne → Blume → Münze).',
      );
    }
    for (final e
        in find
            .descendant(
              of: find.byKey(const Key('ort_screen_jobs')),
              matching: find.byType(Text),
            )
            .evaluate()) {
      final text = (e.widget as Text).data ?? '';
      expect(
        jobsRechenAusdruck.hasMatch(text),
        isFalse,
        reason: '$wo: Auf dem Bildschirm steht kein Rechenausdruck („$text“).',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  ///
  /// Was unter einem aktiven `IgnorePointer` steht (Job-Kacheln im Intro,
  /// erledigte Einheiten, Kisten nach Ablauf der Uhr), ist abgeschaltet und
  /// kein Touch-Ziel – es muss nur untreffbar sein; alles andere muss
  /// vollständig auf dem Bildschirm liegen, an der Mitte treffbar sein und
  /// ≥ 48 dp messen. Überlappung nur erlaubt, wenn das eine Element im anderen
  /// liegt (Vorfahre und Nachfahre) und vollständig enthalten ist.
  void pruefeJobsLayout(String wo, {Finder? bereich}) {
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
  // Schritte: Los, Job wählen, Einheit tippen, Kisten, Uhr, Nochmal
  // -------------------------------------------------------------------------

  /// Das Kind tippt „Los!“: Die Job-Wahl steht – die drei Kacheln sind
  /// wählbar, Kosmo ruft zur Wahl (ein Satz, gesprochen wie in der Blase),
  /// „Los!“ ist weg, kein „Nochmal“, keine Uhr, der Topf unverändert.
  Future<String> losTippen({required String wo}) async {
    expect(knopfLabel('jobs_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    final zuvor = gesprochen.length;
    final lohnDavor = lohnCent();
    await tippen('jobs_los');
    expect(sichtbar('jobs_los'), isFalse, reason: '$wo: „Los!“ ist weg.');
    expect(sichtbar('jobs_nochmal'), isFalse, reason: '$wo: Kein „Nochmal“.');
    expect(uhrDa(), isFalse, reason: '$wo: Vor der Wahl läuft keine Uhr.');
    expect(lohnCent(), lohnDavor, reason: '$wo: Der Topf ist unverändert.');
    for (final job in jobsNamen) {
      expect(
        kachelWaehlbar(job),
        isTrue,
        reason: '$wo: Die Kachel „$job“ lässt sich jetzt antippen.',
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
      contains('job'),
      reason: '$wo: Kosmo ruft zur Job-Wahl auf („$satz“).',
    );
    return satz;
  }

  /// Das Kind wählt den Job [job]: Die Kachel ist ein Touch-Ziel ≥ 48 dp und
  /// treffbar; die Uhr erscheint im Kopf und zeigt das Zeitlimit der Stufe
  /// ([JobsStufeWerte.zeitLimitSekunden] – Tempo nach Alter), die Szene des
  /// Jobs steht, Kosmo erklärt den Job mit einem Satz (gesprochen wie in der
  /// Blase, kindgerecht). Liefert Kosmos Satz.
  Future<String> jobWaehlen(
    JobsStufeWerte stufe,
    String job, {
    required String wo,
  }) async {
    final flaeche = find.byKey(Key('jobs_kachel_fläche_$job'));
    expect(
      flaeche,
      findsOneWidget,
      reason: '$wo: Die Kachel „$job“ steht auf dem Bildschirm.',
    );
    expect(
      kachelWaehlbar(job),
      isTrue,
      reason: '$wo: Die Kachel „$job“ lässt sich antippen.',
    );
    expect(
      flaeche.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kachel „$job“ ist treffbar.',
    );
    expect(
      tester.getSize(flaeche).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Kachel „$job“ ist ≥ 48 dp.',
    );
    final zuvor = gesprochen.length;
    await tester.tap(flaeche);
    // Der Frame nach dem Tipp baut die Uhr mit dem vollen Zeitlimit – hier
    // steht die Zahl, bevor eine Sekunde verstreicht.
    await tester.pump();
    expect(uhrDa(), isTrue, reason: '$wo: Mit dem Job startet die Uhr im Kopf.');
    expect(
      uhrSekunden(),
      stufe.zeitLimitSekunden,
      reason:
          '$wo: Die Uhr zeigt das Zeitlimit von ${stufe.zeitLimitSekunden} s – '
          'das Tempo nach Alter (Tabelle 1, ${stufe.alter} Jahre).',
    );
    await tester.pumpAndSettle();
    expect(
      szeneDa(job),
      isTrue,
      reason: '$wo: Die Szene „$job“ steht – der Job läuft.',
    );
    expect(
      sichtbar('jobs_kachel_fläche_$job'),
      isFalse,
      reason: '$wo: Die Job-Wahl ist weg – der Job läuft.',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht („$satz“).',
    );
    final klein = satz.toLowerCase();
    expect(
      klein,
      contains('tipp'),
      reason: '$wo: Kosmo sagt, dass das Kind tippt („$satz“).',
    );
    switch (job) {
      case 'blumen':
        expect(klein, contains('blum'), reason: '$wo: Kosmo erklärt das Blumen gießen („$satz“).');
        expect(klein, contains('zeit'), reason: '$wo: Kosmo nennt die Uhr („$satz“).');
      case 'roboter':
        expect(klein, contains('fleck'), reason: '$wo: Kosmo erklärt das Putzen („$satz“).');
        expect(klein, contains('zeit'), reason: '$wo: Kosmo nennt die Uhr („$satz“).');
      case 'pakete':
        expect(
          klein,
          anyOf(contains('farbpunkt'), contains('farbe')),
          reason: '$wo: Kosmo erklärt den Farbpunkt („$satz“).',
        );
        expect(klein, contains('kiste'), reason: '$wo: Kosmo nennt die Kiste („$satz“).');
    }
    return satz;
  }

  /// Die Uhr tickt: Nach einer Sekunde zeigt sie eine Sekunde weniger – die
  /// Zeit läuft im Job weiter (Tempo).
  Future<void> pruefeUhrTickt({required String wo}) async {
    final vorher = uhrSekunden();
    await tester.pump(const Duration(seconds: 1));
    expect(
      uhrSekunden(),
      vorher - 1,
      reason: '$wo: Nach einer Sekunde zeigt die Uhr ${vorher - 1} statt $vorher – '
          'die Zeit läuft.',
    );
  }

  /// Das Kind tippt die Einheit [i] an (Blume gießen / Fleck putzen): Die
  /// Tippfläche ist ≥ 48 dp und treffbar, der Lohn steigt um den Lohn der
  /// Stufe auf [lohnDanach] Cent; Kosmo schweigt während der Arbeit, solange
  /// der Job nicht fertig ist ([jobFertig] `false`).
  Future<void> einheitTippen(
    JobsStufeWerte stufe,
    int i, {
    required int lohnDanach,
    required bool jobFertig,
    required String wo,
  }) async {
    final flaeche = find.byKey(Key('jobs_einheit_$i'));
    expect(
      flaeche,
      findsOneWidget,
      reason: '$wo: Die Einheit $i steht auf dem Bildschirm.',
    );
    expect(
      einheitTippbar(i),
      isTrue,
      reason: '$wo: Die Einheit $i lässt sich antippen – sie ist die nächste.',
    );
    expect(
      flaeche.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Einheit $i ist treffbar.',
    );
    expect(
      tester.getSize(flaeche).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Tippfläche der Einheit $i ist ≥ 48 dp.',
    );
    final zuvor = gesprochen.length;
    final lohnDavor = lohnCent();
    await tester.tap(flaeche);
    await tester.pumpAndSettle();
    expect(
      lohnCent(),
      lohnDanach,
      reason:
          '$wo: Nach dem Tipp liegen ${MuenzReihe.kurz(lohnDanach)} im Topf '
          '(${MuenzReihe.kurz(lohnDavor)} plus ${MuenzReihe.kurz(stufe.lohnCentJeEinheit)} '
          'Lohn – Tabelle 1, ${stufe.alter} Jahre).',
    );
    if (jobFertig) {
      // Der letzte Schritt: Der Job ist fertig, die Szene weicht der Wahl.
      expect(
        sichtbar('jobs_kachel_fläche_${jobsNamen.first}'),
        isTrue,
        reason: '$wo: Nach dem letzten Schritt steht die Job-Wahl wieder.',
      );
      return;
    }
    expect(
      einheitTippbar(i),
      isFalse,
      reason: '$wo: Die erledigte Einheit $i lässt sich nicht mehr antippen.',
    );
    expect(
      einheitenStern(i),
      Symbol.haken,
      reason: '$wo: Die Einheit $i trägt im Topf den Haken.',
    );
    // Die Szene zeigt den Fortschritt ohne Lesen: Der Fleck ist aus der Szene
    // verschwunden (die offenen voll sichtbar), die Blume blüht hell.
    pruefeEinheitenSichtbar(
      szeneDa('roboter') ? 'roboter' : 'blumen',
      erledigt: i + 1,
      wo: wo,
    );
    expect(
      gesprochen.length,
      zuvor,
      reason: '$wo: Während der Arbeit schweigt Kosmo – das Kind tippt schnell.',
    );
    expect(
      einheitTippbar(i + 1),
      isTrue,
      reason: '$wo: Die nächste Einheit ${i + 1} ist dran.',
    );
  }

  /// Prüft den Job [index] (0 Blumen, 1 Roboter, 2 Pakete) als geschafft: Der
  /// Stern im Fortschritts-Chip ist voll (die Tipphand weg), keine Uhr mehr,
  /// Kosmo meldet den Lohn mit [lohnCent] in einem Satz (gesprochen wie in der
  /// Blase, kindgerecht); außer beim letzten Job ([letzter] `false`) steht die
  /// Wahl mit der Kachel des Jobs im Haken, nicht mehr wählbar.
  Future<void> pruefeJobGeschafft(
    int index, {
    required int lohnCent,
    required bool letzter,
    required String wo,
  }) async {
    expect(
      jobSymbol(index),
      Symbol.stern,
      reason: '$wo: Der Stern des Jobs $index ist voll.',
    );
    expect(uhrDa(), isFalse, reason: '$wo: Nach dem Job läuft keine Uhr.');
    final satz = zuletztGesprochen();
    expect(
      satz,
      blasenText(),
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
    );
    if (letzter) {
      expect(
        satz.toLowerCase(),
        contains('juhu'),
        reason: '$wo: Kosmo jubelt über alle drei Jobs („$satz“).',
      );
      expect(
        satz.toLowerCase(),
        contains('lohn'),
        reason: '$wo: Kosmo nennt den verdienten Lohn („$satz“).',
      );
      return;
    }
    expect(
      satz.toLowerCase(),
      contains('${lohnCent ~/ 100} euro'),
      reason: '$wo: Kosmo nennt den Lohn im Topf („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('fertig'),
      reason: '$wo: Kosmo sagt: Der Job ist fertig („$satz“).',
    );
    for (var i = 0; i < jobsNamen.length; i++) {
      final job = jobsNamen[i];
      final erledigt = jobSymbol(i) == Symbol.stern;
      expect(
        kachelHaken(job),
        erledigt,
        reason: '$wo: Die Kachel „$job“ trägt ${erledigt ? 'den Haken' : 'keinen Haken'}.',
      );
      expect(
        kachelWaehlbar(job),
        !erledigt,
        reason:
            '$wo: Die Kachel „$job“ lässt sich ${erledigt ? 'nicht mehr' : ''} antippen.',
      );
    }
  }

  /// Das Kind tippt die falsche Kiste an – ein Fehlversuch: Die getippte
  /// Kiste wackelt (eine freundliche Bewegung, kein Vorwurf), Kosmo erklärt
  /// den Farbpunkt in einem Satz, das Paket bleibt (derselbe Farbpunkt, dieselbe
  /// Zahl Einheiten), der Lohn bleibt, kein Stern, kein „Nochmal“, alle Kisten
  /// bleiben wählbar.
  Future<void> falscheKisteTippen({required String wo}) async {
    final falsch = falscheKiste();
    final paketDavor = paketFarbe();
    final lohnDavor = lohnCent();
    final vollDavor = jobsFortschrittVoll();
    final flaeche = find.byKey(Key('jobs_kiste_fläche_$falsch'));
    expect(
      flaeche.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kiste $falsch ist treffbar.',
    );
    expect(
      tester.getSize(flaeche).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Kiste $falsch ist ≥ 48 dp.',
    );
    final zuvor = gesprochen.length;
    // Das Wackeln (Transform.translate im Wackler) verschiebt die Fläche der
    // Kiste – in Frames je 60 ms messen.
    final start = tester.getRect(flaeche).left;
    await tester.tap(flaeche);
    await tester.pump();
    var hoechste = 0.0;
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      if (flaeche.evaluate().isEmpty) break;
      final abweichung = (tester.getRect(flaeche).left - start).abs();
      if (abweichung > hoechste) hoechste = abweichung;
    }
    await tester.pumpAndSettle();
    expect(
      hoechste,
      greaterThan(1),
      reason:
          '$wo: Die getippte Kiste wackelt – die Rückmeldung ohne Vorwurf '
          '(größter Ausschlag $hoechste dp).',
    );
    expect(
      paketFarbe(),
      paketDavor,
      reason: '$wo: Das Paket bleibt – derselbe Farbpunkt, nochmal versuchen.',
    );
    expect(lohnCent(), lohnDavor, reason: '$wo: Der Lohn bleibt – nichts kassiert.');
    expect(
      jobsFortschrittVoll(),
      vollDavor,
      reason: '$wo: Der Fehlversuch zählt keinen Job als erledigt.',
    );
    expect(sichtbar('jobs_nochmal'), isFalse, reason: '$wo: Kein „Nochmal“ – weiter spielen.');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung.');
    for (var i = 0; i < kisten(); i++) {
      expect(kisteTippbar(i), isTrue, reason: '$wo: Die Kiste $i bleibt wählbar.');
    }
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Satz ist ohne Vorwurf („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('farbpunkt'), contains('farbe')),
      reason: '$wo: Kosmo erklärt den Farbpunkt („$satz“).',
    );
  }

  /// Das Kind tippt die Kiste mit dem Farbpunkt des Pakets an: Der Lohn steigt
  /// um den Lohn der Stufe auf [lohnDanach] Cent; ist der Job damit nicht
  /// fertig ([jobFertig] `false`), kommt das nächste Paket mit einem Farbpunkt,
  /// den wieder genau eine Kiste trägt, und Kosmo schweigt.
  Future<void> richtigeKisteTippen(
    JobsStufeWerte stufe, {
    required int lohnDanach,
    required bool jobFertig,
    required String wo,
  }) async {
    final richtig = richtigeKiste();
    final flaeche = find.byKey(Key('jobs_kiste_fläche_$richtig'));
    expect(
      flaeche.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Kiste $richtig (derselbe Farbpunkt wie das Paket) ist treffbar.',
    );
    expect(
      tester.getSize(flaeche).shortestSide,
      greaterThanOrEqualTo(48),
      reason: '$wo: Die Kiste $richtig ist ≥ 48 dp.',
    );
    final zuvor = gesprochen.length;
    final lohnDavor = lohnCent();
    await tester.tap(flaeche);
    await tester.pumpAndSettle();
    expect(
      lohnCent(),
      lohnDanach,
      reason:
          '$wo: Nach dem Paket liegen ${MuenzReihe.kurz(lohnDanach)} im Topf '
          '(${MuenzReihe.kurz(lohnDavor)} plus ${MuenzReihe.kurz(stufe.lohnCentJeEinheit)}).',
    );
    if (jobFertig) return;
    expect(
      gesprochen.length,
      zuvor,
      reason: '$wo: Während der Arbeit schweigt Kosmo.',
    );
    expect(
      sichtbar('jobs_paket_farbe'),
      isTrue,
      reason: '$wo: Das nächste Paket steht mit seinem Farbpunkt da.',
    );
    // Das nächste Paket ist wieder eindeutig einer Kiste zuzuordnen.
    richtigeKiste();
    expect(
      kisteTippbar(richtigeKiste()),
      isTrue,
      reason: '$wo: Die passende Kiste lässt sich antippen.',
    );
  }

  /// Spült den laufenden Job ganz durch (Blumen oder Roboter): jede Einheit
  /// der Stufe der Reihe nach tippen; danach liegen [lohnDanach] Cent im Topf.
  Future<void> einheitenDurchspielen(
    JobsStufeWerte stufe, {
    required int lohnDanach,
    required String wo,
  }) async {
    for (var i = 0; i < stufe.einheiten; i++) {
      final lohnNachTipp = lohnDanach - (stufe.einheiten - 1 - i) * stufe.lohnCentJeEinheit;
      await einheitTippen(
        stufe,
        i,
        lohnDanach: lohnNachTipp,
        jobFertig: i == stufe.einheiten - 1,
        wo: '$wo, Einheit ${i + 1}',
      );
    }
    expect(lohnCent(), lohnDanach, reason: '$wo: Alle Einheiten erledigt – ${MuenzReihe.kurz(lohnDanach)} im Topf.');
  }

  /// Spült den Pakete-Job ganz durch (ohne Fehlversuch): jedes Paket in die
  /// Kiste mit demselben Farbpunkt; danach liegen [lohnDanach] Cent im Topf.
  Future<void> paketeDurchspielen(
    JobsStufeWerte stufe, {
    required int lohnDanach,
    required String wo,
  }) async {
    for (var i = 0; i < stufe.einheiten; i++) {
      final fertig = i == stufe.einheiten - 1;
      await richtigeKisteTippen(
        stufe,
        lohnDanach: lohnDanach - (stufe.einheiten - 1 - i) * stufe.lohnCentJeEinheit,
        jobFertig: fertig,
        wo: '$wo, Paket ${i + 1}',
      );
      if (!fertig) {
        pruefeJobSzene(stufe, 'pakete', wo: '$wo, Paket ${i + 2}');
      }
    }
    expect(lohnCent(), lohnDanach, reason: '$wo: Alle Pakete sortiert – ${MuenzReihe.kurz(lohnDanach)} im Topf.');
  }

  /// Läuft die Uhr ab, ohne dass das Kind weiterarbeitet: Nach dem Zeitlimit
  /// der Stufe bietet das Spiel „Nochmal“ an, Kosmo sagt in einem Satz, dass
  /// die Zeit um ist (gesprochen wie in der Blase, kindgerecht), die Szene
  /// bleibt stehen, die Uhr ist weg (kein Job läuft mehr), die Einheiten und
  /// Kisten lassen sich nicht mehr antippen, der Lohn bleibt, keine Belohnung.
  Future<void> uhrAblaufenLassen(JobsStufeWerte stufe, {required String wo}) async {
    final lohnDavor = lohnCent();
    final job = szeneDa('blumen')
        ? 'blumen'
        : szeneDa('roboter')
        ? 'roboter'
        : 'pakete';
    // Limit + 1 Sekunden: die Uhr zählt bis null und ruft den Ablauf aus.
    for (var i = 0; i <= stufe.zeitLimitSekunden; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(
      sichtbar('jobs_nochmal'),
      isTrue,
      reason: '$wo: Nach Ablauf der Uhr bietet das Spiel „Nochmal“ an.',
    );
    expect(knopfLabel('jobs_nochmal'), 'Nochmal', reason: '$wo: Der Knopf heißt „Nochmal“.');
    expect(uhrDa(), isFalse, reason: '$wo: Die Uhr ist weg – der Job läuft nicht mehr.');
    expect(
      szeneDa(job),
      isTrue,
      reason: '$wo: Die Szene „$job“ bleibt stehen – der Job ist unterbrochen.',
    );
    expect(lohnCent(), lohnDavor, reason: '$wo: Der schon verdiente Lohn bleibt im Topf.');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung.');
    if (job == 'pakete') {
      for (var i = 0; i < kisten(); i++) {
        expect(kisteTippbar(i), isFalse, reason: '$wo: Die Kiste $i lässt sich nicht mehr antippen.');
      }
    } else {
      for (var i = 0; i < stufe.einheiten; i++) {
        expect(einheitTippbar(i), isFalse, reason: '$wo: Die Einheit $i lässt sich nicht mehr antippen.');
      }
      // Die stehengebliebene Szene zeigt weiter ohne Lesen, wie weit das Kind
      // kam: weggeputzte Flecken weg, die offenen voll sichtbar.
      pruefeEinheitenSichtbar(job, erledigt: einheitenErledigt(), wo: wo);
    }
    pruefeBlaseVollstaendig(wo);
    final satz = zuletztGesprochen();
    expect(satz, blasenText(), reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.');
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
  }

  /// „Nochmal“ nach der abgelaufenen Uhr: Der Knopf ist weg, die Job-Wahl
  /// steht – erledigte Jobs mit Haken (nicht wählbar), die anderen wählbar –,
  /// der Lohn bleibt, keine Uhr, Kosmo ruft zur Wahl.
  Future<void> nochmalTippen({required String wo}) async {
    final lohnDavor = lohnCent();
    final zuvor = gesprochen.length;
    await tippen('jobs_nochmal');
    expect(sichtbar('jobs_nochmal'), isFalse, reason: '$wo: „Nochmal“ ist weg.');
    expect(uhrDa(), isFalse, reason: '$wo: In der Wahl läuft keine Uhr.');
    expect(lohnCent(), lohnDavor, reason: '$wo: Der Lohn bleibt im Topf.');
    expect(szeneDa('blumen'), isFalse, reason: '$wo: Kein Job läuft mehr – die Wahl steht.');
    expect(szeneDa('roboter'), isFalse, reason: '$wo: Kein Job läuft mehr.');
    expect(szeneDa('pakete'), isFalse, reason: '$wo: Kein Job läuft mehr.');
    for (var i = 0; i < jobsNamen.length; i++) {
      final erledigt = jobSymbol(i) == Symbol.stern;
      expect(
        kachelWaehlbar(jobsNamen[i]),
        !erledigt,
        reason:
            '$wo: Die Kachel „${jobsNamen[i]}“ lässt sich '
            '${erledigt ? 'nach dem erledigten Job nicht mehr' : 'wieder'} antippen.',
      );
    }
    pruefeKosmoSpricht(zuvor, wo: wo);
    final satz = zuletztGesprochen();
    expect(
      satz.toLowerCase(),
      contains('job'),
      reason: '$wo: Kosmo ruft zur Job-Wahl auf („$satz“).',
    );
  }

  /// „Nochmal“ aus der Belohnung: ein neues Spiel – gleich in der Job-Wahl
  /// (kein „Los!“), der Topf leer, alle Sterne leer, keine Haken, keine Uhr,
  /// Kosmo ruft zur Wahl.
  Future<void> belohnungNochmal(JobsStufeWerte stufe, {required String wo}) async {
    final zuvor = gesprochen.length;
    await tippen('belohnung_nochmal_button');
    expect(sichtbar('belohnung'), isFalse, reason: '$wo: „Nochmal“ schließt die Belohnung.');
    expect(sichtbar('jobs_los'), isFalse, reason: '$wo: Kein neues Intro – gleich in der Wahl.');
    expect(sichtbar('jobs_nochmal'), isFalse, reason: '$wo: Kein „Nochmal“.');
    expect(uhrDa(), isFalse, reason: '$wo: Keine Uhr in der Wahl.');
    pruefeLohn(stufe, 0, wo: '$wo (neues Spiel)');
    expect(jobsFortschrittVoll(), 0, reason: '$wo: Alle Sterne des Chips sind leer – ein neues Spiel.');
    for (final job in jobsNamen) {
      expect(kachelHaken(job), isFalse, reason: '$wo: Die Kachel „$job“ trägt keinen Haken.');
      expect(kachelWaehlbar(job), isTrue, reason: '$wo: Die Kachel „$job“ ist wieder wählbar.');
    }
    pruefeKosmoSpricht(zuvor, wo: '$wo (Nochmal)');
    expect(
      zuletztGesprochen().toLowerCase(),
      contains('job'),
      reason: '$wo: Kosmo ruft zur Job-Wahl auf („${zuletztGesprochen()}“).',
    );
  }

  /// Prüft die Belohnung des Orts: „Alle Jobs geschafft!“ mit [sterne] vollen
  /// Sternen, dem Gießkanne-Bild als Abzeichen, Kosmo jubelt (gesprochen wie
  /// in der Blase), alle drei Sterne des Chips voll, kein „Los!“, kein
  /// „Nochmal“ aus der Uhr.
  void pruefeBelohnung(int sterne, {required String wo}) {
    expect(sichtbar('belohnung'), isTrue, reason: '$wo: Die Belohnung steht.');
    expect(
      find.text('Alle Jobs geschafft!'),
      findsOneWidget,
      reason: '$wo: Die Belohnung feiert die Jobs.',
    );
    expect(
      belohnungsSterne(),
      sterne,
      reason:
          '$wo: Die Belohnung zeigt $sterne volle Stern(e) – Sterne nach der '
          'Regel des Spielstands (0 Fehler → 3, 1–2 Fehler → 1 …).',
    );
    expect(
      assetNamenIn(find.byKey(const Key('jobs_abzeichen'))),
      {'giesskanne'},
      reason: '$wo: Das Abzeichen der Belohnung zeigt die Gießkanne als Bild.',
    );
    expect(
      jobsFortschrittVoll(),
      3,
      reason: '$wo: Alle drei Sterne des Fortschritts-Chips sind voll.',
    );
    expect(uhrDa(), isFalse, reason: '$wo: Nach dem letzten Job läuft keine Uhr.');
    expect(
      zuletztGesprochen(),
      blasenText(),
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
    );
    final satz = zuletztGesprochen();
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
}
