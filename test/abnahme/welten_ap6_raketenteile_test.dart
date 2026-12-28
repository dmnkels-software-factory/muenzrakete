import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'welten_ap5_kit.dart';
import 'welten_ap6_kit.dart';

/// Abnahme AP6 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Welt abschließen: Raketenteil und Feier.
///
/// - AK1: „Für jede vollständig geschaffte Welt bekommt die Rakete ein neues
///   Teil (7 Teile, feste Reihenfolge).“
/// - AK2: „Die Rakete in der Übersicht zeigt alle erhaltenen Teile als
///   Gesamtfortschritt.“
/// - AK5: „Raketenteile bleiben nach Neustart erhalten.“
///
/// Die Minispiele der neuen Welten kommen erst mit den Paketen AP8 bis AP25 –
/// ein Kind kann heute nur die bisherige Welt spielen (das prüft die Abnahme
/// der Feier in `welten_ap6_feier_test.dart` mit dem echten Spielablauf). Für
/// die übrigen Welten öffnen die Tests die App mit dem Spielstand eines
/// Kindes, das schon so weit ist (Spielstanddatei auf dem „Gerät“), und lesen
/// an der Rakete der Übersicht, welche Teile in Farbe stehen und welche als
/// gestrichelte Silhouette fehlen.
///
/// Maß ist Annahme A1 der Spezifikation: sieben Teile in fester Reihenfolge
/// – Flügel, Lackierung, Antrieb, Fenster, Antenne, Landebeine, Stern-Anstrich
/// –, Teil n für Welt n.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;

  /// Die Stellen (1–7) der Welten in [welten].
  Set<int> nummern(Iterable<WeltId> welten) => {
    for (final welt in welten) welt.index + 1,
  };

  testWidgets(
    'AK1, AK2, AK5: Kind, das die bisherige Welt, den Wunschmond und Brauchwas vollständig geschafft hat und im Schnäppchen-Stern einen von drei Orten (Spielstand auf dem Gerät, Fire HD 10): Die Rakete zeigt genau Flügel, Lackierung und Antrieb in Farbe – Fenster, Antenne, Landebeine und Stern-Anstrich als Silhouette; nach einem Neustart ist es unverändert',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      const fertig = [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas];
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: fertig,
          teilweise: {WeltId.schnaepchenStern: 1},
        ),
      );
      await lauf.bestandskindOeffnen(8);

      // 1. Drei vollständige Welten – drei Teile in Farbe, in fester
      //    Reihenfolge die ersten drei; der angefangene Schnäppchen-Stern
      //    bringt noch kein viertes.
      lauf.pruefeTeile(nummern(fertig), wo: 'Drei Welten geschafft');
      final bild = await lauf.bildaufnahme();
      final rakete = tester.getRect(find.byKey(const Key('rakete')));
      final roteFlaeche = await lauf.flaecheInProzent(bild, rakete, istRot);
      final violetteFlaeche = await lauf.flaecheInProzent(
        bild,
        rakete,
        istViolett,
      );
      expect(
        roteFlaeche,
        greaterThan(2),
        reason:
            'AK2: Der Flügel (Welt 1) ist ohne Lesen als rote Fläche zu '
            'sehen ($roteFlaeche %).',
      );
      expect(
        violetteFlaeche,
        greaterThan(1),
        reason:
            'AK2: Die Lackierung (Welt 2) ist ohne Lesen als violette '
            'Fläche zu sehen ($violetteFlaeche %).',
      );
      await lauf.fotografieren('ap6-rakete-drei-teile');

      // 2. Neustart: unverändert.
      await lauf.appOeffnen();
      lauf.pruefeTeile(
        nummern(fertig),
        wo: 'Drei Welten geschafft, nach dem Neustart',
      );
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      waechter.pruefen();
    },
  );

  testWidgets(
    'AK1, AK2: Kind, das sechs Welten vollständig geschafft hat und im Herzstern zwei von drei Orten (Spielstand auf dem Gerät, großes Tablet quer): Die Rakete zeigt die ersten sechs Teile in Farbe – nur der Stern-Anstrich fehlt als Silhouette',
    (tester) async {
      final lauf = Ap5Lauf.starten(
        tester,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      final fertig = WeltId.values.take(6).toList();
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: fertig,
          teilweise: {WeltId.herzstern: 2},
          alter: 9,
        ),
      );
      await lauf.bestandskindOeffnen(9);

      lauf.pruefeTeile(nummern(fertig), wo: 'Sechs Welten geschafft');
      expect(
        lauf.teilEbene('sternAnstrich', fehlt: true),
        findsOneWidget,
        reason:
            'AK1: Ohne den Herzstern fehlt genau der Stern-Anstrich '
            '(Teil 7 für Welt 7).',
      );
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      waechter.pruefen();
    },
  );

  testWidgets(
    'AK1, AK2: Kind, das alle sieben Welten vollständig geschafft hat (Spielstand auf dem Gerät, Fire HD 10): Die Rakete zeigt alle sieben Teile in Farbe – Flügel, Lackierung, Antrieb, Fenster, Antenne, Landebeine und Stern-Anstrich – und keine Silhouette mehr',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      final fertig = WeltId.values.toList();
      lauf.hauptdateiSchreiben(lauf.standMitWelten(fertig: fertig, alter: 10));
      await lauf.bestandskindOeffnen(10);

      lauf.pruefeTeile(nummern(fertig), wo: 'Alle sieben Welten geschafft');
      expect(
        find.byKey(const Key('rakete')),
        findsOneWidget,
        reason: 'AK2: Die Rakete steht in der Übersicht.',
      );
      await lauf.fotografieren('ap6-rakete-alle-sieben-teile');
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      waechter.pruefen();
    },
  );
}
