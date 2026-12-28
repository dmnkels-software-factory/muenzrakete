import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/rakete/raketen_regeln.dart';
import 'package:muenzrakete/core/rakete/raketenteil.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

/// Rakete und Welt-Abschluss (Issue „Sechs neue Welten …“, AP6, R3 und R5):
/// Regeln der Teile (AK1), das Merken der Feier im Spielstand (AK3) und ihr
/// Überleben im gespeicherten Stand (AK5).
void main() {
  /// Ein Stand mit dem Charakter und ohne Fortschritt.
  GameState stand({PersistenceService? persistenz}) {
    final s = GameState(persistenz: persistenz);
    s.charakterErstellen(const Character());
    return s;
  }

  /// Spielt die drei Orte der ersten Welt in Reihenfolge [reihenfolge].
  Future<void> welt1Spielen(GameState s, {List<String>? reihenfolge}) async {
    for (final ort in reihenfolge ?? Welt1Orte.alle) {
      await s.gibBelohnung(
        xpGewinn: 10,
        centGewinn: 10,
        sterneGewinn: 3,
        welt: Welt1Orte.welt,
        ort: ort,
      );
    }
  }

  group('RaketenRegeln (AP6, AK1: 7 Teile in fester Reihenfolge)', () {
    test('Sieben Teile in der Reihenfolge der Annahme A1, Teil n für Welt n',
        () {
      expect(Raketenteil.values, hasLength(7), reason: 'Insgesamt 7 Teile.');
      final namen = [
        for (final w in WeltId.values) RaketenRegeln.teilFuer(w).name,
      ];
      expect(
        namen,
        [
          'fluegel',
          'lackierung',
          'antrieb',
          'fenster',
          'antenne',
          'landebeine',
          'sternAnstrich',
        ],
        reason: 'A1: Flügel, Lackierung, Antrieb, Fenster, Antenne, '
            'Landebeine, Stern-Anstrich – je Welt eins, beginnend mit Welt 1.',
      );
      for (final teil in Raketenteil.values) {
        expect(
          teil.welt,
          WeltId.values[teil.index],
          reason: '${teil.name} gehört zu Welt ${teil.index + 1}.',
        );
        expect(teil.anrede, isNotEmpty, reason: 'Kosmo nennt jedes Teil.');
        expect(
          teil.assetName,
          startsWith('assets/images/rakete/'),
          reason: 'Die Grafik liegt im Rakete-Ordner.',
        );
        expect(
          teil.rissName,
          endsWith('_riss.png'),
          reason: 'Das fehlende Teil hat eine Umriss-Silhouette.',
        );
      }
    });

    test('Ohne Fortschritt hat die Rakete kein Teil; das nächste ist der Flügel',
        () {
      final s = stand();
      expect(RaketenRegeln.teile(s), isEmpty, reason: 'Neuer Stand: nichts.');
      expect(RaketenRegeln.anzahl(s), 0);
      expect(
        RaketenRegeln.naechstes(s),
        Raketenteil.fluegel,
        reason: 'Das erste Ziel ist der Flügel (Welt 1).',
      );
    });

    test('Ein vollständiger Ort bringt kein Teil, erst die volle Welt (AK1)',
        () async {
      final s = stand();
      await welt1Spielen(s, reihenfolge: [Welt1Orte.bank, Welt1Orte.geldstadt]);
      expect(
        RaketenRegeln.teile(s),
        isEmpty,
        reason: 'Zwei von drei Orten: noch kein Teil.',
      );
      await welt1Spielen(s, reihenfolge: [Welt1Orte.einkaufsladen]);
      expect(
        RaketenRegeln.teile(s),
        [Raketenteil.fluegel],
        reason: 'Welt 1 vollständig → Flügel.',
      );
      expect(RaketenRegeln.hatTeil(s, Raketenteil.fluegel), isTrue);
      expect(RaketenRegeln.hatTeil(s, Raketenteil.lackierung), isFalse);
      expect(RaketenRegeln.anzahl(s), 1);
      expect(
        RaketenRegeln.naechstes(s),
        Raketenteil.lackierung,
        reason: 'Nächstes Ziel: die Lackierung (Wunschmond).',
      );
    });

    test('Jede vollständige Welt bringt ihr Teil – auch einzeln und in Ruhe',
        () async {
      final s = stand();
      await s.ortGeschafft(
        WeltId.welt1,
        Welt1Orte.bank,
        sterne: 3,
      );
      // Nur die Zinsinsel ist komplett (ein ungewöhnlicher Stand): Das
      // zugehörige Teil gehört trotzdem zur Rakete – es ergibt sich aus dem
      // Fortschritt, nicht aus einer Kette.
      for (final ort in ['baeumchenBank', 'leihen', 'sparenOderLeihen']) {
        await s.ortGeschafft(WeltId.zinsinsel, ort, sterne: 1);
      }
      expect(
        RaketenRegeln.teile(s),
        [Raketenteil.landebeine],
        reason: 'Zinsinsel vollständig → Landebeine, Welt 1 nicht → kein '
            'Flügel.',
      );
      // Jetzt Welt 1 fertig: beide Teile in fester Reihenfolge.
      await welt1Spielen(s);
      expect(
        RaketenRegeln.teile(s),
        [Raketenteil.fluegel, Raketenteil.landebeine],
        reason: 'Teile stehen immer in der Reihenfolge von A1.',
      );
    });

    test('Alle sieben Welten geschafft: die Rakete ist komplett', () async {
      final s = stand();
      for (final welt in WeltId.values) {
        if (welt == Welt1Orte.welt) {
          await welt1Spielen(s);
          continue;
        }
        for (final ort in WeltKatalog.orte(welt)) {
          await s.ortGeschafft(welt, ort, sterne: 2);
        }
      }
      expect(RaketenRegeln.teile(s), Raketenteil.values);
      expect(RaketenRegeln.naechstes(s), isNull);
      expect(RaketenRegeln.anzahl(null), 0, reason: 'Ohne Stand: nichts.');
    });
  });

  group('Spielstand: Abschluss-Feier merken und gefeiert vermerken (AP6)', () {
    test('Erst der letzte Ort einer Welt merkt die Feier vor (AK3)', () async {
      final s = stand();
      await welt1Spielen(s, reihenfolge: [Welt1Orte.bank]);
      expect(
        s.weltenUngefeiert,
        isEmpty,
        reason: 'Ein Ort: nichts zu feiern.',
      );
      await welt1Spielen(s, reihenfolge: [Welt1Orte.geldstadt]);
      expect(s.weltenUngefeiert, isEmpty, reason: 'Zwei Orte: noch nichts.');
      expect(s.weltFeierAusstehend, isNull);
      await welt1Spielen(s, reihenfolge: [Welt1Orte.einkaufsladen]);
      expect(
        s.weltenUngefeiert,
        {WeltId.welt1},
        reason: 'Mit dem dritten Ort steht die Feier aus.',
      );
      expect(s.weltFeierAusstehend, WeltId.welt1);
    });

    test('Ein weiteres Spiel an der vollen Welt feiert nicht noch einmal',
        () async {
      final s = stand();
      // Erster Durchlauf mit je einem Stern: vollständig, Feier aus.
      for (final ort in Welt1Orte.alle) {
        await s.ortGeschafft(Welt1Orte.welt, ort, sterne: 1);
      }
      expect(s.weltFeierAusstehend, WeltId.welt1);
      await s.weltGefeiert(WeltId.welt1);
      expect(s.weltFeierAusstehend, isNull, reason: 'Gefeiert ist gefeiert.');
      // Noch einmal spielen, mit besserem Ergebnis: Der Eintrag ändert sich
      // (1 → 3 Sterne), die Welt war aber schon vollständig – keine Feier.
      await s.gibBelohnung(
        xpGewinn: 10,
        centGewinn: 10,
        sterneGewinn: 3,
        welt: Welt1Orte.welt,
        ort: Welt1Orte.bank,
      );
      expect(
        s.weltenUngefeiert,
        isEmpty,
        reason: 'Die Welt war schon vollständig: kein neuer Übergang, auch '
            'nicht mit geändertem Eintrag.',
      );
      expect(s.ortFortschritt(Welt1Orte.welt, Welt1Orte.bank).sterne, 3);
    });

    test('Ein Stand, der eine Welt ohne Flag vorweist, feiert nicht nach',
        () {
      final s = GameState(
        character: const Character(),
        fortschritt: {
          WeltId.welt1: {
            for (final ort in Welt1Orte.alle)
              ort: OrtFortschritt(geschafft: true, sterne: 1),
          },
        },
      );
      expect(
        RaketenRegeln.teile(s),
        [Raketenteil.fluegel],
        reason: 'Das Teil gehört trotzdem zur Rakete (abgeleitet).',
      );
      expect(
        s.weltFeierAusstehend,
        isNull,
        reason: 'Ohne gemerkten Übergang keine Feier (Altstand nach AP5).',
      );
    });

    test('weltGefeiert nimmt die Welt heraus, benachrichtigt und sichert',
        () async {
      final persistenz = InMemoryPersistence();
      final s = stand(persistenz: persistenz);
      await welt1Spielen(s);
      final speicherungenDavor = persistenz.saveCalls;
      var benachrichtigt = 0;
      s.addListener(() => benachrichtigt++);

      await s.weltGefeiert(WeltId.welt1);
      expect(s.weltFeierAusstehend, isNull);
      expect(benachrichtigt, 1, reason: 'Die Übersicht baut ohne Overlay neu.');
      expect(
        persistenz.saveCalls,
        speicherungenDavor + 1,
        reason: 'Das Ende der Feier wird sofort gesichert.',
      );
      // Erneut aufrufen ändert nichts und speichert nicht.
      await s.weltGefeiert(WeltId.welt1);
      expect(persistenz.saveCalls, speicherungenDavor + 1);
      expect(benachrichtigt, 1);
    });

    test('Die Belohnung des dritten Orts bleibt ein einziger Speichervorgang',
        () async {
      final persistenz = InMemoryPersistence();
      final s = stand(persistenz: persistenz);
      await welt1Spielen(s, reihenfolge: [Welt1Orte.bank, Welt1Orte.geldstadt]);
      final davor = persistenz.saveCalls;
      await s.gibBelohnung(
        xpGewinn: 10,
        centGewinn: 10,
        sterneGewinn: 3,
        welt: Welt1Orte.welt,
        ort: Welt1Orte.einkaufsladen,
      );
      expect(
        persistenz.saveCalls,
        davor + 1,
        reason: 'Ort, Belohnung und Feier-Flag in einem Write.',
      );
      expect(
        (await persistenz.load())?['weltenUngefeiert'],
        ['welt1'],
        reason: 'Die Flag steht in der Datei.',
      );
    });
  });

  group('Raketenteile und Feier überleben den Neustart (AP6, AK5)', () {
    test('toJson/ausJson: Fortschritt und ausstehende Feier bleiben erhalten',
        () async {
      final s = stand();
      await welt1Spielen(s);
      final geladen = GameState.ausJson(s.toJson());
      expect(
        RaketenRegeln.teile(geladen),
        [Raketenteil.fluegel],
        reason: 'Die Teile ergeben sich aus dem Fortschritt (AK5).',
      );
      expect(
        geladen.weltFeierAusstehend,
        WeltId.welt1,
        reason: 'Die ausstehende Feier steht im gespeicherten Stand.',
      );
      expect(
        geladen.toJson()['weltenUngefeiert'],
        ['welt1'],
        reason: 'Die Datei führt den Welt-Schlüssel.',
      );
    });

    test('Aus der Datei geladen: Teil und Feier-Flag sind wieder da', () async {
      final persistenz = InMemoryPersistence();
      final s = stand(persistenz: persistenz);
      await welt1Spielen(s);
      final geladen = await GameState.laden(persistenz);
      expect(RaketenRegeln.teile(geladen), [Raketenteil.fluegel]);
      expect(geladen.weltFeierAusstehend, WeltId.welt1);
      await geladen.weltGefeiert(WeltId.welt1);
      expect(
        geladen.weltFeierAusstehend,
        isNull,
        reason: 'Nach der Feier fragt der nächste Start nicht mehr.',
      );
      expect(
        RaketenRegeln.teile(await GameState.laden(persistenz)),
        [Raketenteil.fluegel],
        reason: 'Das Teil bleibt – auch ohne Feier.',
      );
    });

    test('Ein Stand der Version 2 (ohne Feld) lädt ohne ausstehende Feier',
        () {
      final json = {
        'version': 2,
        'character': const Character().toJson(),
        'fortschritt': {
          'welt1': {
            for (final ort in Welt1Orte.alle)
              ort: const OrtFortschritt(geschafft: true, sterne: 3).toJson(),
          },
        },
        'alter': 8,
      };
      final s = GameState.ausJson(GameState.migriereSpielstand(json));
      expect(s.weltFeierAusstehend, isNull);
      expect(s.weltenUngefeiert, isEmpty);
      expect(
        RaketenRegeln.teile(s),
        [Raketenteil.fluegel],
        reason: 'Der Altstand mit voller erster Welt behält sein Teil.',
      );
      expect(
        GameState.migriereSpielstand(json)['weltenUngefeiert'],
        isEmpty,
        reason: 'Schritt 2 → 3 ergänzt eine leere Liste.',
      );
    });

    test('Unbekannte und kaputte Einträge der Feier-Liste fallen weg', () {
      final s = GameState.ausJson({
        'weltenUngefeiert': ['welt1', 'pluto', 7, null],
      });
      expect(s.weltenUngefeiert, {WeltId.welt1});
      expect(
        GameState.ausJson({'weltenUngefeiert': 'welt1'}).weltenUngefeiert,
        isEmpty,
        reason: 'Keine Liste: leer.',
      );
    });
  });

  group('Kosmos Lob (AP6, AK3)', () {
    test('Ein Satz aus Welt und Teil, beide Zeilen einzeln lesbar', () {
      expect(
        KosmoTexte.weltGefeiert(WeltId.welt1, Raketenteil.fluegel),
        '${KosmoTexte.weltLob(WeltId.welt1)} '
        '${KosmoTexte.raketenteilLob(Raketenteil.fluegel)}',
      );
      expect(
        KosmoTexte.weltLob(WeltId.welt1),
        'Juhu! Du hast MünzRakete komplett geschafft!',
      );
      expect(KosmoTexte.raketenteilLob(Raketenteil.fluegel),
          'Deine Rakete bekommt Flügel!');
      expect(KosmoTexte.raketenteilLob(Raketenteil.lackierung),
          'Deine Rakete bekommt neue Farbe!');
    });
  });
}
