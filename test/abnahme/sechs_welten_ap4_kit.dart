import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/spiele/rucksack_logik.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show pruefeBedienbarkeit, sammleInteraktive;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap2_kit.dart';
import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP4 (Issue „Sechs neue Welten mit 18
/// Minispielen“): Brauchwas betreten und Rucksack packen.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]) und betreten den Brauchwas wie in AP1
/// den Wunschmond ([SechsWeltenAp4Schritte.brauchwasBetreten]). Dazu kommen
/// die Schritte und Lesungen des Rucksack-Packens:
///
/// - [rucksackWerteJeStufe]: Zahl der Sachen auf dem Tisch und Zahl der
///   nötigen Sachen je Altersstufe – aus Tabelle 1 der Spezifikation (Spalten
///   1–3 auf die drei Altersstufen der App).
/// - [SechsWeltenAp4Schritte.rucksackOeffnen]: Die Kachel ist offen (kein
///   Schloss) und öffnet das Spiel.
/// - [SechsWeltenAp4Schritte.rucksackSachenAufDemTisch],
///   [SechsWeltenAp4Schritte.rucksackEingepackt],
///   [SechsWeltenAp4Schritte.rucksackFaecher]: was das Kind auf dem Tisch und
///   im Rucksack sieht – gelesen vom Bildschirm, nicht aus dem Spielzustand.
/// - [SechsWeltenAp4Schritte.rucksackAusflug]: der Ausflug der Runde –
///   erschlossen über den Schlüssel der Szenen-Karte; welche Sachen der
///   Ausflug braucht, steht im Ausflugs-Katalog (Inhalt der Welt, nicht der
///   Oberfläche): Das Bild der Szene kann der Test nicht lesen, das Kind
///   schon.
/// - [SechsWeltenAp4Schritte.rucksackEinpacken]: eine nötige Sache tippen;
///   [SechsWeltenAp4Schritte.rucksackVersuchungTippen]: eine überflüssige
///   Sache tippen (sie wackelt, bleibt liegen, Kosmo erklärt);
///   [SechsWeltenAp4Schritte.rucksackHakenZuFrueh]: der Haken, bevor alles
///   Nötige drin ist.
/// - [SechsWeltenAp4Schritte.rucksackFertig]: der Haken beendet das Packen –
///   Belohnung „Rucksack fertig!“ mit [sterne] Sternen.
/// - [SechsWeltenAp4Schritte.pruefeRucksackOhneLesen]: keine Tastatur, jeder
///   Knopf trägt ein Bild, jede Sache ihr Bild, die Szene und die Demo
///   kommen ohne Text aus, „Los!“ und „Fertig!“ sehen verschieden aus.
/// - [SechsWeltenAp4Schritte.pruefeRucksackLayout]: Touch-Ziele ≥ 48 dp,
///   treffbar, nichts überlappt.

/// Orts-IDs des Brauchwas in Anzeige-Reihenfolge (Welt-Katalog: Rucksack
/// packen, Einkaufswagen, Kosmo hat Hunger).
const List<String> brauchwasOrte = ['rucksack', 'einkaufswagen', 'kosmoHunger'];

/// Die Werte des Rucksack-Packens je Altersstufe aus Tabelle 1 der
/// Spezifikation (Spalten 1–3 auf die drei Altersstufen der App: 6–7, 8–9,
/// 10 Jahre): „4 Gegenstände, 2 nötig“ / „6, davon 3“ / „8, davon 4“.
typedef RucksackStufeWerte = ({
  /// Alter des Kindes an der Untergrenze der Stufe.
  int alter,

  /// Zahl der Sachen auf dem Tisch (= Auswahlmöglichkeiten).
  int gegenstaende,

  /// Zahl der Sachen, die der Ausflug wirklich braucht (= Fächer im
  /// Rucksack).
  int benoetigt,
});

const List<RucksackStufeWerte> rucksackWerteJeStufe = [
  (alter: 7, gegenstaende: 4, benoetigt: 2),
  (alter: 9, gegenstaende: 6, benoetigt: 3),
  (alter: 10, gegenstaende: 8, benoetigt: 4),
];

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

/// Die Schritte und Lesungen der AP4-Abnahme auf einem laufenden [Ap5Lauf].
extension SechsWeltenAp4Schritte on Ap5Lauf {
  static const String _gegenstandPraefix = 'rucksack_gegenstand_';
  static const String _eingepacktPraefix = 'rucksack_eingepackt_';

  /// Der Eintrag des Rucksack-Packens in der Datei auf dem „Gerät“ (`null`,
  /// solange der Ort keinen Fortschritt hat).
  Map<String, Object?>? dateiRucksack() {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.brauchwas.name];
    if (eintraege is! Map) return null;
    final rucksack = eintraege['rucksack'];
    return rucksack is Map ? Map<String, Object?>.from(rucksack) : null;
  }

  /// Betritt den Brauchwas wie ein Kind: Der Planet an Stelle 3 trägt kein
  /// Schloss (freigeschaltet – der Wunschmond ist geschafft), die vier
  /// Planeten dahinter bleiben gesperrt; das Kind tippt ihn an, Kosmo
  /// antwortet mit einem Satz, unter der Leiste steht „Brauchwas“, und die
  /// drei Orte stehen als Kacheln da. Liefert Kosmos Satz.
  Future<String> brauchwasBetreten({required String wo}) async {
    expect(
      schlossAn(3),
      findsNothing,
      reason: '$wo: Der Brauchwas ist freigeschaltet – kein Schloss.',
    );
    for (var stelle = 4; stelle <= 7; stelle++) {
      expect(
        schlossAn(stelle),
        findsOneWidget,
        reason: '$wo: Der Planet an Stelle $stelle bleibt gesperrt.',
      );
    }
    final zuvor = gesprochen.length;
    await planetAntippen(3);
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
      find.text('Brauchwas'),
      findsOneWidget,
      reason:
          '$wo: Unter der Planeten-Reihe steht der Name „Brauchwas“ – '
          'der Planet ist betreten.',
    );
    for (final ort in brauchwasOrte) {
      expect(
        ortKachel(ort),
        findsOneWidget,
        reason: '$wo: Der Brauchwas zeigt den Ort „$ort“.',
      );
    }
    return satz;
  }

  /// Öffnet das Rucksack-Packen über seine Kachel: Die Kachel ist offen (kein
  /// Schloss) und ein Tipp öffnet das Spiel.
  Future<void> rucksackOeffnen({required String wo}) async {
    final kachel = ortKachel('rucksack');
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Kachel „Rucksack packen“ steht auf dem Bildschirm.',
    );
    expect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason:
          '$wo: Die Kachel „Rucksack packen“ ist offen – kein Schloss, das '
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
      find.byKey(const Key('ort_screen_rucksack')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf die Rucksack-Kachel öffnet das Spiel.',
    );
  }

  /// Die Sache mit der [id] auf dem Tisch (die Tippfläche im Spiel, die Karte
  /// im Intro).
  Finder sache(String id) => find.byKey(Key('$_gegenstandPraefix$id'));

  /// Die IDs der Sachen, die auf dem Tisch liegen – von links nach rechts,
  /// oben nach unten (eingepackte lassen ihren Platz als Fragezeichen, sie
  /// zählen nicht mehr).
  List<String> rucksackSachenAufDemTisch() {
    final elemente = find
        .descendant(
          of: find.byKey(const Key('rucksack_tisch')),
          matching: find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key as ValueKey<String>).value.startsWith(
                  _gegenstandPraefix,
                ),
          ),
        )
        .evaluate()
        .toList();
    String idVon(Element e) => ((e.widget.key as ValueKey<String>).value)
        .substring(_gegenstandPraefix.length);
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

  /// Der Ausflug der Runde – gelesen aus dem Schlüssel der Szenen-Karte
  /// (`rucksack_szene_<id>`).
  Ausflug rucksackAusflug() {
    final karte = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key as ValueKey<String>).value.startsWith('rucksack_szene_'),
    );
    expect(karte, findsOneWidget, reason: 'Die Szene des Ausflugs steht da.');
    final id = ((tester.widget(karte).key as ValueKey<String>).value).substring(
      'rucksack_szene_'.length,
    );
    return Ausfluege.alle.firstWhere((a) => a.id == id);
  }

  /// Die Sachen auf dem Tisch, die der Ausflug wirklich braucht.
  List<String> rucksackNoetigeAufDemTisch() {
    final braucht = rucksackAusflug().braucht;
    return [
      for (final id in rucksackSachenAufDemTisch())
        if (braucht.contains(id)) id,
    ];
  }

  /// Die Sachen auf dem Tisch, die der Ausflug nicht braucht (Versuchungen).
  List<String> rucksackVersuchungenAufDemTisch() {
    final braucht = rucksackAusflug().braucht;
    return [
      for (final id in rucksackSachenAufDemTisch())
        if (!braucht.contains(id)) id,
    ];
  }

  /// Zahl der Fächer im Rucksack (gefüllt oder leer).
  int rucksackFaecher() {
    var n = 0;
    while (sichtbar('rucksack_fach_$n')) {
      n++;
    }
    return n;
  }

  /// Die eingepackten Sachen in Fächer-Reihenfolge (Fach 0 zuerst); leere
  /// Fächer lassen ihre Stelle aus.
  List<String> rucksackEingepackt() {
    final ids = <String>[];
    for (var i = 0; sichtbar('rucksack_fach_$i'); i++) {
      final bild = find.descendant(
        of: find.byKey(Key('rucksack_fach_$i')),
        matching: find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key as ValueKey<String>).value.startsWith(_eingepacktPraefix),
        ),
      );
      for (final e in bild.evaluate()) {
        ids.add(
          ((e.widget.key as ValueKey<String>).value).substring(
            _eingepacktPraefix.length,
          ),
        );
      }
    }
    return ids;
  }

  /// Zahl der Sterne im Fortschritts-Chip (einer je nötiger Sache).
  int rucksackFortschrittSterne() {
    var n = 0;
    while (sichtbar('rucksack_fortschritt_$n')) {
      n++;
    }
    return n;
  }

  /// Zahl der vollen Sterne im Fortschritts-Chip (eingepackte Sachen).
  int rucksackFortschrittVoll() {
    var voll = 0;
    for (var i = 0; sichtbar('rucksack_fortschritt_$i'); i++) {
      if (tester
              .widget<SymbolBild>(find.byKey(Key('rucksack_fortschritt_$i')))
              .symbol ==
          Symbol.stern) {
        voll++;
      }
    }
    return voll;
  }

  /// Zeigt die Ausflugs-Szene ein Bild (die Karte des Ausflugs ohne Worte)?
  bool rucksackSzeneTraegtBild() => find
      .descendant(
        of: find.byKey(const Key('rucksack_kopfzeile')),
        matching: find.byWidgetPredicate(
          (w) => w is Image && w.image is AssetImage,
        ),
      )
      .evaluate()
      .isNotEmpty;

  /// Das Kind tippt die nötige Sache „[id]“ an: Sie wandert in das nächste
  /// freie Fach, ihr Platz auf dem Tisch wird frei, der Fortschritts-Chip
  /// zählt, Kosmo lobt mit genau einem Satz.
  Future<void> rucksackEinpacken(String id, {required String wo}) async {
    final kachel = sache(id);
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Sache „$id“ liegt auf dem Tisch.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Sache „$id“ ist treffbar.',
    );
    final fachNr = rucksackEingepackt().length;
    final zuvor = gesprochen.length;
    await tester.tap(kachel);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(Key('rucksack_fach_$fachNr')),
        matching: find.byKey(Key('$_eingepacktPraefix$id')),
      ),
      findsOneWidget,
      reason: '$wo: „$id“ liegt im Fach $fachNr des Rucksacks.',
    );
    expect(
      find.byKey(Key('rucksack_platz_$id')),
      findsOneWidget,
      reason: '$wo: Der Platz von „$id“ auf dem Tisch ist frei (Fragezeichen).',
    );
    expect(
      sache(id),
      findsNothing,
      reason: '$wo: „$id“ liegt nicht mehr auf dem Tisch.',
    );
    expect(
      rucksackFortschrittVoll(),
      fachNr + 1,
      reason: '$wo: Der Fortschritts-Chip zählt ${fachNr + 1} volle Stern(e).',
    );
    pruefeKosmoSpricht(zuvor, wo: wo);
  }

  /// Das Kind tippt die überflüssige Sache „[id]“ an: Sie wackelt und bleibt
  /// liegen (nicht im Rucksack, kein Platz frei), keine Belohnung, Kosmo
  /// erklärt mit genau einem kindgerechten Satz ohne Vorwurf.
  Future<void> rucksackVersuchungTippen(String id, {required String wo}) async {
    final kachel = sache(id);
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Sache „$id“ liegt auf dem Tisch.',
    );
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Sache „$id“ ist treffbar.',
    );
    final vorher = tester.getRect(kachel);
    final eingepackt = rucksackEingepackt().length;
    final zuvor = gesprochen.length;
    await tester.tap(kachel);
    await tester.pump();
    // Das Wackeln: Die Kachel bewegt sich seitlich (ein paar Frames lang).
    var bewegt = false;
    for (var frame = 0; frame < 6 && !bewegt; frame++) {
      await tester.pump(const Duration(milliseconds: 60));
      final rect = tester.getRect(sache(id));
      if ((rect.left - vorher.left).abs() > 0.5 ||
          (rect.top - vorher.top).abs() > 0.5) {
        bewegt = true;
      }
    }
    expect(
      bewegt,
      isTrue,
      reason:
          '$wo: Die Sache „$id“ wackelt – ohne Lesen sieht das Kind: Das '
          'gehört nicht in den Rucksack.',
    );
    await tester.pumpAndSettle();
    expect(
      sache(id),
      findsOneWidget,
      reason: '$wo: „$id“ bleibt auf dem Tisch liegen.',
    );
    expect(
      find.byKey(Key('rucksack_platz_$id')),
      findsNothing,
      reason: '$wo: „$id“ ist nicht im Rucksack (kein freier Platz).',
    );
    expect(
      find.byKey(Key('$_eingepacktPraefix$id')),
      findsNothing,
      reason: '$wo: „$id“ steckt in keinem Fach.',
    );
    expect(
      rucksackEingepackt().length,
      eingepackt,
      reason: '$wo: Der Rucksack ist unverändert.',
    );
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Keine Belohnung – weiter packen.',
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
      anyOf(contains('nicht'), contains('wirklich'), contains('brauch')),
      reason:
          '$wo: Kosmo sagt, dass der Ausflug die Sache nicht braucht („$satz“).',
    );
  }

  /// Das Kind tippt den Haken, bevor alles Nötige drin ist: keine Belohnung,
  /// der Haken bleibt, Kosmo zeigt mit genau einem kindgerechten Satz auf die
  /// Lücke.
  Future<void> rucksackHakenZuFrueh({required String wo}) async {
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Vorher steht keine Belohnung.',
    );
    final zuvor = gesprochen.length;
    await tippen('rucksack_fertig');
    expect(
      sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Der Haken zu früh bringt keine Belohnung.',
    );
    expect(
      sichtbar('rucksack_fertig'),
      isTrue,
      reason: '$wo: Der Haken bleibt da – weiter packen.',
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
      anyOf(contains('fehlt'), contains('noch'), contains('bild')),
      reason:
          '$wo: Kosmo sagt, dass noch etwas fehlt, und weist auf das Bild '
          'des Ausflugs („$satz“).',
    );
  }

  /// Das Kind tippt den Haken mit allem Nötigen drin: Die Belohnung
  /// „Rucksack fertig!“ mit dem Rucksack-Bild und [sterne] Sternen erscheint,
  /// Kosmo jubelt mit genau einem Satz.
  Future<void> rucksackFertig({required String wo, required int sterne}) async {
    final zuvor = gesprochen.length;
    await tippen('rucksack_fertig');
    expect(
      sichtbar('belohnung'),
      isTrue,
      reason: '$wo: Der Haken bringt die Belohnung.',
    );
    expect(
      find.text('Rucksack fertig!'),
      findsOneWidget,
      reason: '$wo: Die Belohnung feiert den gepackten Rucksack.',
    );
    expect(
      find.byKey(const Key('rucksack_abzeichen')),
      findsOneWidget,
      reason: '$wo: Die Belohnung trägt ihr Bild (Rucksack).',
    );
    expect(
      belohnungsSterne(),
      sterne,
      reason:
          '$wo: Die Belohnung zeigt $sterne volle Stern(e) – Sterne nach der '
          'Regel des Spielstands (0 Fehler → 3, 1–2 Fehler → 2).',
    );
    expect(
      sichtbar('rucksack_fertig'),
      isFalse,
      reason: '$wo: Der Haken ist weg.',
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
      anyOf(contains('juhu'), contains('rucksack'), contains('geschafft')),
      reason: '$wo: Kosmo jubelt zum fertigen Rucksack („$satz“).',
    );
  }

  /// Prüft, dass das Rucksack-Packen ohne Lesen spielbar ist: keine
  /// Tastatur, jeder Knopf, der gerade steht, trägt ein Bild; jede Sache auf
  /// dem Tisch trägt ihr Bild; die Szene des Ausflugs ist ein Bild; die
  /// Bild-Demo neben Kosmo kommt ohne Text aus; „Los!“ und „Fertig!“ tragen
  /// verschiedene Bilder.
  void pruefeRucksackOhneLesen({required String wo}) {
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
      'rucksack_los',
      'rucksack_fertig',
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
    expect(
      bilderAuf('rucksack_los'),
      isNot(equals(bilderAuf('rucksack_fertig'))),
      reason:
          '$wo: „Los!“ und „Fertig!“ tragen verschiedene Bilder – das Kind '
          'unterscheidet sie ohne Lesen.',
    );
    for (final id in rucksackSachenAufDemTisch()) {
      final kachel = sache(id);
      expect(
        find.descendant(
          of: kachel,
          matching: find.byWidgetPredicate(
            (w) => w is Image && w.image is AssetImage,
          ),
        ),
        findsWidgets,
        reason: '$wo: Die Sache „$id“ trägt ihr Bild – ohne Lesen zu erkennen.',
      );
    }
    expect(
      rucksackSzeneTraegtBild(),
      isTrue,
      reason:
          '$wo: Die Szene des Ausflugs ist ein Bild – das Ziel ist ohne '
          'Lesen zu erkennen.',
    );
    final demo = find.byKey(const Key('rucksack_demo'));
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
  void pruefeRucksackLayout(String wo, {Finder? bereich}) {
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
