import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';

import '../helfer/bild_pixels.dart' show Bild, bilddaten;

import 'package:muenzrakete/ui/widgets/konfetti_regen.dart';

import 'ui_kit.dart' show loeseBilderAuf;
import 'welten_ap5_kit.dart' show Ap5Lauf, Rgba, bildpunkt, farbAbstand;

/// Werkzeugkasten der Abnahme zu AP6 (Issue „Sechs neue Welten, Fortschritt
/// je Welt, Raketenteile und Schwierigkeit nach Alter“): Raketenteile und
/// Feier zum Abschluss einer Welt.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über
/// den Werkzeugkasten von AP5 ([Ap5Lauf]). Dazu kommen die Schritte, die AP6
/// neu bringt: die Rakete in der Übersicht lesen (welche Teile in Farbe,
/// welche als Silhouette), der dritte Ort, nach dessen Rückkehr die Feier
/// erscheint – ohne sie mit einem `pumpAndSettle` durchzulaufen – und die
/// Maße der Spezifikation, gegen die geprüft wird ([teileDerSpezifikation]).

/// Die sieben Raketenteile der Spezifikation (R5) in fester Reihenfolge –
/// Teil n gehört zu Welt n (Annahme A1: Flügel, Lackierung, Antrieb, Fenster,
/// Antenne, Landebeine, Stern-Anstrich) – mit dem Schlüssel-Name ihrer Ebene
/// an der Rakete der Übersicht (`rakete_teil_<schluessel>` in Farbe,
/// `rakete_teil_<schluessel>_fehlt` als gestrichelte Silhouette).
const List<({String name, String schluessel})> teileDerSpezifikation = [
  (name: 'Flügel', schluessel: 'fluegel'),
  (name: 'Lackierung', schluessel: 'lackierung'),
  (name: 'Antrieb', schluessel: 'antrieb'),
  (name: 'Fenster', schluessel: 'fenster'),
  (name: 'Antenne', schluessel: 'antenne'),
  (name: 'Landebeine', schluessel: 'landebeine'),
  (name: 'Stern-Anstrich', schluessel: 'sternAnstrich'),
];

/// Wie Kosmo das Teil [stelle] (1–7) nennt (Entwurf Abschnitt 4: „Deine
/// Rakete bekommt {teil}!“ – Flügel, neue Farbe, Antrieb, Fenster, Antenne,
/// Landebeine, Stern).
const List<String> teileGesprochen = [
  'Flügel',
  'neue Farbe',
  'Antrieb',
  'Fenster',
  'Antenne',
  'Landebeine',
  'Stern',
];

/// Ist der Bildpunkt ein kräftiges Rot (die Flügel der Rakete)?
bool istRot(Rgba c) => c.r > 200 && c.g < 140 && c.b < 140;

/// Ist der Bildpunkt ein kräftiges Violett (die Lackierung der Rakete)?
bool istViolett(Rgba c) => c.r > 95 && c.r < 160 && c.g < 115 && c.b > 220;

/// Die Farbe des noch offenen Rings (Entwurf Abschnitt 5: „leer #2A3A5C“).
Rgba get ringOffen => bildpunkt(const Color(0xFF2A3A5C));

/// Der Ring der vollständigen Welt [ring] steht geschlossen in der Farbe
/// [farbe] der gefeierten Welt – nicht in der Farbe des offenen Rings.
///
/// Entwurf Abschnitt 4 (Feier-Overlay): „der vollständige Planet mit
/// geschlossenem Ring“ – vom ersten Frame an, denn das Kind sieht die Feier
/// sofort; Abschnitt 5: „Fortschrittsring: gefüllt in Planetenfarbe“.
void pruefeRingGeschlossen(
  Rgba ring, {
  required Rgba farbe,
  required String wo,
}) {
  expect(
    farbAbstand(ring, farbe),
    lessThanOrEqualTo(16),
    reason:
        '$wo: Der Ring der vollständigen Welt steht in der Planetenfarbe der '
        'gefeierten Welt (gemessen $ring, erwartet $farbe).',
  );
  expect(
    farbAbstand(ring, ringOffen),
    greaterThan(40),
    reason:
        '$wo: Der Ring ist geschlossen – er zeigt nicht die Farbe des offenen '
        'Rings #2A3A5C (gemessen $ring).',
  );
}

/// Die Schritte der AP6-Abnahme auf einem laufenden [Ap5Lauf].
extension Ap6Schritte on Ap5Lauf {
  /// Die Ebene des Teils [schluessel] an der Rakete der Übersicht – in Farbe
  /// oder, mit [fehlt], als gestrichelte Silhouette.
  Finder teilEbene(String schluessel, {bool fehlt = false}) =>
      find.byKey(Key('rakete_teil_$schluessel${fehlt ? '_fehlt' : ''}'));

  /// Die Nummern (1–7) der Teile, die an der Rakete der Übersicht in Farbe
  /// stehen – gelesen an den Ebenen der Rakete.
  List<int> teileInFarbe() => [
    for (final (i, teil) in teileDerSpezifikation.indexed)
      if (teilEbene(teil.schluessel).evaluate().isNotEmpty) i + 1,
  ];

  /// Prüft am Bildschirm, welche Teile die Rakete trägt: [inFarbe] sind die
  /// Nummern (1–7) der Teile in Farbe, alle übrigen stehen als Silhouette
  /// da – kein weiteres und kein fehlendes.
  void pruefeTeile(Set<int> inFarbe, {required String wo}) {
    expect(
      find.byKey(const Key('rakete')),
      findsOneWidget,
      reason: '$wo: Die Übersicht zeigt die Rakete.',
    );
    expect(
      teileInFarbe(),
      inFarbe.toList()..sort(),
      reason:
          '$wo: Genau die Teile ${inFarbe.toList()..sort()} stehen in Farbe '
          'an der Rakete (gemessen: ${teileInFarbe()}).',
    );
    for (final (i, teil) in teileDerSpezifikation.indexed) {
      final nummer = i + 1;
      expect(
        teilEbene(teil.schluessel),
        inFarbe.contains(nummer) ? findsOneWidget : findsNothing,
        reason:
            '$wo: ${teil.name} (Teil $nummer) steht '
            '${inFarbe.contains(nummer) ? 'in Farbe' : 'nicht in Farbe'} an '
            'der Rakete.',
      );
      expect(
        teilEbene(teil.schluessel, fehlt: true),
        inFarbe.contains(nummer) ? findsNothing : findsOneWidget,
        reason:
            '$wo: ${teil.name} (Teil $nummer) steht '
            '${inFarbe.contains(nummer) ? 'nicht' : 'als gestrichelte '
                      'Silhouette'} als fehlend an der Rakete.',
      );
    }
  }

  /// Anteil der Bildpunkte im Rechteck [rect] (in Prozent), auf die
  /// [trifft] zutrifft – die Fläche, die ein Kind von einer Farbe sieht.
  Future<double> flaecheInProzent(
    Bild bild,
    Rect rect,
    bool Function(Rgba) trifft,
  ) async {
    var gesamt = 0;
    var treffer = 0;
    for (var x = rect.left + 0.5; x < rect.right; x += 1) {
      for (var y = rect.top + 0.5; y < rect.bottom; y += 1) {
        final wert = bild.an(Offset(x, y));
        if (wert.a < 0) continue;
        gesamt++;
        if (trifft(wert)) treffer++;
      }
    }
    expect(gesamt, greaterThan(0), reason: 'Das Rechteck $rect liegt im Bild.');
    return 100 * treffer / gesamt;
  }

  /// Die Farbe des Fortschrittsrings [ring] (ein Ring von 8 dp Breite,
  /// Entwurf Abschnitt 5) im Bild [bild]: der Median der Bildpunkte auf der
  /// Mittellinie des Rings – die Kante seines Rechtecks –, an 24 Stellen
  /// rund um den Ring, frei von der Scheibe in seiner Mitte. Ein Stern des
  /// Sternregens, der eine Stelle verdeckt, ändert den Median nicht.
  Rgba ringFarbe(Finder ring, Bild bild) {
    final rechteck = tester.getRect(ring);
    final mitte = rechteck.center;
    final radius = rechteck.longestSide / 2;
    final werte = <Rgba>[];
    for (var winkel = 0; winkel < 360; winkel += 15) {
      final bogen = winkel * math.pi / 180;
      final stelle = mitte + Offset(math.cos(bogen), math.sin(bogen)) * radius;
      final wert = bild.an(stelle);
      if (wert.a >= 0) werte.add(wert);
    }
    expect(
      werte,
      hasLength(24),
      reason: 'Der Ring liegt vollständig im Bild ($rechteck).',
    );
    int mittel(int Function(Rgba) kanal) {
      final alle = werte.map(kanal).toList()..sort();
      return alle[alle.length ~/ 2];
    }

    return (
      r: mittel((c) => c.r),
      g: mittel((c) => c.g),
      b: mittel((c) => c.b),
      a: 255,
    );
  }

  /// Die Farbe des Rings der vollständigen Welt in der Feier, wie er jetzt
  /// im Bild steht – ohne Zeit zu verbringen (der erste Frame der Feier).
  Future<Rgba> ringFarbeDerFeier() async => ringFarbe(
    find.byKey(const Key('welt_feier_planet')),
    await aufnahmeJetzt(),
  );

  /// Öffnet die App komplett neu (frische Instanz, lädt aus der Datei im
  /// „Gerätespeicher“) und pumpt nur so weit, bis die Feier zum Abschluss
  /// einer Welt steht – ein `pumpAndSettle` liefe durch die Feier hindurch
  /// und beendete sie, bevor das Kind sie sieht.
  Future<void> appOeffnenBisFeier() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      RepaintBoundary(
        child: MuenzRaketeApp(
          persistenz: DateiPersistenz(
            verzeichnis: () async => geraeteSpeicher,
            dateisystem: const IoDateisystem(),
          ),
          sound: FakeSoundService(),
          sprache: sprache,
        ),
      ),
    );
    await warteBis(
      () => sichtbar('welt_feier') || sichtbar('welt_zurueck_button'),
      'Die App hat den Startbildschirm nach 40 s nicht erreicht.',
    );
    for (var versuch = 0; versuch < 60 && !sichtbar('welt_feier'); versuch++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.byKey(const Key('welt_feier')),
      findsOneWidget,
      reason: 'Nach dem Start erscheint die Feier zum Abschluss der Welt.',
    );
  }

  /// Spielt den Einkaufsladen fehlerfrei – wie ein Kind ohne Lesen, über die
  /// Schritte des Werkzeugkastens AP5 ([Ap5Lauf.einkaufsladenLoesen]; die
  /// Werte kommen aus der Schwierigkeit des Alters, Annahme A2) – bis zur
  /// Belohnung und schließt sie: Das Kind steht dann im Ort, einen Schritt
  /// vor der Übersicht.
  Future<void> einkaufsladenBisBelohnungWeg() async {
    await minispielOeffnen(
      Welt1Orte.einkaufsladen,
      find.byKey(Key('spiel_karte_${EinkaufsladenBezahlen.idWert}')),
    );
    await einkaufsladenLoesen();
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Eine vollständige Runde endet in der Belohnung.',
    );
    await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ort_zurueck_button')),
      findsOneWidget,
      reason: 'Nach der Belohnung steht das Kind im Ort.',
    );
  }

  /// Das Kind verlässt den Ort Richtung Übersicht und wartet, bis die Feier
  /// zum Abschluss einer Welt erscheint. Steht die Level-Feier im Weg, tippt
  /// das Kind „Weiter!“ – erst, wenn der Ort vom Bildschirm gewichen ist, so
  /// wie es ihm begegnet. Gibt zurück, ob eine Level-Feier dazwischenkam.
  Future<bool> ortVerlassenBisFeier() async {
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    var levelFeier = false;
    for (var versuch = 0; versuch < 80 && !sichtbar('welt_feier'); versuch++) {
      await tester.pump(const Duration(milliseconds: 100));
      final weiter = find.byKey(const Key('levelup_weiter')).hitTestable();
      if (!sichtbar('ort_zurueck_button') && weiter.evaluate().isNotEmpty) {
        levelFeier = true;
        await tester.tap(weiter);
      }
    }
    expect(
      find.byKey(const Key('welt_feier')),
      findsOneWidget,
      reason:
          'Nach der Rückkehr aus dem dritten Ort erscheint die Feier zum '
          'Abschluss der Welt in der Übersicht.',
    );
    return levelFeier;
  }

  /// Bildschirmfoto zu einem Zeitpunkt, an dem eine Animation läuft (die
  /// Feier) – es wird keine Zeit verbracht: Nur die Grafiken werden
  /// aufgelöst, dann ein Frame gezeichnet. Nach `build/abnahme-bilder/` –
  /// kein Prüfkriterium, darf keinen Test scheitern lassen.
  Future<void> fotografierenJetzt(String name) async {
    try {
      await loeseBilderAuf(tester);
      await tester.pump();
      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } catch (e) {
      debugPrint('Bildschirmfoto $name konnte nicht erstellt werden: $e');
    }
  }

  /// Pumpt in Schritten von [schritt] weiter, bis [fertig] zutrifft – höchstens
  /// [maximal] lang. Gibt zurück, ob [fertig] eingetreten ist.
  Future<bool> pumpenBis(
    bool Function() fertig, {
    required Duration maximal,
    Duration schritt = const Duration(milliseconds: 100),
  }) async {
    var verbracht = Duration.zero;
    while (!fertig() && verbracht < maximal) {
      await tester.pump(schritt);
      verbracht += schritt;
    }
    return fertig();
  }

  /// Bildaufnahme des ganzen Bildschirms ohne Zeitverbrauch (nur die
  /// Grafiken werden aufgelöst, dann ein Frame gezeichnet) – für Messungen
  /// an einer laufenden Animation.
  Future<Bild> aufnahmeJetzt() async {
    await loeseBilderAuf(tester);
    await tester.pump();
    return bilddaten(tester, find.byType(MuenzRaketeApp).first);
  }
}

/// Die Mittelpunkte der Sterne des Sternregens [regen] im Fläche-Rechteck
/// [flaeche] zum Zeitpunkt seines Animationswerts – so, wie der Sternregen
/// sie hinlegt (Fallbahn über die 1,3-fache Höhe, Drift nach rechts oder
/// links). Sterne außerhalb des Bildschirms lassen weg.
List<Offset> sternPositionen(KonfettiRegen regen, Rect flaeche) {
  final t = regen.animation.value;
  final bahn = flaeche.height * 1.3;
  return [
    for (final teil in regen.teile)
      if ((teil.startY + t * teil.geschwindigkeit) * bahn >= -20 &&
          (teil.startY + t * teil.geschwindigkeit) * bahn <=
              flaeche.height + 20)
        Offset(
          flaeche.width * (teil.x + teil.seitenDrift * t),
          (teil.startY + t * teil.geschwindigkeit) * bahn,
        ),
  ];
}

/// Der größte Kanalunterschied (0–255) zwischen den Bildpunkten an [stelle]
/// in zwei Aufnahmen – wie stark sich dort etwas zwischen den beiden
/// Zeitpunkten hebt.
int unterschiedAn(Bild mit, Bild ohne, Offset stelle) {
  final a = mit.an(stelle);
  final b = ohne.an(stelle);
  if (a.a < 0 || b.a < 0) return -1;
  return [
    (a.r - b.r).abs(),
    (a.g - b.g).abs(),
    (a.b - b.b).abs(),
  ].reduce((x, y) => x > y ? x : y);
}
