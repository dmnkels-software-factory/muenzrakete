import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Widget;
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/spiele/jobs_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt5_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/fleissstern/fleissstern_orte.dart';

/// Jobs auf dem Fleißstern (Issue „Sechs neue Welten mit 18 Minispielen“,
/// AP10): Die Werte je Altersstufe folgen Tabelle 1 (Spalten 1–3, denn die
/// App hat drei Altersstufen – wie in AP1 bis AP9), die Logik führt durch
/// alle drei Jobs mit Lohn, Zeitablauf und Fehlversuchen, und die drei Orte
/// des Fleißsterns sind in der Registry angemeldet – „Jobs“ und (seit AP11)
/// die Fleiß-Uhr sind offen, der Limonadenstand noch zu.
void main() {
  group('Jobs: Werte je Altersstufe (Tabelle 1, Zeile „Jobs (je Job)“)', () {
    /// Tabelle 1 nennt vier Stufen; die App hat drei Altersstufen. Spalte 1
    /// = 6–7 Jahre, 2 = 8–9 Jahre, 3 = 10 Jahre (`tabellenStufe`).
    const tabelle = <int, ({int sekunden, int einheiten, int lohnCent})>{
      1: (sekunden: 60, einheiten: 3, lohnCent: 100),
      2: (sekunden: 50, einheiten: 4, lohnCent: 100),
      3: (sekunden: 45, einheiten: 5, lohnCent: 200),
    };

    for (final stufe in Altersstufe.values) {
      final spalte = tabellenStufe(stufe);
      final erwartet = tabelle[spalte]!;

      test('$stufe (Tabelle 1, Spalte $spalte): ${erwartet.sekunden} s, '
          '${erwartet.einheiten} Einheiten, ${erwartet.lohnCent} Cent je Einheit',
          () {
        final werte = JobsRegeln.fuer(stufe);
        expect(werte.zeitLimit.inSeconds, erwartet.sekunden,
            reason: 'Zeitlimit je Job nach Tabelle 1.');
        expect(werte.einheiten, erwartet.einheiten,
            reason: 'Einheiten je Job nach Tabelle 1.');
        expect(werte.lohnCentJeEinheit, erwartet.lohnCent,
            reason: 'Lohn je Einheit nach Tabelle 1.');
      });
    }

    test('mehr Stufe heißt weniger Zeit, mehr Einheiten, nie weniger Lohn', () {
      final werte = [for (final s in Altersstufe.values) JobsRegeln.fuer(s)];
      for (var i = 1; i < werte.length; i++) {
        expect(werte[i].zeitLimit.inSeconds, lessThan(werte[i - 1].zeitLimit.inSeconds),
            reason: 'Die Uhr kürzer mit jeder Stufe.');
        expect(werte[i].einheiten, greaterThan(werte[i - 1].einheiten),
            reason: 'Mehr Einheiten mit jeder Stufe.');
        expect(werte[i].lohnCentJeEinheit, greaterThanOrEqualTo(werte[i - 1].lohnCentJeEinheit),
            reason: 'Der Lohn je Einheit sinkt nie.');
      }
    });

    test('höchster Lohn eines Jobs: alle Einheiten mal Lohn', () {
      expect(JobsRegeln.fuer(Altersstufe.jahr6bis7).maxLohnCent, 300);
      expect(JobsRegeln.fuer(Altersstufe.jahr8bis9).maxLohnCent, 400);
      expect(JobsRegeln.fuer(Altersstufe.jahr10).maxLohnCent, 1000);
    });

    test('Kisten beim Pakete sortieren: kleine Auswahl bis Stufe 2, ab Stufe 3 mehr', () {
      expect(JobsRegeln.fuer(Altersstufe.jahr6bis7).kisten, 2);
      expect(JobsRegeln.fuer(Altersstufe.jahr8bis9).kisten, 3);
      expect(JobsRegeln.fuer(Altersstufe.jahr10).kisten, 3);
    });

    test('Werte sind gleich, wenn Stufe und Inhalte gleich sind', () {
      const a = JobsWerte(
        zeitLimit: Duration(seconds: 60),
        einheiten: 3,
        lohnCentJeEinheit: 100,
        kisten: 2,
      );
      const b = JobsWerte(
        zeitLimit: Duration(seconds: 60),
        einheiten: 3,
        lohnCentJeEinheit: 100,
        kisten: 2,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(JobsRegeln.fuer(Altersstufe.jahr6bis7), a);
    });
  });

  group('Jobs: Logik', () {
    JobsZustand stufe1([int? seed]) => JobsZustand(
          werte: JobsRegeln.fuer(Altersstufe.jahr6bis7),
          random: Random(seed ?? 1),
        );

    test('vor dem Start ist das Intro; ein Job lässt sich noch nicht wählen', () {
      final spiel = stufe1();
      expect(spiel.phase, JobsPhase.intro);
      expect(spiel.jobWaehlen(JobArt.blumen), isFalse);
      expect(spiel.einheitErledigen(), JobsErgebnis.geschlossen);
      expect(spiel.paketSortieren(0), JobsErgebnis.geschlossen);
      expect(spiel.istErledigt(JobArt.blumen), isFalse);
    });

    test('start öffnet die Wahl; ein zweiter Start ändert nichts', () {
      final spiel = stufe1();
      spiel.start();
      expect(spiel.phase, JobsPhase.wahl);
      spiel.start();
      expect(spiel.phase, JobsPhase.wahl);
    });

    test('Blumen gießen: drei Einheiten bringen 3 €, danach wieder Wahl', () {
      final spiel = stufe1();
      var meldungen = 0;
      spiel.addListener(() => meldungen++);
      spiel.start();
      expect(spiel.jobWaehlen(JobArt.blumen), isTrue);
      expect(spiel.phase, JobsPhase.spielen);
      expect(spiel.job, JobArt.blumen);
      expect(spiel.erledigt, 0);
      expect(spiel.fortschritt, 0.0);
      expect(spiel.paketSortieren(0), JobsErgebnis.geschlossen,
          reason: 'Beim Gießen gibt es keine Kisten.');
      for (var i = 1; i <= 3; i++) {
        expect(spiel.jobFertig, isFalse, reason: 'Vor Schritt $i ist der Job nicht fertig.');
        expect(spiel.einheitErledigen(), JobsErgebnis.ok);
        expect(spiel.erledigt, i);
        expect(spiel.lohnCent, 100 * i);
      }
      expect(spiel.jobFertig, isFalse, reason: 'Nach dem Ende ist kein Job mehr unterwegs.');
      expect(spiel.phase, JobsPhase.wahl, reason: 'Noch zwei Jobs offen.');
      expect(spiel.istErledigt(JobArt.blumen), isTrue);
      expect(spiel.erledigteJobs, [JobArt.blumen]);
      expect(spiel.einheitErledigen(), JobsErgebnis.geschlossen,
          reason: 'Nach Job-Ende gibt es keinen Schritt mehr.');
      expect(meldungen, 5, reason: 'Wahl und drei Schritte melden je einmal.');
    });

    test('Roboter putzen: die Einheiten des Jobs, Lohn wie Blumen', () {
      final spiel = stufe1();
      spiel.start();
      spiel.jobWaehlen(JobArt.roboter);
      for (var i = 0; i < 3; i++) {
        expect(spiel.einheitErledigen(), JobsErgebnis.ok);
      }
      expect(spiel.phase, JobsPhase.wahl);
      expect(spiel.istErledigt(JobArt.roboter), isTrue);
      expect(spiel.lohnCent, 300);
    });

    test('Pakete sortieren: die richtige Kiste nimmt das Paket, die falsche zählt als Fehler', () {
      final spiel = stufe1();
      spiel.start();
      expect(spiel.jobWaehlen(JobArt.pakete), isTrue);
      expect(spiel.paketFarbe, isNotNull);
      expect(spiel.paketFarbe, inInclusiveRange(0, 1), reason: 'Stufe 1: zwei Kisten.');
      expect(spiel.einheitErledigen(), JobsErgebnis.geschlossen,
          reason: 'Pakete werden nur über die Kiste sortiert.');

      final richtige = spiel.paketFarbe!;
      final falsche = 1 - richtige;
      expect(spiel.paketSortieren(falsche), JobsErgebnis.falsch);
      expect(spiel.fehler, 1);
      expect(spiel.erledigt, 0, reason: 'Das Paket bleibt.');
      expect(spiel.paketFarbe, richtige, reason: 'Dasselbe Paket, noch einmal.');

      expect(spiel.paketSortieren(richtige), JobsErgebnis.ok);
      expect(spiel.erledigt, 1);
      expect(spiel.lohnCent, 100);
      expect(spiel.paketSortieren(5), JobsErgebnis.geschlossen,
          reason: 'Eine Kiste außerhalb der Reihe zählt nicht.');

      // Die beiden weiteren Pakete.
      for (var i = 0; i < 2; i++) {
        expect(spiel.paketSortieren(spiel.paketFarbe!), JobsErgebnis.ok);
      }
      expect(spiel.phase, JobsPhase.wahl);
      expect(spiel.istErledigt(JobArt.pakete), isTrue);
      expect(spiel.lohnCent, 300);
      expect(spiel.fehler, 1);
    });

    test('alle drei Jobs erledigt: geschafft mit Sternen nach Fehlversuchen', () {
      final spiel = stufe1();
      spiel.start();
      // Blumen und Roboter ohne Fehler.
      spiel.jobWaehlen(JobArt.blumen);
      for (var i = 0; i < 3; i++) {
        spiel.einheitErledigen();
      }
      spiel.jobWaehlen(JobArt.roboter);
      for (var i = 0; i < 3; i++) {
        spiel.einheitErledigen();
      }
      expect(spiel.phase, JobsPhase.wahl);
      // Pakete mit einem Fehlversuch.
      spiel.jobWaehlen(JobArt.pakete);
      expect(spiel.jobWaehlen(JobArt.blumen), isFalse, reason: 'Erledigte Jobs sind nicht mehr wählbar.');
      spiel.paketSortieren(1 - spiel.paketFarbe!);
      for (var i = 0; i < 3; i++) {
        spiel.paketSortieren(spiel.paketFarbe!);
      }
      expect(spiel.phase, JobsPhase.geschafft);
      expect(spiel.sterne, GameState.sterneFuerFehler(1));
      expect(spiel.sterne, 2);
      expect(spiel.lohnCent, 900, reason: 'Neun Einheiten zu 1 €.');
      expect(spiel.erledigteJobs, JobArt.values);
      expect(spiel.paketFarbe, isNull);
    });

    test('ohne Fehler gibt es drei Sterne', () {
      final spiel = stufe1();
      spiel.start();
      for (final job in JobArt.values) {
        spiel.jobWaehlen(job);
        for (var i = 0; i < 3; i++) {
          job == JobArt.pakete
              ? spiel.paketSortieren(spiel.paketFarbe!)
              : spiel.einheitErledigen();
        }
      }
      expect(spiel.phase, JobsPhase.geschafft);
      expect(spiel.sterne, 3);
    });

    test('die Uhr läuft ab: Nochmal-Phase, Lohn bleibt, Fehler zählt; nochmal führt zur Wahl', () {
      final spiel = stufe1();
      spiel.start();
      spiel.jobWaehlen(JobArt.blumen);
      spiel.einheitErledigen();
      expect(spiel.lohnCent, 100);
      spiel.zeitAbgelaufen();
      expect(spiel.phase, JobsPhase.nochmal);
      expect(spiel.fehler, 1);
      expect(spiel.lohnCent, 100, reason: 'Verdienter Lohn bleibt im Topf.');
      expect(spiel.job, JobArt.blumen, reason: 'Die Szene bleibt stehen.');
      expect(spiel.einheitErledigen(), JobsErgebnis.geschlossen);
      spiel.zeitAbgelaufen();
      expect(spiel.fehler, 1, reason: 'Ein zweiter Ablauf ohne laufenden Job zählt nicht.');

      spiel.nochmal();
      expect(spiel.phase, JobsPhase.wahl);
      expect(spiel.job, isNull);
      expect(spiel.erledigt, 0);
      expect(spiel.istErledigt(JobArt.blumen), isFalse);
      expect(spiel.jobWaehlen(JobArt.blumen), isTrue, reason: 'Der abgebrochene Job steht wieder zur Wahl.');
    });

    test('nach dem letzten Job löst ein Ablauf der Uhr nichts mehr aus', () {
      final spiel = stufe1();
      spiel.start();
      for (final job in JobArt.values) {
        spiel.jobWaehlen(job);
        for (var i = 0; i < 3; i++) {
          job == JobArt.pakete
              ? spiel.paketSortieren(spiel.paketFarbe!)
              : spiel.einheitErledigen();
        }
      }
      spiel.zeitAbgelaufen();
      expect(spiel.phase, JobsPhase.geschafft);
      expect(spiel.sterne, 3);
    });

    test('neu (Nochmal in der Feier): leerer Topf, alle Jobs wieder offen', () {
      final spiel = stufe1();
      spiel.start();
      for (final job in JobArt.values) {
        spiel.jobWaehlen(job);
        for (var i = 0; i < 3; i++) {
          job == JobArt.pakete
              ? spiel.paketSortieren(spiel.paketFarbe!)
              : spiel.einheitErledigen();
        }
      }
      spiel.neu();
      expect(spiel.phase, JobsPhase.wahl);
      expect(spiel.lohnCent, 0);
      expect(spiel.erledigteJobs, isEmpty);
      expect(spiel.sterne, 0);
      expect(spiel.fehler, 0);
      spiel.neu();
      expect(spiel.phase, JobsPhase.wahl, reason: 'In der Wahl ändert neu nichts.');
    });

    test('Stufe 3 (10 Jahre): fünf Einheiten zu 2 €, drei Kisten', () {
      final spiel = JobsZustand(
        werte: JobsRegeln.fuer(Altersstufe.jahr10),
        random: Random(7),
      );
      spiel.start();
      spiel.jobWaehlen(JobArt.roboter);
      for (var i = 0; i < 5; i++) {
        expect(spiel.einheitErledigen(), JobsErgebnis.ok);
      }
      expect(spiel.lohnCent, 1000);
      expect(spiel.phase, JobsPhase.wahl);

      spiel.jobWaehlen(JobArt.pakete);
      final farben = <int>{spiel.paketFarbe!};
      for (var i = 0; i < 5; i++) {
        expect(spiel.paketFarbe, inInclusiveRange(0, 2));
        farben.add(spiel.paketFarbe!);
        expect(spiel.paketSortieren(spiel.paketFarbe!), JobsErgebnis.ok);
      }
      expect(farben.length, greaterThan(1), reason: 'Mit Seed 7 kommen verschiedene Farbpunkte vor.');
    });

    test('die Farbpunkte der Pakete kommen nur aus dem injizierten Zufall', () {
      List<int> farben(int seed) {
        final spiel = JobsZustand(
          werte: JobsRegeln.fuer(Altersstufe.jahr10),
          random: Random(seed),
        )..start()..jobWaehlen(JobArt.pakete);
        final reihe = <int>[spiel.paketFarbe!];
        for (var i = 0; i < 4; i++) {
          spiel.paketSortieren(spiel.paketFarbe!);
          reihe.add(spiel.paketFarbe!);
        }
        return reihe;
      }
      expect(farben(3), farben(3), reason: 'Gleicher Seed, gleiche Reihe.');
      expect(farben(3), hasLength(5));
    });
  });

  group('Jobs: Orte des Fleißsterns', () {
    test('der Katalog kennt die drei Orts-IDs des Fleißsterns in fester Reihenfolge', () {
      expect(WeltKatalog.orte(WeltId.fleissStern), ['jobs', 'fleissUhr', 'limonadenstand']);
    });

    test('die Registry meldet alle drei Orte an: Jobs, Fleiß-Uhr und Limonadenstand offen', () {
      placeRegistry.zuruecksetzen();
      final jobs = placeRegistry.finde('jobs');
      expect(jobs, isA<JobsOrt>());
      expect(jobs!.nochZu, isFalse, reason: 'Das Spiel ist spielbar.');
      expect(jobs.name, 'Jobs');
      expect(jobs.unterzeile, isNotEmpty);
      expect(jobs.pictogram, isA<Widget>());

      final uhr = placeRegistry.finde('fleissUhr');
      expect(uhr, isA<FleissUhrOrt>());
      expect(uhr!.nochZu, isFalse, reason: 'Die Fleiß-Uhr ist seit AP11 spielbar.');
      final limo = placeRegistry.finde('limonadenstand');
      expect(limo, isA<LimonadenstandOrt>());
      expect(limo!.nochZu, isFalse, reason: 'Der Limonadenstand ist seit AP12 spielbar.');

      expect(fleissSternOrte.map((o) => o.id), ['jobs', 'fleissUhr', 'limonadenstand']);
      expect(fleissSternOrte.where((o) => o.nochZu), isEmpty,
          reason: 'Alle Orte des Fleißsterns sind spielbar.');
      expect(placeRegistry.weltenOrte.where((o) => o.nochZu).map((o) => o.id),
          unorderedEquals(['sparenOderLeihen']),
          reason: 'Nur der noch nicht gebaute Ort der Zinsinsel (AP15) ist noch zu – Leihen kostet etwas ist seit AP14 offen.');
    });
  });
}

Matcher inInclusiveRange(int min, int max) => predicate<int>((v) => v >= min && v <= max, 'zwischen $min und $max');
