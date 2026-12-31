import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/spiele/sparschwein_rennen_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt2_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/ui/screens/places/wunschmond/sparschwein_rennen_screen.dart'
    show SparschweinRennenOrt;

/// Sparschwein-Rennen auf dem Wunschmond (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP2 – Akzeptanzkriterien 1 und 2; Entwurf Abschnitt 7): Die
/// Werte je Altersstufe entsprechen Tabelle 1 (Spalten 1–3 auf 6–7 / 8–9 /
/// 10 Jahre: Renndauer, Stationen, Münze je Station, Ziel), und die Logik
/// folgt den Regeln: Jede Station bringt eine Münze, Sparen lässt die Rakete
/// wachsen (15 % je Euro), Ausgeben nicht; das Ziel beendet das Rennen, Zeit
/// oder die letzte Station ohne Ziel führen zu „Nochmal“, das eine frische
/// Fahrt startet.
void main() {
  /// Das Alter steht für seine Altersstufe (wie `welt1_schwierigkeit_test`).
  RennenWerte werte(int alter) =>
      RennenRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  group('Sparschwein-Rennen: Werte je Altersstufe (Tabelle 1)', () {
    test('6–7 Jahre: 30 s, 3 Stationen, 1 € je Station, Ziel 2 €', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.zeitLimit, const Duration(seconds: 30), reason: 'Tabelle 1, Stufe 1: 30 s.');
      expect(w.stationen, 3, reason: 'Tabelle 1, Stufe 1: 3 Stationen.');
      expect(w.stationCent, 100, reason: 'Tabelle 1, Stufe 1: 1 € je Station.');
      expect(w.zielCent, 200, reason: 'Tabelle 1, Stufe 1: Ziel 2 €.');
    });

    test('8–9 Jahre: 40 s, 4 Stationen, 1 € je Station, Ziel 3 €', () {
      final w = werte(8);
      expect(w, werte(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.zeitLimit, const Duration(seconds: 40), reason: 'Tabelle 1, Stufe 2: 40 s.');
      expect(w.stationen, 4, reason: 'Tabelle 1, Stufe 2: 4 Stationen.');
      expect(w.stationCent, 100, reason: 'Tabelle 1, Stufe 2: 1 € je Station.');
      expect(w.zielCent, 300, reason: 'Tabelle 1, Stufe 2: Ziel 3 €.');
    });

    test('10 Jahre: 50 s, 5 Stationen, 2 € je Station, Ziel 4 €', () {
      final w = werte(10);
      expect(w.zeitLimit, const Duration(seconds: 50), reason: 'Tabelle 1, Stufe 3: 50 s.');
      expect(w.stationen, 5, reason: 'Tabelle 1, Stufe 3: 5 Stationen.');
      expect(w.stationCent, 200, reason: 'Tabelle 1, Stufe 3: 2 € je Station.');
      expect(w.zielCent, 400, reason: 'Tabelle 1, Stufe 3: Ziel 4 €.');
    });

    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Renndauer, Stationen und Ziel wachsen mit der Stufe', () {
      final stufen = Altersstufe.values.map(RennenRegeln.fuer).toList();
      for (var i = 1; i < stufen.length; i++) {
        expect(
          stufen[i].zeitLimit,
          greaterThan(stufen[i - 1].zeitLimit),
          reason: '${stufen[i].runtimeType}: Die Renndauer steigt je Stufe.',
        );
        expect(stufen[i].stationen, greaterThan(stufen[i - 1].stationen));
        expect(stufen[i].zielCent, greaterThan(stufen[i - 1].zielCent));
      }
    });

    test('Das Geld aller Stationen reicht für das Ziel – auch mit einem Ausgeben',
        () {
      for (final stufe in Altersstufe.values) {
        final w = RennenRegeln.fuer(stufe);
        final alles = w.stationen * w.stationCent;
        expect(
          alles,
          greaterThanOrEqualTo(w.zielCent),
          reason: '${stufe.name}: Wer nie ausgibt, erreicht das Ziel.',
        );
        expect(
          alles - w.stationCent,
          greaterThanOrEqualTo(w.zielCent),
          reason:
              '${stufe.name}: Ein Ausgaben ist erlaubt, ohne das Ziel zu '
              'gefährden („wer spart, sieht seine Rakete wachsen“).',
        );
      }
    });

    test('Die Rakete wächst um 15 % je gespartem Euro', () {
      expect(RennenWerte.raketeMassstab(0), 1.0, reason: 'Ohne Sparen Maßstab 1.');
      expect(RennenWerte.raketeMassstab(100), closeTo(1.15, 1e-9), reason: '1 € → 1,15.');
      expect(RennenWerte.raketeMassstab(200), closeTo(1.3, 1e-9), reason: '2 € → 1,3.');
      expect(RennenWerte.raketeMassstab(400), closeTo(1.6, 1e-9), reason: '4 € → 1,6.');
    });
  });

  group('Sparschwein-Rennen: Logik', () {
    test('Vor „Los!“ gibt es keine Entscheidung; „Los!“ startet Station 1', () {
      final spiel = RennenZustand(werte: werte(7));
      expect(spiel.phase, RennenPhase.intro);
      expect(spiel.station, 0, reason: 'Vor dem Start steht keine Station an.');
      expect(spiel.entscheidungOffen, isFalse);
      expect(spiel.sparen(), RennenErgebnis.geschlossen);
      expect(spiel.ausgeben(), RennenErgebnis.geschlossen);
      spiel.zeitAbgelaufen();
      expect(spiel.phase, RennenPhase.intro, reason: 'Ohne laufende Fahrt passiert nichts.');
      expect(spiel.station, 0, reason: 'Auch nach den Versuchen läuft nichts.');

      spiel.start();
      expect(spiel.phase, RennenPhase.fahren);
      expect(spiel.station, 1);
      expect(spiel.entscheidungOffen, isTrue);
      expect(spiel.gespartCent, 0, reason: 'Noch ist nichts im Schwein.');
      expect(spiel.raketeMassstab, 1.0);
      expect(spiel.letzteStation, isFalse);

      spiel.start();
      expect(spiel.station, 1, reason: 'Ein zweiter Start ändert nichts.');
    });

    test('Mit 7 Jahren: zweimal sparen erreicht das 2-€-Ziel mitten im Rennen – '
        '3 Sterne, die dritte Station kommt nicht mehr', () {
      final spiel = RennenZustand(werte: werte(7));
      var meldungen = 0;
      spiel.addListener(() => meldungen++);

      spiel.start();
      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.gespartCent, 100);
      expect(spiel.raketeMassstab, closeTo(1.15, 1e-9), reason: '1 € → Rakete 1,15.');
      expect(spiel.station, 2, reason: 'Die Rakete fliegt zur nächsten Station.');
      expect(spiel.fortschritt, closeTo(0.5, 1e-9));
      expect(spiel.phase, RennenPhase.fahren);

      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.gespartCent, 200);
      expect(spiel.raketeMassstab, closeTo(1.3, 1e-9), reason: '2 € → Rakete 1,3.');
      expect(spiel.phase, RennenPhase.geschafft, reason: 'Das Ziel beendet das Rennen.');
      expect(spiel.zielErreicht, isTrue);
      expect(spiel.sterne, 3, reason: 'Nichts ausgegeben → 3 Sterne.');
      expect(spiel.entscheidungOffen, isFalse);
      expect(spiel.sparen(), RennenErgebnis.geschlossen, reason: 'Nach dem Ziel ist Schluss.');
      expect(spiel.ausgeben(), RennenErgebnis.geschlossen);
      expect(meldungen, 3, reason: 'Start plus zwei Entscheidungen melden je einmal.');
    });

    test('Einmal ausgeben: Die Münze ist weg, die Rakete wächst nicht, das Ziel '
        'klappt an der letzten Station mit 2 Sternen', () {
      final spiel = RennenZustand(werte: werte(7));
      spiel.start();
      expect(spiel.ausgeben(), RennenErgebnis.ok);
      expect(spiel.ausgegeben, 1);
      expect(spiel.gespartCent, 0);
      expect(spiel.raketeMassstab, 1.0, reason: 'Ausgeben lässt die Rakete nicht wachsen.');
      expect(spiel.station, 2, reason: 'Die Rakete fliegt trotzdem weiter.');
      expect(spiel.phase, RennenPhase.fahren);

      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.letzteStation, isTrue, reason: 'Station 3 ist die letzte.');
      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.phase, RennenPhase.geschafft);
      expect(spiel.gespartCent, 200);
      expect(spiel.sterne, 2, reason: 'Ein Ausgeben → 2 Sterne (Regel des Spielstands).');
    });

    test('Zweimal ausgeben: Nach der letzten Station ohne Ziel bietet Kosmo „Nochmal“ an, '
        'das eine frische Fahrt bei Station 1 startet', () {
      final spiel = RennenZustand(werte: werte(7));
      spiel.nochmal();
      expect(spiel.phase, RennenPhase.intro, reason: '„Nochmal“ vor dem Ende ändert nichts.');

      spiel.start();
      expect(spiel.ausgeben(), RennenErgebnis.ok);
      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.ausgeben(), RennenErgebnis.ok);
      expect(spiel.phase, RennenPhase.nochmal);
      expect(spiel.ende, RennenEnde.zielVerfehlt);
      expect(spiel.gespartCent, 100, reason: 'Nur die eine gesparte Münze – zu wenig für 2 €.');
      expect(spiel.sterne, 0, reason: 'Kein Erfolg → keine Sterne.');
      expect(spiel.station, 3, reason: 'Die Rakete blieb an der letzten Station stehen.');
      expect(spiel.sparen(), RennenErgebnis.geschlossen);
      expect(spiel.ausgeben(), RennenErgebnis.geschlossen);

      spiel.nochmal();
      expect(spiel.phase, RennenPhase.fahren, reason: 'Die neue Fahrt läuft sofort.');
      expect(spiel.station, 1);
      expect(spiel.gespartCent, 0);
      expect(spiel.ausgegeben, 0);
      expect(spiel.raketeMassstab, 1.0, reason: 'Die Rakete startet wieder klein.');
      expect(spiel.ende, isNull);
    });

    test('Die Zeit läuft ab: Kosmo bietet „Nochmal“ an; nach dem Ende meldet die '
        'Uhr nichts mehr', () {
      final spiel = RennenZustand(werte: werte(7));
      spiel.start();
      expect(spiel.sparen(), RennenErgebnis.ok);
      spiel.zeitAbgelaufen();
      expect(spiel.phase, RennenPhase.nochmal);
      expect(spiel.ende, RennenEnde.zeitUm);
      expect(spiel.gespartCent, 100, reason: 'Das Gesparte bleibt stehen.');
      expect(spiel.sterne, 0);
      expect(spiel.entscheidungOffen, isFalse);

      // Ein verspäteter zweiter Ablauf ändert nichts mehr.
      spiel.zeitAbgelaufen();
      expect(spiel.phase, RennenPhase.nochmal);
      expect(spiel.ende, RennenEnde.zeitUm);
    });

    test('Mit 10 Jahren: 2-€-Münzen, Ziel 4 € – zweimal sparen genügt', () {
      final spiel = RennenZustand(werte: werte(10));
      spiel.start();
      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.gespartCent, 200);
      expect(spiel.raketeMassstab, closeTo(1.3, 1e-9), reason: '2 € → Rakete 1,3.');
      expect(spiel.station, 2);
      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.phase, RennenPhase.geschafft, reason: '4 € ≥ Ziel 4 €.');
      expect(spiel.sterne, 3);
    });

    test('Mit 10 Jahren: dreimal ausgeben reicht noch für das Ziel (2 × 2 € = 4 €), '
        'viermal nicht', () {
      final zielErreicht = RennenZustand(werte: werte(10));
      zielErreicht.start();
      for (var i = 0; i < 3; i++) {
        expect(zielErreicht.ausgeben(), RennenErgebnis.ok);
      }
      expect(zielErreicht.phase, RennenPhase.fahren, reason: 'Station 4 läuft.');
      expect(zielErreicht.sparen(), RennenErgebnis.ok);
      expect(zielErreicht.phase, RennenPhase.fahren, reason: '2 € reichen noch nicht.');
      expect(zielErreicht.letzteStation, isTrue, reason: 'Station 5 ist die letzte.');
      expect(zielErreicht.sparen(), RennenErgebnis.ok);
      expect(zielErreicht.phase, RennenPhase.geschafft, reason: '2 × 2 € = 4 € am Ziel.');
      expect(zielErreicht.sterne, 1, reason: 'Drei Ausgaben → 1 Stern.');

      final verfehlt = RennenZustand(werte: werte(10));
      verfehlt.start();
      for (var i = 0; i < 4; i++) {
        expect(verfehlt.ausgeben(), RennenErgebnis.ok);
      }
      expect(verfehlt.phase, RennenPhase.fahren, reason: 'Station 5 läuft.');
      expect(verfehlt.sparen(), RennenErgebnis.ok);
      expect(verfehlt.phase, RennenPhase.nochmal, reason: '2 € < 4 €.');
      expect(verfehlt.ende, RennenEnde.zielVerfehlt);
    });

    test('Mit 9 Jahren: vier Stationen, Ziel 3 € – einmal ausgeben, dreimal sparen', () {
      final spiel = RennenZustand(werte: werte(9));
      spiel.start();
      expect(spiel.ausgeben(), RennenErgebnis.ok);
      for (var i = 0; i < 3; i++) {
        expect(spiel.sparen(), RennenErgebnis.ok);
      }
      expect(spiel.phase, RennenPhase.geschafft);
      expect(spiel.gespartCent, 300);
      expect(spiel.sterne, 2);
    });

    test('„Nochmal“ nach der Feier startet eine frische Fahrt: Station 1, leeres '
        'Schwein, keine Sterne – eine zweite Fahrt zählt wieder', () {
      final spiel = RennenZustand(werte: werte(7));
      spiel.start();
      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.phase, RennenPhase.geschafft);
      expect(spiel.sterne, 3);

      spiel.nochmal();
      expect(spiel.phase, RennenPhase.fahren, reason: 'Nach der Feier wird wieder gefahren.');
      expect(spiel.station, 1);
      expect(spiel.gespartCent, 0);
      expect(spiel.ausgegeben, 0);
      expect(spiel.sterne, 0, reason: 'Die Sterne der ersten Fahrt gehören ihrer Feier.');
      expect(spiel.raketeMassstab, 1.0);

      // Zweite Fahrt mit einem Ausgeben → wieder geschafft, 2 Sterne.
      expect(spiel.ausgeben(), RennenErgebnis.ok);
      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.sparen(), RennenErgebnis.ok);
      expect(spiel.phase, RennenPhase.geschafft);
      expect(spiel.sterne, 2);
    });

    test('„Nochmal“ im Intro und im laufenden Rennen ändert nichts', () {
      final spiel = RennenZustand(werte: werte(7));
      spiel.nochmal();
      expect(spiel.phase, RennenPhase.intro, reason: 'Vor „Los!“ gibt es nichts neu zu starten.');
      expect(spiel.station, 0);

      spiel.start();
      expect(spiel.sparen(), RennenErgebnis.ok);
      spiel.nochmal();
      expect(spiel.phase, RennenPhase.fahren, reason: 'Eine laufende Fahrt wird nicht abgebrochen.');
      expect(spiel.station, 2, reason: 'Station 2 bleibt die laufende.');
      expect(spiel.gespartCent, 100, reason: 'Das Gesparte bleibt.');
    });

    test('Die Werte müssen zum Ziel passen (assert)', () {
      expect(
        () => RennenZustand(
          werte: const RennenWerte(
            zeitLimit: Duration(seconds: 30),
            stationen: 2,
            stationCent: 100,
            zielCent: 500,
          ),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Reicht das Geld aller Stationen nicht für das Ziel, ist die Tabelle falsch.',
      );
    });
  });

  group('Sparschwein-Rennen: Kachel auf dem Wunschmond', () {
    const ort = SparschweinRennenOrt();

    test('Die Unterzeile ist ein vollständiger, kurzer Satz (Review PR #35)',
        () {
      final unterzeile = ort.unterzeile;
      expect(
        unterzeile,
        'Sparen lässt die Rakete wachsen',
        reason: 'Die Unterzeile sagt in einem Satz, was das Spiel lehrt.',
      );
      // Nicht mitten im Satz abgebrochen: kein Nachspann wie „Rakete wächst
      // mit“, der ein weiteres Wort verlangt.
      const nachspannen = [
        ' mit', ' und', ' oder', ' zu', ' auf', ' bei', ' in', ' der', ' die',
        ' das', ' den', ' dem', ' lässt',
      ];
      for (final nachspann in nachspannen) {
        expect(
          unterzeile.endsWith(nachspann),
          isFalse,
          reason: '„$unterzeile“ endet nicht auf „$nachspann“ (abgebrochener '
              'Halbsatz).',
        );
      }
      expect(
        unterzeile.trim(),
        unterzeile,
        reason: 'Die Unterzeile hat keine Randabstände.',
      );
      // Kurz wie die Nachbarkacheln („Sparen oder Eis?“, „Wünsche sortieren“):
      // höchstens 32 Zeichen, damit sie auf den Tablets in einer Zeile bleibt
      // (der UI-Test prüft das auf beiden Zielgrößen).
      expect(
        unterzeile.length,
        lessThanOrEqualTo(32),
        reason: 'Die Unterzeile bleibt kurz (${unterzeile.length} Zeichen).',
      );
    });

    test('Key und Name der Kachel sind unverändert', () {
      expect(
        ort.id,
        'sparschweinRennen',
        reason: 'Stabile Orts-ID (Key ort_karte_sparschweinRennen).',
      );
      expect(ort.name, 'Sparschwein-Rennen', reason: 'Der Name bleibt.');
    });
  });
}
