import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helfer/bekannte_befunde.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/screen_pruefer.dart';

/// Entwicklungstest des gemeinsamen Screen-Prüfers (UI-Überholung 2, Teil 2 –
/// AP1a/AP1b, erweitert in AP9).
///
/// Zwei Nachweise:
///
/// 1. **Rohnachweis (AP1a):** Ein künstlicher Screen mit jedem der fünf
///    Fehler muss genau diesen melden, ein sauberer Screen gar nichts. Dazu
///    die Feinschliffe aus AP1b: stabile Namen ohne Flutter-interne Keys,
///    gleichnamige Flächen als ein Element, Leerraum am Zeilenende ist kein
///    Abschneiden, und der Abgleich mit der Befund-Liste selbst. Seit AP9
///    auch: ein ausschneidender Vorfahre, der ein Stück Text verdeckt, ist
///    „abgeschnitten“.
/// 2. **Lauf über alle echten Screens (AP1b/AP9):** Jeder Screen wird in
///    allen Prüfgrößen (beide im Querformat – die App läuft fest im
///    Querformat, Issue „Spielstand sicher speichern, …“, AP7) über den
///    echten Ablauf geöffnet und geprüft –
///    seit AP9 auch in seinen Zwischenständen (langes HUD, „angezogen“ in
///    der Garderobe, leerer und voller Geldsack, Sparziel-Feier, Regal-Fächer,
///    Wechselgeld, Fortschritt und Kosmos Tipps); die Befunde werden gegen
///    `bekannte_befunde.dart` abgeglichen – die Liste darf nur schrumpfen
///    und ist seit AP9 leer. Ein neuer Befund ist rot, Fehlerstil nie
///    erlaubt.
void main() {
  group('Prüfer erkennt', () {
    testWidgets('Fehlerstil: Text ohne Material-Vorfahre', (tester) async {
      final befunde = await _pruefe(tester, _ohneMaterial('Level 1'));
      expect(
        befunde.where((b) => b.startsWith('ohneMaterial')),
        isNotEmpty,
        reason: 'Kein Material-Vorfahre.',
      );
      expect(
        befunde.where((b) => b.startsWith('fehlerstil')),
        isNotEmpty,
        reason: 'Fallback-Unterstreichung (gelb, doppelt).',
      );
    });

    testWidgets('Fehlerstil nicht: Text unter Scaffold', (tester) async {
      final befunde = await _pruefe(tester, _mitMaterial('Level 1'));
      expect(
        befunde.where(
          (b) => b.startsWith('fehlerstil') || b.startsWith('ohneMaterial'),
        ),
        isEmpty,
        reason: 'Scaffold liefert den Material-Vorfahren.',
      );
    });

    testWidgets('Wortumbruch mitten im Wort', (tester) async {
      final befunde = await _pruefe(
        tester,
        _mitMaterial('Einkaufsladen', breite: 60),
      );
      expect(
        befunde.where((b) => b.startsWith('wortumbruch')),
        isNotEmpty,
        reason: '60 dp reichen für das Wort nicht – Flutter bricht im Wort.',
      );
    });

    testWidgets('Wortumbruch an Wortgrenze nicht', (tester) async {
      final befunde = await _pruefe(
        tester,
        _mitMaterial('Hallo Welt', breite: 100),
      );
      expect(
        befunde.where((b) => b.startsWith('wortumbruch')),
        isEmpty,
        reason: 'Umbruch nach dem Leerzeichen.',
      );
    });

    testWidgets('Abgeschnitten: Ellipse bei maxLines', (tester) async {
      final befunde = await _pruefeBefunde(
        tester,
        _mitMaterial('Ein sehr langer Text', breite: 100, maxLines: 1),
      );
      final abgeschnitten = befunde.where((b) => b.art == 'abgeschnitten');
      expect(
        abgeschnitten,
        isNotEmpty,
        reason: 'Text passt nicht in eine Zeile von 100 dp.',
      );
      expect(
        abgeschnitten.single.detail,
        'überschreitet maxLines (1)',
        reason: 'Mit maxLines nennt die Meldung die Zeilengrenze.',
      );
    });

    testWidgets('Abgeschnitten: Ellipse ohne maxLines nennt die Breite (AP1c)',
        (tester) async {
      // Wie das Anzeige-Feld „Gesicht: …“ in der Charakter-Erstellung: kein
      // maxLines, aber ellipsis – die Zeile ist breiter als die Box.
      final befunde = await _pruefeBefunde(
        tester,
        _mitMaterial('Ein sehr langer Text', breite: 100, ellipsis: true),
      );
      final abgeschnitten = befunde.where((b) => b.art == 'abgeschnitten');
      expect(
        abgeschnitten,
        hasLength(1),
        reason: 'Ohne maxLines wird der Text am Boxrand mit Ellipse '
            'abgekürzt – abgeschnitten.',
      );
      expect(
        abgeschnitten.single.detail,
        contains('mit Ellipse abgekürzt (kein maxLines gesetzt)'),
        reason: 'Die Meldung nennt die Breite als Ursache, nicht ein '
            'maxLines, das es nicht gibt (vorher irreführend: „überschreitet '
            'maxLines (null)“).',
      );
    });

    testWidgets('Überlappung zweier Texte', (tester) async {
      final befunde = await _pruefe(
        tester,
        Scaffold(
          body: Stack(
            children: [
              const Positioned(left: 10, top: 10, child: Text('Links')),
              const Positioned(left: 40, top: 10, child: Text('Rechts')),
            ],
          ),
        ),
      );
      expect(
        befunde.where((b) => b.startsWith('ueberlappung')),
        isNotEmpty,
        reason: 'Die beiden Texte liegen übereinander.',
      );
    });

    testWidgets('Abstand: zwei Karten 5 dp', (tester) async {
      final befunde = await _pruefe(
        tester,
        Scaffold(
          body: Column(
            children: [
              Container(width: 100, height: 40, color: Colors.white),
              const SizedBox(height: 5),
              Container(
                key: const Key('zwei'),
                width: 100,
                height: 40,
                color: Colors.white,
              ),
            ],
          ),
        ),
      );
      expect(
        befunde.where((b) => b.startsWith('abstand')),
        isNotEmpty,
        reason: '5 dp sind weniger als 12 dp.',
      );
    });

    testWidgets('Abstand: 12 dp sind ausreichend, Text in Karte kein Block', (
      tester,
    ) async {
      final befunde = await _pruefe(
        tester,
        Scaffold(
          body: Column(
            children: [
              Container(
                width: 100,
                height: 40,
                color: Colors.white,
                child: const Text('A'),
              ),
              const SizedBox(height: 12),
              Container(
                key: const Key('zwei'),
                width: 100,
                height: 40,
                color: Colors.white,
                child: const Text('B'),
              ),
            ],
          ),
        ),
      );
      expect(befunde, isEmpty, reason: 'Sauber: 12 dp, Texte in ihrer Karte.');
    });

    testWidgets('Dialog über dem Abdunkler überlagert den Screen darunter', (
      tester,
    ) async {
      final befunde = await _pruefe(
        tester,
        Scaffold(
          body: Stack(
            children: [
              const Positioned(left: 10, top: 10, child: Text('Darunter')),
              Positioned.fill(
                key: const Key('modal'),
                child: ColoredBox(
                  color: Colors.black54,
                  child: Center(
                    child: Container(
                      width: 200,
                      height: 100,
                      color: Colors.white,
                      child: const Center(child: Text('Dialog')),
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
        reason: 'Overlay und Screen darunter werden getrennt geprüft.',
      );
    });

    testWidgets('Leerraum am Zeilenende ist kein Abschneiden (AP1b)', (
      tester,
    ) async {
      // Breite, in die „Hallo“ passt, „Hallo Welt“ aber nicht: Die erste
      // Zeile endet mit dem Leerzeichen, das über die Box hinausragt. Der
      // Text misst mit genau dem Stil des Messers (eigenes DefaultTextStyle),
      // damit Messung und Layout dieselben Breiten haben.
      const stil = TextStyle(fontSize: 20, fontFamily: 'Poppins');
      final messer = TextPainter(
        text: const TextSpan(text: 'Hallo', style: stil),
        textDirection: TextDirection.ltr,
      )..layout();
      final breite = messer.width + 1;
      final befunde = await _pruefe(
        tester,
        Scaffold(
          body: DefaultTextStyle(
            style: stil,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: breite,
                child: const Text('Hallo Welt'),
              ),
            ),
          ),
        ),
      );
      expect(
        befunde.where((b) => b.startsWith('abgeschnitten')),
        isEmpty,
        reason:
            'Das Leerzeichen am Zeilenende ragt über die Box – das Wort '
            '„Hallo“ selbst ist vollständig sichtbar (Befund in der '
            'Kosmo-Blase: 2 dp Leerraum).',
      );
      expect(
        befunde.where((b) => b.startsWith('wortumbruch')),
        isEmpty,
        reason: 'Der Umbruch liegt hinter dem Leerzeichen.',
      );
    });

    testWidgets('Abgeschnitten bleibt: Wort ragt über die Box', (tester) async {
      const stil = TextStyle(fontSize: 20, fontFamily: 'Poppins');
      final messer = TextPainter(
        text: const TextSpan(text: 'Hallo', style: stil),
        textDirection: TextDirection.ltr,
      )..layout();
      // Ein Wort, das breiter als die Box ist und nicht umbrechen kann.
      final befunde = await _pruefe(
        tester,
        Scaffold(
          body: DefaultTextStyle(
            style: stil,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: messer.width - 2,
                child: const Text('Hallo', softWrap: false),
              ),
            ),
          ),
        ),
      );
      expect(
        befunde.where((b) => b.startsWith('abgeschnitten')),
        isNotEmpty,
        reason: 'Der Text ist breiter als seine Box und wird nicht umgebrochen.',
      );
    });

    testWidgets('Abgeschnitten: ausschneidender Vorfahre schneidet den Text (AP9)',
        (tester) async {
      // Der Text hat eine 300×40 dp große Box, ein ClipRect zeigt aber nur
      // 40×20 dp – die Box des Texts selbst passt (keine Ellipse), ein Stück
      // fehlt trotzdem. Das sichtbare Rechteck ist kleiner als der Text.
      final befunde = await _pruefeBefunde(
        tester,
        Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: ClipRect(
              child: SizedBox(
                width: 40,
                height: 20,
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: 300,
                  maxWidth: 300,
                  minHeight: 40,
                  maxHeight: 40,
                  child: const Text('Ein langer Text', softWrap: false),
                ),
              ),
            ),
          ),
        ),
      );
      final abgeschnitten = befunde.where((b) => b.art == 'abgeschnitten');
      expect(
        abgeschnitten,
        hasLength(1),
        reason: 'Der Clip zeigt nur 40×20 dp vom 300×40 dp großen Text.',
      );
      expect(
        abgeschnitten.single.detail,
        contains('ausschneidender Vorfahre oder der Bildschirmrand'),
        reason: 'Die Meldung nennt die Ursache (Clip oder Rand), nicht '
            'maxLines oder die Boxbreite.',
      );
    });

    testWidgets('Namen ohne GlobalKey: InkWell heißt nach seiner Karte (AP1b)',
        (tester) async {
      final befunde = await _pruefe(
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
      final paare = befunde.where((b) => b.startsWith('ueberlappung')).toList();
      expect(
        paare,
        contains('ueberlappung: Knopf(karte) ↔ Text("Darüber")'),
        reason: 'Das InkWell trägt den Key der Karte über ihm, nicht den '
            'Flutter-internen GlobalKey der InkFeatures-Ebene.',
      );
      expect(
        befunde.where((b) => b.contains('GlobalKey') || b.contains('_')),
        isEmpty,
        reason: 'Kein Flutter-interner Key und kein Typ-Name im Befund.',
      );
    });

    testWidgets('InkWell und seine Fläche sind ein Element (AP1b)', (
      tester,
    ) async {
      // Zwei Karten mit je InkWell + Fläche, 5 dp auseinander: genau ein
      // Abstands-Befund, nicht vier (Block↔Block, Block↔Knopf, …).
      Widget karte(String name) => Material(
            key: Key(name),
            color: Colors.white,
            child: InkWell(
              onTap: () {},
              child: Container(
                width: 100,
                height: 40,
                color: Colors.white,
              ),
            ),
          );
      final befunde = await _pruefe(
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
        reason: 'Fläche und InkWell derselben Karte sind ein Block; 5 dp '
            'bleiben ein Befund.',
      );
    });

    testWidgets('Gestapelter Inhalt eines Bausteins ist keine Überlappung (AP1b)',
        (tester) async {
      // Füllbalken über Balken-Hintergrund (Stack-Geschwister unter einem
      // Key): ein Element, kein Befund.
      final befunde = await _pruefe(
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
        reason: 'Hintergrund und Füllung tragen denselben Key – gestapelter '
            'Inhalt innerhalb des Bausteins.',
      );
    });
  });

  group('Abgleich mit der Befund-Liste', () {
    const ausnahme = {'abstand: Bild(kosmo.png) ↔ Knopf(companion_sprechblase)': 'Ausnahme'};
    const bekannt = {'abstand: Knopf(a) ↔ Knopf(b)': 'AP9: 8 dp'};

    test('Befund in der Screen-Liste oder in den Ausnahmen ist erlaubt', () {
      final ok = gleicheBefundeAb(
        screen: 'probe',
        gefunden: const [
          Befund('abstand', 'Knopf(a) ↔ Knopf(b)'),
          Befund('abstand', 'Bild(kosmo.png) ↔ Knopf(companion_sprechblase)'),
        ],
        bekannt: bekannt,
        ausnahmen: ausnahme,
      );
      expect(ok.ok, isTrue, reason: 'Beide Befunde stehen in einer Liste.');
      expect(ok.geseheneAusnahmen, hasLength(1));
    });

    test('Ein neuer Befund ist rot', () {
      final abgleich = gleicheBefundeAb(
        screen: 'probe',
        gefunden: const [Befund('wortumbruch', 'Text("Einkaufsladen")')],
        bekannt: bekannt,
        ausnahmen: ausnahme,
      );
      expect(abgleich.neu, hasLength(1), reason: 'Nicht in der Liste.');
    });

    test('Ein Listeneintrag, der nicht mehr auftritt, ist rot', () {
      final abgleich = gleicheBefundeAb(
        screen: 'probe',
        gefunden: const [Befund('abstand', 'Knopf(a) ↔ Knopf(b)')],
        bekannt: bekannt,
        ausnahmen: ausnahme,
      );
      expect(abgleich.veraltet, isEmpty, reason: 'Der Eintrag tritt auf.');
      final ohne = gleicheBefundeAb(
        screen: 'probe',
        gefunden: const [],
        bekannt: bekannt,
        ausnahmen: ausnahme,
      );
      expect(ohne.veraltet, ['abstand: Knopf(a) ↔ Knopf(b)'], reason: 'Bitte entfernen.');
    });

    test('Fehlerstil und fehlender Material-Vorfahre sind nie erlaubt', () {
      final abgleich = gleicheBefundeAb(
        screen: 'probe',
        gefunden: const [Befund('fehlerstil', 'Text("Level 1")')],
        bekannt: const {'fehlerstil: Text("Level 1")': 'versucht, sich zu verstecken'},
        ausnahmen: const {'ohneMaterial: Text("Level 1")': 'versucht, sich zu verstecken'},
      );
      expect(abgleich.neu, hasLength(1), reason: 'Selbst ein Eintrag in der Liste erlaubt keinen Fehlerstil.');
    });
  });

  group('Lauf über alle echten Screens × Prüfgrößen (AP1b)', () {
    // Die Ausnahmen der Liste müssen irgendwo auftreten; die Screen-Tests
    // sammeln sie, der letzte Test prüft sie (bei einem gefilterten Lauf,
    // der nichts sammeln konnte, geht er selbst über alle Screens).
    final geseheneAusnahmen = <String>{};

    for (final fall in screenFaelle()) {
      testWidgets(
        '${fall.name}: Befunde entsprechen der Liste – die Liste darf nur schrumpfen',
        (tester) async {
          final gefunden = await _lauf(tester, fall);
          final abgleich = gleicheBefundeAb(
            screen: fall.name,
            gefunden: gefunden,
            bekannt: bekannteBefunde[fall.name] ?? const {},
            ausnahmen: ausnahmen,
          );
          geseheneAusnahmen.addAll(abgleich.geseheneAusnahmen);
          expect(
            abgleich.neu,
            isEmpty,
            reason: '${fall.name}: Neue Befunde – beheben oder in '
                'test/helfer/bekannte_befunde.dart mit Grund eintragen:\n'
                '${befundeAlsQuelltext(abgleich.neu)}',
          );
          expect(
            abgleich.veraltet,
            isEmpty,
            reason: '${fall.name}: Diese Einträge treten nicht mehr auf – '
                'bitte aus bekannte_befunde.dart entfernen: '
                '${abgleich.veraltet.join(', ')}',
          );
        },
      );
    }

    testWidgets('Jede Ausnahme der Liste tritt auf mindestens einem Screen auf',
        (tester) async {
      if (geseheneAusnahmen.isEmpty) {
        for (final fall in screenFaelle()) {
          for (final b in await _lauf(tester, fall)) {
            if (ausnahmen.containsKey(b.schluessel)) {
              geseheneAusnahmen.add(b.schluessel);
            }
          }
        }
      }
      final tote = ausnahmen.keys.where((k) => !geseheneAusnahmen.contains(k));
      expect(
        tote,
        isEmpty,
        reason: 'Ausnahme ohne Vorkommen – bitte aus bekannte_befunde.dart '
            'entfernen: ${tote.join(', ')}',
      );
    });

    test('Die Screen-Liste nennt nur bekannte Screens', () {
      final namen = screenFaelle().map((f) => f.name).toSet();
      expect(
        bekannteBefunde.keys.where((s) => !namen.contains(s)),
        isEmpty,
        reason: 'Ein umbenannter Screen muss aus der Liste entfernt werden.',
      );
    });
  });
}

/// Öffnet [fall] in allen Prüfgrößen (Querformat) über den echten Ablauf und prüft
/// ihn je Größe nach Ende aller Animationen.
Future<List<Befund>> _lauf(WidgetTester tester, ScreenFall fall) async {
  final gefunden = <Befund>[];
  for (final groesse in pruefgroessen) {
    alsPruefgroesse(tester, groesse);
    await fall.oeffnen(tester);
    gefunden.addAll(
      await pruefeScreen(
        tester,
        screen: '${fall.name} ${groesse.name}',
        modal: fall.modal,
      ),
    );
    expect(
      tester.hasRunningAnimations,
      isFalse,
      reason:
          'Geprüft wird nach Ende aller Animationen (${fall.name}, $groesse).',
    );
  }
  return gefunden;
}

Future<List<Befund>> _pruefeBefunde(
  WidgetTester tester,
  Widget screen, {
  Finder? modal,
}) async {
  alsPruefgroesse(tester, pruefgroessen.first);
  await tester.pumpWidget(MaterialApp(home: screen));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  return pruefeScreen(tester, screen: 'probe', modal: modal);
}

Future<List<String>> _pruefe(
  WidgetTester tester,
  Widget screen, {
  Finder? modal,
}) async {
  final befunde = await _pruefeBefunde(tester, screen, modal: modal);
  return befunde.map((b) => b.schluessel).toList();
}

Widget _ohneMaterial(
  String text, {
  double breite = 300,
  int? maxLines,
  bool ellipsis = false,
}) => Align(
  alignment: Alignment.topLeft,
  child: SizedBox(
    width: breite,
    child: Text(
      text,
      maxLines: maxLines,
      overflow: maxLines == null && !ellipsis ? null : TextOverflow.ellipsis,
    ),
  ),
);

Widget _mitMaterial(
  String text, {
  double breite = 300,
  int? maxLines,
  bool ellipsis = false,
}) => Scaffold(
  body: _ohneMaterial(
    text,
    breite: breite,
    maxLines: maxLines,
    ellipsis: ellipsis,
  ),
);
