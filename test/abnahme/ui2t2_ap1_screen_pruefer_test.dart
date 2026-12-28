import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';

import '../helfer/bekannte_befunde.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/screen_pruefer.dart';
import 'ui_kit.dart';
import 'ui2t2_kit.dart';

/// Abnahme der UI-Überholung 2 – Teil 2, AP1 (Teil 1 und Teil 2): Der
/// gemeinsame Screen-Prüfer.
///
/// Issue „Spielstand sicher speichern, …“ (AP7, Akzeptanzkriterium 14): Die
/// App läuft fest im Querformat, die Hochformat-Größen sind aus
/// `test/helfer/pruefgroessen.dart` entfernt. Dieser Prüfer läuft seitdem
/// über genau die beiden Querformat-Prüfgrößen 1280×800 und 1920×1200 –
/// unverändert über jeden Screen der App, nach Ende aller Animationen.
///
/// Akzeptanzkriterium 2 (AP1): „Der Test-Helfer prüft die Kriterien zu
/// Fehlerstil, Wortumbrüchen, Abschneiden, Überlappung und 12-dp-Abständen
/// für jeden Screen in allen vier Prüfgrößen; die Screenshots entstehen nach
/// Ende aller Animationen.“ [test]
///
/// Vier Nachweise, jeder für sich nötig:
///
/// 1. **Umfang:** Die Prüfgrößen sind genau die beiden Querformat-Größen
///    (1280×800 und 1920×1200 – seit AP7 des Issues „Spielstand sicher
///    speichern, …“ gibt es keine Hochformat-Prüfgröße mehr);
///    die Screen-Liste enthält jeden festen Screen, jeden Ort der Registry
///    und jedes Minispiel der Registry (die beiden Dialoge als modale
///    Overlays deklariert).
/// 2. **Lauf über die echte App:** Jeder Screen wird in jeder Prüfgröße über
///    den echten Ablauf geöffnet und geprüft – nach Ende aller Animationen.
///    Fehlerstil-Befunde darf es dort nie geben (Kriterium 1). Die übrigen
///    Klassen (Wortumbruch, Abschneiden, Überlappung, Abstand) beheben die
///    Pakete AP2–AP9 je Screen; hier zählt, dass der Prüfer sie sieht:
///    - eine **unabhängige Gegenprobe** durchgeht dieselben Texte – was sie
///      als Wortumbruch im Wort, als abgeschnitten oder unterstrichen findet,
///      muss der Prüfer melden;
///    - die **Fehler aus dem Issue** meldet der Prüfer auf dem Screen, auf dem
///      das Issue sie sieht, solange sie offen sind (heute keiner mehr);
///      behobene Fehler (seit AP2 der „Einkaufsladen“-Wortumbruch, seit AP6
///      „Gesicht: Rundes G…“ abgeschnitten, seit AP8 „Sparabenteuer“ 4 dp
///      über der Kosmo-Blase) dürfen nicht mehr gemeldet werden;
///    - jede gemeldete Überlappung und jeder gemeldete Abstand zwischen zwei
///      App-Keys **real** ist (unabhängig an den Rechtecken der Keys gemessen);
///    - die **Namen stabil** sind (zweiter Lauf = erster Lauf, kein
///      Flutter-interner Key) – nur so lässt sich die Befund-Liste abgleichen;
///    - die Befunde über alle Prüfgrößen **genau der Befund-Liste**
///      entsprechen: nichts Neues (sonst rot), nichts Veraltetes (die Liste
///      darf nur schrumpfen).
/// 3. **Die Befund-Liste versteckt nichts (AP1b):** Fehlerstil und fehlender
///    `Material`-Vorfahre stehen in keiner Liste; jeder Eintrag ist mit Grund
///    dokumentiert und entweder eine bewusste Ausnahme (Kriterium 4/5) oder
///    einem Paket zugeordnet, das ihn behebt; die Liste nennt nur Screens der
///    Prüfung; jede Ausnahme tritt wirklich auf. Der Abgleich selbst wird
///    gegenprobiert: neuer Befund rot, veralteter Eintrag rot, Fehlerstil rot
///    – auch wenn er in der Liste steht.
/// 4. **Gegenproben am künstlichen Screen:** Jede der fünf Fehlerklassen
///    wird am konstruierten Screen erkannt, ein sauberer Screen gemeldet
///    nichts, ein endlicher Flug wird bis zum Ende abgewartet, ein Dialog
///    über dem Abdunkler wird getrennt vom Screen darunter geprüft – und die
///    Feinschliffe aus AP1b treffen: gleichnamige Flächen eines Bausteins
///    sind ein Element, Leerraum am Zeilenende ist kein Abschneiden, ein Wort
///    über die Box schon, Knöpfe heißen nach ihrem App-Key.
void main() {
  const festenScreens = {
    'start_erstellung',
    'start_begruessung',
    'welt',
    'garderobe',
    'levelup_feier',
    'belohnung',
  };
  const allowedArten = {
    'fehlerstil',
    'ohneMaterial',
    'wortumbruch',
    'abgeschnitten',
    'ueberlappung',
    'abstand',
  };

  /// Fehler aus dem Issue, die der Prüfer auf dem genannten Screen sehen
  /// muss: Screen → (Art, alle Teilstrings des Element-Namens).
  ///
  /// Fehler 2 („Einkaufsladen“ bricht mitten im Wort um, Ortskacheln) steht
  /// seit AP2 nicht mehr hier: Der Name steht in einer Zeile, der Prüfer
  /// meldet auf „welt“ keinen Wortumbruch. Käme er zurück, wäre er ein neuer
  /// Befund außerhalb der Liste – der Abgleich unten macht ihn rot.
  ///
  /// Fehler 5 („Gesicht: Rundes G…“ abgeschnitten, Charakter-Erstellung)
  /// steht seit AP6 nicht mehr hier: Jede Option steht als eigener
  /// Auswahl-Chip da, der Prüfer meldet auf „start_erstellung“ nichts
  /// Abgeschnittenes (unten ausdrücklich geprüft). Käme der Fehler zurück,
  /// wäre er ein neuer Befund außerhalb der Liste – der Abgleich macht ihn rot.
  ///
  /// Fehler 8 (Bank hoch – Knopf „Sparabenteuer“ 4 dp über der Kosmo-Blase)
  /// steht seit AP8 nicht mehr hier: Zwischen der Startkarte und der
  /// Kosmo-Leiste liegen 12 dp, der Prüfer meldet auf „ort_bank“ keinen
  /// Abstand mehr (unten ausdrücklich geprüft). Käme der Fehler zurück, wäre
  /// er ein neuer Befund außerhalb der Liste – der Abgleich macht ihn rot.
  const fehlerAusDemIssue = <String, List<(String, List<String>)>>{};

  group('AK2 Umfang des Prüfers', () {
    test('Die Prüfgrößen sind 1280×800 und 1920×1200 – nur Querformat', () {
      // Issue „Spielstand sicher speichern, …“ (AP7, Akzeptanzkriterium 14):
      // Die App läuft fest im Querformat, die Hochformat-Größen 800×1280 und
      // 1200×1920 sind aus test/helfer/pruefgroessen.dart entfernt. Die
      // beiden Querformat-Prüfgrößen von früher bleiben unverändert erhalten.
      expect(
        pruefgroessen
            .map(
              (p) => '${p.groesse.width.toInt()}×${p.groesse.height.toInt()}',
            )
            .toSet(),
        {'1280×800', '1920×1200'},
        reason:
            'Die Spezifikation nennt genau diese beiden Querformat-Prüfgrößen.',
      );
      expect(
        pruefgroessen,
        hasLength(2),
        reason: 'Keine dritte Prüfgröße – insbesondere keine im Hochformat.',
      );
      for (final pruefgroesse in pruefgroessen) {
        expect(
          pruefgroesse.groesse.width,
          greaterThan(pruefgroesse.groesse.height),
          reason:
              'Die Prüfgröße „${pruefgroesse.name}“ ist breiter als hoch – '
              'eine Größe mit Höhe über Breite wäre Hochformat.',
        );
      }
    });

    test('Die Screen-Liste enthält jeden festen Screen, jeden Ort und jedes Minispiel', () {
      final faelle = screenFaelle();
      final namen = faelle.map((f) => f.name).toSet();
      expect(
        namen,
        hasLength(faelle.length),
        reason: 'Keine doppelten Screen-Namen.',
      );
      for (final name in festenScreens) {
        expect(
          namen,
          contains(name),
          reason: 'Der Screen „$name“ fehlt in der Prüfung.',
        );
      }
      for (final ort in placeRegistry.places) {
        expect(
          namen,
          contains('ort_${ort.id}'),
          reason: 'Der Ort „${ort.id}“ fehlt in der Prüfung.',
        );
      }
      for (final spiel in minigameRegistry.spiele) {
        expect(
          namen,
          contains('spiel_${spiel.id}'),
          reason: 'Das Minispiel „${spiel.id}“ fehlt in der Prüfung.',
        );
      }
      for (final dialog in const ['levelup_feier', 'belohnung']) {
        expect(
          faelle.firstWhere((f) => f.name == dialog).modal,
          isNotNull,
          reason:
              '„$dialog“ ist ein modaler Dialog und muss als solcher deklariert sein.',
        );
      }
    });
  });

  group('AK2 Der Prüfer läuft über die echte App', () {
    // Ausnahmen der Liste, die in diesem Lauf gesehen wurden; der letzte
    // Test prüft, dass jede Ausnahme irgendwo auftritt.
    final geseheneAusnahmen = <String>{};

    for (final fall in screenFaelle()) {
      testWidgets(
        '${fall.name} wird in beiden Querformat-Prüfgrößen nach Ende aller Animationen geprüft',
        (tester) async {
          // Befunde über alle Prüfgrößen (Schlüssel → Befund) für den Abgleich.
          final ueberAlleGroessen = <String, Befund>{};
          var nachgemessenePaare = 0;

          for (final groesse in pruefgroessen) {
            alsAufloesung(tester, groesse.groesse);
            await fall.oeffnen(tester);

            final befunde = await pruefeScreen(
              tester,
              screen: fall.name,
              modal: fall.modal,
            );
            final wo = '${fall.name} ${groesse.name}';

            expect(
              tester.hasRunningAnimations,
              isFalse,
              reason:
                  'Der Prüfer prüft erst nach Ende aller Animationen ($wo).',
            );
            final arten = befunde.map((b) => b.art).toSet();
            expect(
              arten.difference(allowedArten),
              isEmpty,
              reason:
                  'Der Prüfer meldet nur Befunde zu seinen fünf Kriterien ($wo).',
            );
            expect(
              befunde.where(
                (b) => b.art == 'fehlerstil' || b.art == 'ohneMaterial',
              ),
              isEmpty,
              reason:
                  'Fehlerstil-Befunde darf es auf keinem Screen geben (Kriterium 1, $wo).',
            );

            // Stabile Namen: kein Flutter-interner Key im Befund, und ein
            // zweiter Lauf über denselben Screen meldet dieselben Schlüssel.
            expect(
              befunde
                  .where((b) => _instabil(b.schluessel))
                  .map((b) => b.schluessel),
              isEmpty,
              reason:
                  'Befund-Schlüssel hängen an einem Flutter-internen Key – die '
                  'Befund-Liste ließe sich nicht abgleichen ($wo).',
            );
            final nochmal = await pruefeScreen(
              tester,
              screen: fall.name,
              modal: fall.modal,
            );
            expect(
              nochmal.map((b) => b.schluessel).toList(),
              befunde.map((b) => b.schluessel).toList(),
              reason:
                  'Zweiter Lauf über denselben Screen meldet andere Befunde ($wo).',
            );

            // Unabhängige Gegenprobe an denselben Texten.
            final texte = sammleTexte(tester);
            final unterstrichen = texte
                .where((t) => t.unterstreichungen().isNotEmpty)
                .toList();
            expect(
              unterstrichen.map((t) => t.kurz),
              isEmpty,
              reason: 'Ein Text trägt eine Unterstreichung ($wo).',
            );
            final abgeschnitten = texte.where((t) => t.abgeschnitten).toList();
            if (abgeschnitten.isNotEmpty) {
              expect(
                befunde.where((b) => b.art == 'abgeschnitten'),
                isNotEmpty,
                reason:
                    'Die Gegenprobe sieht abgeschnittene Texte '
                    '(${abgeschnitten.map((t) => t.kurz).join(', ')}), der Prüfer meldet nichts ($wo).',
              );
            }
            final wortumbruch = texte.where((t) => t.brichtImWortUm()).toList();
            if (wortumbruch.isNotEmpty) {
              expect(
                befunde.where((b) => b.art == 'wortumbruch'),
                isNotEmpty,
                reason:
                    'Die Gegenprobe sieht Wortumbrüche mitten im Wort '
                    '(${wortumbruch.map((t) => t.kurz).join(', ')}), der Prüfer meldet nichts ($wo).',
              );
            }

            // Unabhängige Nachmessung der gemeldeten Paare (App-Key ↔ App-Key).
            nachgemessenePaare += _messePaareNach(tester, befunde, wo);

            for (final b in befunde) {
              ueberAlleGroessen[b.schluessel] = b;
            }
          }

          // Die Fehler aus dem Issue sieht der Prüfer auf dem genannten Screen.
          final erwartet =
              fehlerAusDemIssue[fall.name] ?? const <(String, List<String>)>[];
          for (final (art, teile) in erwartet) {
            final treffer = ueberAlleGroessen.values.where(
              (b) => b.art == art && teile.every(b.text.contains),
            );
            final genannt = teile.join(' und ');
            expect(
              treffer,
              isNotEmpty,
              reason:
                  '„${fall.name}“: Der Prüfer meldet keinen „$art“-Befund zu '
                  '„$genannt“ – der Fehler aus dem Issue bleibt unsichtbar.',
            );
          }
          // Fehler 5 („Gesicht: Rundes G…“) ist seit AP6 behoben: Jede
          // Auswahl steht als eigener Chip da, nichts auf der Erstellung wird
          // abgeschnitten – in keiner der Prüfgrößen.
          if (fall.name == 'start_erstellung') {
            final abgeschnitten = ueberAlleGroessen.values
                .where((b) => b.art == 'abgeschnitten')
                .toList();
            expect(
              abgeschnitten,
              isEmpty,
              reason:
                  '„${fall.name}“: Der Prüfer meldet abgeschnittene Texte, '
                  'obwohl seit AP6 jede Auswahl vollständig lesbar ist '
                  '(Kriterium 9): ${abgeschnitten.map((b) => b.schluessel).join(', ')}',
            );
          }
          // Fehler 8 („Sparabenteuer“ 4 dp über der Kosmo-Blase, Bank) ist
          // seit AP8 behoben: Kopfzeile, Szene, Startkarte und Kosmo-Leiste
          // liegen mindestens 12 dp auseinander – der Prüfer meldet auf der
          // Bank keinen Abstand mehr, in keiner der Prüfgrößen.
          if (fall.name == 'ort_bank') {
            // Die bewusste Ausnahme „Kosmo-Figur und Sprechblase sind eine
            // Einheit“ (4 dp) gilt überall und ist hier kein Blöcke-Abstand.
            final abstaende = ueberAlleGroessen.values
                .where(
                  (b) =>
                      b.art == 'abstand' &&
                      !ausnahmen.containsKey(b.schluessel),
                )
                .toList();
            expect(
              abstaende,
              isEmpty,
              reason:
                  '„${fall.name}“: Der Prüfer meldet Abstände unter 12 dp, '
                  'obwohl seit AP8 mindestens 12 dp zwischen den Blöcken der '
                  'Bank liegen (Kriterium 5): '
                  '${abstaende.map((b) => b.schluessel).join(', ')}',
            );
          }
          // Hat der Screen Paare aus zwei App-Keys, muss die Nachmessung sie
          // auch erwischt haben (sonst prüft sie ins Leere).
          if (ueberAlleGroessen.values.any(_istAppKeyPaar)) {
            expect(
              nachgemessenePaare,
              greaterThan(0),
              reason:
                  '„${fall.name}“: Kein gemeldetes Paar aus App-Keys konnte '
                  'nachgemessen werden.',
            );
          }

          // Abgleich mit der Befund-Liste: nichts Neues, nichts Veraltetes.
          final abgleich = gleicheBefundeAb(
            screen: fall.name,
            gefunden: ueberAlleGroessen.values.toList(),
            bekannt: bekannteBefunde[fall.name] ?? const {},
            ausnahmen: ausnahmen,
          );
          geseheneAusnahmen.addAll(abgleich.geseheneAusnahmen);
          expect(
            abgleich.neu,
            isEmpty,
            reason:
                '„${fall.name}“: Befunde, die in keiner Liste stehen – neuer '
                'Fehler (beheben oder dokumentieren):\n'
                '${befundeAlsQuelltext(abgleich.neu)}',
          );
          expect(
            abgleich.veraltet,
            isEmpty,
            reason:
                '„${fall.name}“: Diese Einträge treten nicht mehr auf – die '
                'Liste darf nur schrumpfen, bitte entfernen: '
                '${abgleich.veraltet.join(', ')}',
          );
        },
      );
    }

    testWidgets(
      'Jede Ausnahme der Befund-Liste tritt auf mindestens einem Screen auf',
      (tester) async {
        if (geseheneAusnahmen.isEmpty) {
          // Gefilterter Lauf, der nichts sammeln konnte: einmal über alles.
          for (final fall in screenFaelle()) {
            for (final groesse in pruefgroessen) {
              alsAufloesung(tester, groesse.groesse);
              await fall.oeffnen(tester);
              for (final b in await pruefeScreen(
                tester,
                screen: fall.name,
                modal: fall.modal,
              )) {
                if (ausnahmen.containsKey(b.schluessel)) {
                  geseheneAusnahmen.add(b.schluessel);
                }
              }
            }
          }
        }
        final tote = ausnahmen.keys.where(
          (k) => !geseheneAusnahmen.contains(k),
        );
        expect(
          tote,
          isEmpty,
          reason:
              'Ausnahme ohne Vorkommen – eine Ausnahme, die nichts beschreibt, '
              'verdeckt künftige Befunde desselben Schlüssels: ${tote.join(', ')}',
        );
      },
    );
  });

  group('AK2 Gegenprobe: Die Befund-Liste versteckt nichts', () {
    test(
      'Fehlerstil und fehlender Material-Vorfahre stehen in keiner Liste',
      () {
        final alle = [
          ...ausnahmen.keys,
          for (final screen in bekannteBefunde.values) ...screen.keys,
        ];
        final verboten = alle.where(
          (k) => k.startsWith('fehlerstil:') || k.startsWith('ohneMaterial:'),
        );
        expect(
          verboten,
          isEmpty,
          reason:
              'Kriterium 1 gilt ohne Ausnahme – diese Einträge müssen weg: '
              '${verboten.join(', ')}',
        );
      },
    );

    test('Jeder Eintrag ist dokumentiert: Ausnahmen mit Grund, offene Befunde mit Grund und Paket', () {
      for (final e in ausnahmen.entries) {
        expect(
          e.value.trim(),
          isNotEmpty,
          reason: 'Die Ausnahme „${e.key}“ hat keinen Grund.',
        );
      }
      for (final screen in bekannteBefunde.entries) {
        for (final e in screen.value.entries) {
          final grund = e.value.trim();
          expect(
            grund,
            isNotEmpty,
            reason: '„${screen.key}“: „${e.key}“ hat keinen Grund.',
          );
          expect(
            grund.contains('Ausnahme') || RegExp(r'AP\d+').hasMatch(grund),
            isTrue,
            reason:
                '„${screen.key}“: „${e.key}“ nennt weder eine bewusste '
                'Ausnahme (Kriterium 4/5) noch das Paket, das den Fehler '
                'behebt – der Eintrag bliebe für immer stehen.',
          );
        }
      }
    });

    test('Die Befund-Liste nennt nur Screens der Prüfung', () {
      final namen = screenFaelle().map((f) => f.name).toSet();
      final fremd = bekannteBefunde.keys.where((s) => !namen.contains(s));
      expect(
        fremd,
        isEmpty,
        reason:
            'Ein umbenannter Screen muss aus der Liste entfernt werden: '
            '${fremd.join(', ')}',
      );
    });

    test('Der Abgleich macht einen neuen Befund rot', () {
      final abgleich = gleicheBefundeAb(
        screen: 'probe',
        gefunden: const [Befund('wortumbruch', 'Text("Einkaufsladen")')],
        bekannt: const {'abstand: Knopf(a) ↔ Knopf(b)': 'AP9: 8 dp'},
        ausnahmen: const {},
      );
      expect(abgleich.neu.map((b) => b.schluessel), [
        'wortumbruch: Text("Einkaufsladen")',
      ]);
      expect(
        abgleich.ok,
        isFalse,
        reason: 'Ein Befund außerhalb der Liste ist ein neuer Fehler.',
      );
    });

    test('Der Abgleich macht einen veralteten Eintrag rot', () {
      final abgleich = gleicheBefundeAb(
        screen: 'probe',
        gefunden: const [],
        bekannt: const {'abstand: Knopf(a) ↔ Knopf(b)': 'AP9: 8 dp'},
        ausnahmen: const {},
      );
      expect(abgleich.veraltet, ['abstand: Knopf(a) ↔ Knopf(b)']);
      expect(
        abgleich.ok,
        isFalse,
        reason: 'Die Liste darf nur schrumpfen – bitte entfernen.',
      );
    });

    test('Fehlerstil und fehlender Material-Vorfahre sind rot, auch als Listeneintrag', () {
      for (final art in const ['fehlerstil', 'ohneMaterial']) {
        final abgleich = gleicheBefundeAb(
          screen: 'probe',
          gefunden: [Befund(art, 'Text("Level 1")')],
          bekannt: {'$art: Text("Level 1")': 'versucht, sich zu verstecken'},
          ausnahmen: {'$art: Text("Level 1")': 'versucht, sich zu verstecken'},
        );
        expect(
          abgleich.neu.map((b) => b.schluessel),
          ['$art: Text("Level 1")'],
          reason:
              '„$art“ ist nie erlaubt – auch nicht per Liste oder Ausnahme.',
        );
        expect(abgleich.ok, isFalse);
      }
    });

    test(
      'Ein gelisteter Befund und eine gesehene Ausnahme sind in Ordnung',
      () {
        final abgleich = gleicheBefundeAb(
          screen: 'probe',
          gefunden: const [
            Befund('abstand', 'Knopf(a) ↔ Knopf(b)'),
            Befund('abstand', 'Bild(kosmo.png) ↔ Knopf(companion_sprechblase)'),
          ],
          bekannt: const {'abstand: Knopf(a) ↔ Knopf(b)': 'AP9: 8 dp'},
          ausnahmen: const {
            'abstand: Bild(kosmo.png) ↔ Knopf(companion_sprechblase)':
                'Kosmo-Leiste ist ein Block',
          },
        );
        expect(abgleich.ok, isTrue);
        expect(abgleich.geseheneAusnahmen, {
          'abstand: Bild(kosmo.png) ↔ Knopf(companion_sprechblase)',
        });
      },
    );
  });

  group('AK2 Gegenproben am künstlichen Screen', () {
    /// Baut den [screen] und liefert die Befunde samt Meldung ([Befund.detail]).
    Future<List<Befund>> pruefeBefunde(
      WidgetTester tester,
      Widget screen, {
      Finder? modal,
    }) async {
      alsAufloesung(tester, pruefgroessen.first.groesse);
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      return pruefeScreen(tester, screen: 'probe', modal: modal);
    }

    Future<List<String>> pruefe(
      WidgetTester tester,
      Widget screen, {
      Finder? modal,
    }) async {
      final befunde = await pruefeBefunde(tester, screen, modal: modal);
      return befunde.map((b) => b.schluessel).toList();
    }

    Widget textOhneMaterial(
      String inhalt, {
      double breite = 300,
      int? maxLines,
      bool ellipsis = false,
    }) => Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: breite,
        child: Text(
          inhalt,
          maxLines: maxLines,
          overflow: maxLines == null && !ellipsis
              ? null
              : TextOverflow.ellipsis,
        ),
      ),
    );

    testWidgets(
      'Fehlerstil: Text ohne Material wird gemeldet, unter Scaffold nicht',
      (tester) async {
        final ohne = await pruefe(tester, textOhneMaterial('Level 1'));
        expect(
          ohne.where((b) => b.startsWith('fehlerstil')),
          isNotEmpty,
          reason: 'Fallback-Unterstreichung.',
        );
        expect(
          ohne.where((b) => b.startsWith('ohneMaterial')),
          isNotEmpty,
          reason: 'Kein Material-Vorfahre.',
        );
        final mit = await pruefe(
          tester,
          Scaffold(body: textOhneMaterial('Level 1')),
        );
        expect(
          mit.where(
            (b) => b.startsWith('fehlerstil') || b.startsWith('ohneMaterial'),
          ),
          isEmpty,
        );
      },
    );

    testWidgets(
      'Wortumbruch mitten im Wort wird gemeldet, an der Wortgrenze nicht',
      (tester) async {
        final imWort = await pruefe(
          tester,
          Scaffold(body: textOhneMaterial('Einkaufsladen', breite: 60)),
        );
        expect(imWort.where((b) => b.startsWith('wortumbruch')), isNotEmpty);
        final anGrenze = await pruefe(
          tester,
          Scaffold(body: textOhneMaterial('Hallo Welt', breite: 100)),
        );
        expect(anGrenze.where((b) => b.startsWith('wortumbruch')), isEmpty);
      },
    );

    testWidgets('Abgeschnittener Text (Ellipse) wird gemeldet', (tester) async {
      final befunde = await pruefe(
        tester,
        Scaffold(
          body: textOhneMaterial(
            'Ein sehr langer Text',
            breite: 100,
            maxLines: 1,
          ),
        ),
      );
      expect(befunde.where((b) => b.startsWith('abgeschnitten')), isNotEmpty);
    });

    testWidgets(
      'Ein abgeschnittener Text ohne maxLines: Die Meldung nennt die Breite, nicht eine Zeilengrenze',
      (tester) async {
        // Wie bis AP6 das Anzeige-Feld „Gesicht: Rundes G…“ in der
        // Charakter-Erstellung: ellipsis ohne maxLines – die Zeile ist breiter
        // als die Box. Die Meldung darf kein maxLines erfinden („überschreitet
        // maxLines (null)“), sonst sucht die Entwicklung am falschen Widget.
        final ohne = await pruefeBefunde(
          tester,
          Scaffold(
            body: textOhneMaterial(
              'Ein sehr langer Text',
              breite: 100,
              ellipsis: true,
            ),
          ),
        );
        final befund = ohne.where((b) => b.art == 'abgeschnitten').single;
        expect(
          befund.detail.contains('maxLines ('),
          isFalse,
          reason:
              'Der Text hat kein maxLines – die Meldung „${befund.detail}“ '
              'erfindet eine Zeilengrenze.',
        );
        expect(
          befund.detail.contains('null'),
          isFalse,
          reason:
              '„null“ ist keine Ursache, die die Entwicklung suchen '
              'kann: „${befund.detail}“.',
        );
        expect(
          befund.detail.trim(),
          isNotEmpty,
          reason: 'Die Meldung nennt die Ursache des Abschneidens.',
        );

        // Mit maxLines bleibt die Meldung ebenfalls eine Ursache (nicht leer).
        final mit = await pruefeBefunde(
          tester,
          Scaffold(
            body: textOhneMaterial(
              'Ein sehr langer Text',
              breite: 100,
              maxLines: 1,
            ),
          ),
        );
        final mitBefund = mit.where((b) => b.art == 'abgeschnitten').single;
        expect(
          mitBefund.detail.trim(),
          isNotEmpty,
          reason: 'Auch mit maxLines nennt die Meldung die Ursache.',
        );
      },
    );

    testWidgets('Überlappung zweier Texte wird gemeldet, nebeneinander nicht', (
      tester,
    ) async {
      final uebereinander = await pruefe(
        tester,
        const Scaffold(
          body: Stack(
            children: [
              Positioned(left: 10, top: 10, child: Text('Links')),
              Positioned(left: 40, top: 10, child: Text('Rechts')),
            ],
          ),
        ),
      );
      expect(
        uebereinander.where((b) => b.startsWith('ueberlappung')),
        isNotEmpty,
      );
      final nebeneinander = await pruefe(
        tester,
        const Scaffold(
          body: Stack(
            children: [
              Positioned(left: 10, top: 10, child: Text('Links')),
              Positioned(left: 400, top: 10, child: Text('Rechts')),
            ],
          ),
        ),
      );
      expect(nebeneinander.where((b) => b.startsWith('ueberlappung')), isEmpty);
    });

    testWidgets('Abstand: 5 dp zwischen Karten werden gemeldet, 12 dp nicht', (
      tester,
    ) async {
      Widget stand(double abstand) => Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 100,
            child: Column(
              children: [
                Container(width: 100, height: 40, color: Colors.white),
                SizedBox(height: abstand),
                Container(
                  key: const Key('zwei'),
                  width: 100,
                  height: 40,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      );
      final knapp = await pruefe(tester, stand(5));
      expect(
        knapp.where((b) => b.startsWith('abstand')),
        isNotEmpty,
        reason: '5 dp < 12 dp.',
      );
      final ok = await pruefe(tester, stand(12));
      expect(
        ok,
        isEmpty,
        reason: '12 dp Abstand, sonst nichts zu beanstanden.',
      );
    });

    testWidgets('Der Prüfer wartet, bis eine endliche Animation beendet ist', (
      tester,
    ) async {
      alsAufloesung(tester, pruefgroessen.first.groesse);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 300),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeInCubic,
                  builder: (context, wert, kind) =>
                      Positioned(top: wert, left: 10, child: kind!),
                  child: const Text('Fliegt'),
                ),
                const Positioned(left: 10, top: 500, child: Text('Karte')),
              ],
            ),
          ),
        ),
      );
      // Erster Frame: Der Flug hat gerade begonnen.
      await tester.pump();
      expect(
        tester.hasRunningAnimations,
        isTrue,
        reason: 'Die Animation läuft noch.',
      );

      final befunde = await pruefeScreen(tester, screen: 'probe');

      expect(
        tester.hasRunningAnimations,
        isFalse,
        reason: 'Nach der Prüfung ist die Animation beendet.',
      );
      expect(
        tester.getTopLeft(find.text('Fliegt')).dy,
        closeTo(300, 0.5),
        reason: 'Geprüft wird die Endposition (so wird auch der Raketen-Flug erfasst).',
      );
      expect(befunde, isEmpty);
    });

    testWidgets(
      'Dialog über dem Abdunkler wird getrennt vom Screen darunter geprüft',
      (tester) async {
        final befunde = await pruefe(
          tester,
          const Scaffold(
            body: Stack(
              children: [
                Positioned(left: 10, top: 10, child: Text('Darunter')),
                Positioned.fill(
                  key: Key('modal'),
                  child: ColoredBox(
                    color: Colors.black54,
                    child: Center(
                      child: SizedBox(
                        width: 200,
                        height: 100,
                        child: ColoredBox(
                          color: Colors.white,
                          child: Center(child: Text('Dialog')),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          modal: find.byKey(const Key('modal')),
        );
        expect(
          befunde,
          isEmpty,
          reason: 'Overlay und Screen darunter werden paarweise, nicht kreuzweise geprüft.',
        );
      },
    );

    testWidgets(
      'InkWell und Fläche einer Karte sind ein Element: 5 dp sind ein Befund, nicht vier',
      (tester) async {
        Widget karte(String name) => Material(
          key: Key(name),
          color: Colors.white,
          child: InkWell(
            onTap: () {},
            child: Container(width: 100, height: 40, color: Colors.white),
          ),
        );
        final befunde = await pruefe(
          tester,
          Scaffold(
            body: Column(
              children: [
                karte('eins'),
                const SizedBox(height: 5),
                karte('zwei'),
              ],
            ),
          ),
        );
        expect(
          befunde,
          ['abstand: Knopf(eins) ↔ Knopf(zwei)'],
          reason:
              'Fläche und InkWell derselben Karte sind ein Block; 5 dp bleiben '
              'genau ein Befund (sonst vier Paare für denselben Fehler).',
        );
      },
    );

    testWidgets(
      'Gestapelter Inhalt eines Bausteins (gleicher Key) ist keine Überlappung',
      (tester) async {
        final befunde = await pruefe(
          tester,
          Scaffold(
            body: Center(
              child: SizedBox(
                key: const Key('balken'),
                width: 110,
                height: 12,
                child: Stack(
                  children: [
                    Container(color: Colors.grey),
                    FractionallySizedBox(
                      widthFactor: 0.2,
                      child: Container(color: Colors.blue),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(
          befunde,
          isEmpty,
          reason:
              'Hintergrund und Füllung tragen denselben Key – bewusst '
              'gestapelter Inhalt innerhalb eines Bausteins (Ausnahme Kriterium 4).',
        );
      },
    );

    testWidgets(
      'Knöpfe heißen nach ihrem App-Key, nicht nach Flutters internem Key',
      (tester) async {
        final befunde = await pruefe(
          tester,
          Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 10,
                  top: 10,
                  child: Material(
                    key: const Key('karte'),
                    color: Colors.white,
                    child: InkWell(
                      onTap: () {},
                      child: const SizedBox(width: 100, height: 40),
                    ),
                  ),
                ),
                const Positioned(left: 50, top: 20, child: Text('Darüber')),
              ],
            ),
          ),
        );
        expect(
          befunde.where((b) => b.startsWith('ueberlappung')),
          ['ueberlappung: Knopf(karte) ↔ Text("Darüber")'],
          reason:
              'Der Befund nennt den Key der App – nur so ist er in der '
              'Befund-Liste wiedererkennbar.',
        );
        expect(
          befunde.where(_instabil),
          isEmpty,
          reason: 'Kein Flutter-interner Key im Befund.',
        );
      },
    );

    testWidgets(
      'Leerraum am Zeilenende ist kein Abschneiden, ein Wort über der Box schon',
      (tester) async {
        // Breite, in die „Hallo“ passt, „Hallo Welt“ aber nicht: Die erste
        // Zeile endet mit dem Leerzeichen, das über die Box hinausragt.
        const stil = TextStyle(fontSize: 20, fontFamily: 'Poppins');
        final messer = TextPainter(
          text: const TextSpan(text: 'Hallo', style: stil),
          textDirection: TextDirection.ltr,
        )..layout();
        Widget text(String inhalt, double breite, {bool umbrechen = true}) =>
            Scaffold(
              body: DefaultTextStyle(
                style: stil,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: breite,
                    child: Text(inhalt, softWrap: umbrechen),
                  ),
                ),
              ),
            );

        final leerraum = await pruefe(
          tester,
          text('Hallo Welt', messer.width + 1),
        );
        expect(
          leerraum.where((b) => b.startsWith('abgeschnitten')),
          isEmpty,
          reason:
              'Das Leerzeichen am Zeilenende ragt über die Box – das Wort '
              '„Hallo“ selbst ist vollständig sichtbar.',
        );
        expect(
          leerraum.where((b) => b.startsWith('wortumbruch')),
          isEmpty,
          reason: 'Der Umbruch liegt hinter dem Leerzeichen.',
        );

        final wort = await pruefe(
          tester,
          text('Hallo', messer.width - 2, umbrechen: false),
        );
        expect(
          wort.where((b) => b.startsWith('abgeschnitten')),
          isNotEmpty,
          reason:
              'Das Wort ist breiter als seine Box und wird abgeschnitten '
              '(Kriterium 3: kein sichtbarer Text wird abgeschnitten).',
        );
      },
    );
  });
}

/// Flutter-interne Bestandteile, die einen Befund-Schlüssel von Lauf zu Lauf
/// verändern oder keinen Namen der App nennen.
bool _instabil(String schluessel) =>
    schluessel.contains('GlobalKey') ||
    schluessel.contains('ValueKey') ||
    schluessel.contains('UniqueKey') ||
    schluessel.contains('[') ||
    schluessel.contains(']');

/// Namen der Form `Knopf(<App-Key>)` oder `Block(<App-Key>)`.
final _appKey = RegExp(r'^(?:Knopf|Block)\(([a-z][a-z0-9_]*)\)$');

/// Ein Abstands- oder Überlappungs-Befund, dessen beide Seiten App-Keys sind.
bool _istAppKeyPaar(Befund b) {
  if (b.art != 'abstand' && b.art != 'ueberlappung') return false;
  final teile = b.text.split(' ↔ ');
  return teile.length == 2 &&
      _appKey.hasMatch(teile[0]) &&
      _appKey.hasMatch(teile[1]);
}

/// Misst jeden gemeldeten Abstand und jede gemeldete Überlappung zwischen
/// zwei App-Keys unabhängig nach: an den Rechtecken der getaggten Widgets
/// selbst (`tester.getRect`). Stimmt die Messung nicht, war der Befund ein
/// falscher Alarm. Liefert die Zahl der nachgemessenen Paare.
int _messePaareNach(WidgetTester tester, List<Befund> befunde, String wo) {
  var nachgemessen = 0;
  for (final b in befunde) {
    if (b.art != 'abstand' && b.art != 'ueberlappung') continue;
    final teile = b.text.split(' ↔ ');
    if (teile.length != 2) continue;
    final links = _appKey.firstMatch(teile[0]);
    final rechts = _appKey.firstMatch(teile[1]);
    if (links == null || rechts == null) continue;
    final finderLinks = find.byKey(Key(links.group(1)!));
    final finderRechts = find.byKey(Key(rechts.group(1)!));
    if (finderLinks.evaluate().length != 1 ||
        finderRechts.evaluate().length != 1) {
      continue;
    }
    final a = tester.getRect(finderLinks);
    final c = tester.getRect(finderRechts);
    nachgemessen++;
    if (b.art == 'ueberlappung') {
      final schnitt = a.intersect(c);
      expect(
        schnitt.width > 0.5 && schnitt.height > 0.5,
        isTrue,
        reason:
            'Falscher Alarm des Prüfers ($wo): „${b.text}“ überlappt nicht '
            '($a und $c).',
      );
    } else {
      final abstand = _abstandZwischen(a, c);
      expect(
        abstand,
        lessThan(mindestAbstand),
        reason:
            'Falscher Alarm des Prüfers ($wo): „${b.text}“ hat '
            '$abstand dp Abstand (Prüfer: ${b.detail}).',
      );
    }
  }
  return nachgemessen;
}

/// Abstand zweier Rechtecke: nur horizontal versetzt → dx, nur vertikal →
/// dy, diagonal → Ecken-Abstand.
double _abstandZwischen(Rect a, Rect b) {
  final dx = math.max(b.left - a.right, a.left - b.right);
  final dy = math.max(b.top - a.bottom, a.top - b.bottom);
  if (dx >= 0 && dy >= 0) return math.sqrt(dx * dx + dy * dy);
  return math.max(dx, dy);
}
