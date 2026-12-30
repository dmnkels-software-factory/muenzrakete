import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/services/kosmo_audio_index.g.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/game_drag_item.dart';

/// Tipp auf eine ziehbare Münze zeigt Kosmos Hinweis zum Ziehen (Issue „Münze
/// nur angetippt: keine Hilfe, dass man ziehen muss“, AP1).
///
/// Akzeptanzkriterien des Issues:
/// - **AK1:** Ein Tipp zeigt und spricht den Hinweis; kein Fehler, kein Betrag.
/// - **AK2:** Ziehen funktioniert wie bisher.
/// - **AK3:** Der Hinweis wirkt in allen Spielen mit ziehbaren Münzen.
/// - **AK4:** `KosmoTexte.zieheMuenze` ist zeichengleich mit der Sprachdatei.
///
/// Die Bausteine dafür, einzeln geprüft:
/// - [GameDragItem.beimAntippen] löst nur beim Abheben ohne Bewegung aus, ein
///   Zug bleibt ein Zug, ohne Callback baut das Stück keinen Tipp-Knoten.
/// - [ZiehbaresGeldstueck] reicht den Callback durch und liefert sonst den
///   Kosmo-Hinweis als Standard – so bekommt jedes Spiel mit Münzen den
///   Hinweis, ohne ihn selbst zu setzen.
/// - [Companion] zeigt und spricht einen Zusatz-Hinweis ([KosmoZusatzHinweis])
///   aus dem Spielbereich, wiederholt ihn auf erneuten Tipp, lässt ihn beim
///   nächsten Hinweis des Screens weichen und baut ohne neuen Hinweis nicht
///   nach. Dass nur der Companion des obersten Bildschirms spricht, prüfen
///   die Abnahmetests (dort liegen Spielwelt und Ort unter dem Minispiel).
///
/// Die Abnahmetests (`test/abnahme/muenze_antippen_hinweis_test.dart`) spielen
/// den Weg durch die App: Bank, Münzen sortieren, Einkaufen, Sparabenteuer.

/// Spielfläche mit einem Zieh-Objekt oben und einem Ziel darunter;
/// [beimAntippen] geht an [GameDragItem], [angenommen] sammelt die Übergaben.
class _ZiehSeite extends StatelessWidget {
  const _ZiehSeite({required this.angenommen, this.beimAntippen});

  final List<int> angenommen;
  final VoidCallback? beimAntippen;

  static const stueckKey = Key('stueck');
  static const zielKey = Key('ziel');

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const SizedBox(height: 40),
            Center(
              child: SizedBox(
                width: 120,
                height: 120,
                child: GameDragItem<int>(
                  key: stueckKey,
                  daten: 200,
                  label: '2 Euro ziehen',
                  beimAntippen: beimAntippen,
                  kind: const ColoredBox(
                    color: AppColors.karte,
                    child: SizedBox.expand(),
                  ),
                  zug: const SizedBox(
                    width: 120,
                    height: 120,
                    child: ColoredBox(
                      color: AppColors.gold,
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
            const Spacer(),
            Center(
              child: DragTarget<int>(
                key: zielKey,
                onWillAcceptWithDetails: (details) => true,
                onAcceptWithDetails: (details) => angenommen.add(details.data),
                builder: (context, kandidat, abgelehnt) =>
                    const SizedBox(width: 240, height: 240),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

/// Screen mit veränderbarem Kosmo-Text – wie ein Minispiel, das seinen
/// Hinweis-Zustand neu setzt, ohne dass sich Text oder Ereignis ändern.
class _HinweisScreen extends StatefulWidget {
  const _HinweisScreen({required this.sprache});

  final FakeSpeechService sprache;

  @override
  State<_HinweisScreen> createState() => _HinweisScreenState();
}

class _HinweisScreenState extends State<_HinweisScreen> {
  String _text = KosmoTexte.geldstadtZuordnen;
  int _ereignis = 0;
  int _zug = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text('Zug $_zug', key: const Key('zug_zaehler')),
          Companion(
            text: _text,
            ereignisNr: _ereignis,
            sprache: widget.sprache,
          ),
        ],
      ),
    );
  }

  /// Neuaufbau des Screens ohne neuen Hinweis (z. B. ein richtiger Zug).
  void neuBauen() => setState(() => _zug++);

  /// Ein Fehler des Spiels: neuer Tipp, neue Ereignis-Nummer.
  void fehler(String tipp) =>
      setState(() {
        _ereignis++;
        _text = tipp;
      });

  /// Eine neue Phase: neuer Text, gleiche Ereignis-Nummer.
  void phase(String text) => setState(() => _text = text);
}

void main() {
  final stueck = find.byKey(_ZiehSeite.stueckKey);
  final ziel = find.byKey(_ZiehSeite.zielKey);

  /// Ein Finger wie ein echter: kleiner Schritt über die Erkennungsschwelle,
  /// dann bis nach [nach].
  Future<void> zieheNach(WidgetTester tester, Offset nach) async {
    final finger = await tester.startGesture(tester.getCenter(stueck));
    await finger.moveBy(const Offset(24, 24));
    await finger.moveTo(nach);
    await finger.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Meldet den Zusatz-Kanal vor jedem Test zurück (ein Rest aus einem
  /// früheren Test dürfte ohnehin nicht wirken – hier ist er einfach weg).
  setUp(KosmoZusatzHinweis.instanz.zuruecksetzen);

  group('GameDragItem: Tipp und Zug (AK1, AK2)', () {
    testWidgets(
      'Hebt der Finger ohne Bewegung ab, löst GameDragItem beimAntippen aus und übergibt nichts (AK1)',
      (tester) async {
        final angenommen = <int>[];
        var tipps = 0;
        await tester.pumpWidget(
          _ZiehSeite(angenommen: angenommen, beimAntippen: () => tipps++),
        );

        await tester.tap(stueck);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(tipps, 1, reason: 'AK1: Der Tipp auf das Stück meldet sich.');
        expect(
          angenommen,
          isEmpty,
          reason: 'AK1: Ein Tipp übergibt nichts – nur ein Zug zählt.',
        );
        final detektor = find.descendant(
          of: stueck,
          matching: find.byType(GestureDetector),
        );
        expect(
          detektor,
          findsOneWidget,
          reason: 'AK1: Mit Callback liegt das ruhende Stück in einem '
              'GestureDetector.',
        );
        expect(
          tester.widget<GestureDetector>(detektor),
          isA<GestureDetector>()
              .having(
                (g) => g.behavior,
                'behavior',
                HitTestBehavior.opaque,
              )
              .having((g) => g.onTap, 'onTap', isNotNull),
          reason: 'AK1: Undurchsichtiger Tipp-Knoten – die ganze Fläche trifft.',
        );
      },
    );

    testWidgets(
      'Bewegt sich der Finger über die Schwelle, zieht GameDragItem das Stück und löst beimAntippen nicht aus (AK2)',
      (tester) async {
        final angenommen = <int>[];
        var tipps = 0;
        await tester.pumpWidget(
          _ZiehSeite(angenommen: angenommen, beimAntippen: () => tipps++),
        );

        await zieheNach(tester, tester.getCenter(ziel));

        expect(
          angenommen,
          [200],
          reason: 'AK2: Das Ziehen funktioniert wie bisher.',
        );
        expect(tipps, 0, reason: 'AK2: Ein Zug ist kein Tipp.');
      },
    );

    testWidgets(
      'Ohne beimAntippen baut GameDragItem keinen Tipp-Knoten und zieht wie bisher (AK2)',
      (tester) async {
        final angenommen = <int>[];
        await tester.pumpWidget(_ZiehSeite(angenommen: angenommen));

        expect(
          find.descendant(of: stueck, matching: find.byType(GestureDetector)),
          findsNothing,
          reason: 'AK2: Zieh-Objekte ohne Callback bleiben unverändert.',
        );

        await tester.tap(stueck);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          angenommen,
          isEmpty,
          reason: 'AK2: Ein Tipp auf ein Stück ohne Callback passiert nichts.',
        );

        await zieheNach(tester, tester.getCenter(ziel));
        expect(angenommen, [200], reason: 'AK2: Ziehen wie bisher.');
      },
    );

    testWidgets(
      'Ein Tipp neben der Grafik, aber innerhalb der Mindestfläche, trifft das Stück (AK1)',
      (tester) async {
        final angenommen = <int>[];
        var tipps = 0;
        await tester.pumpWidget(
          _ZiehSeite(angenommen: angenommen, beimAntippen: () => tipps++),
        );

        // Das ruhende Stück füllt 120×120 dp; die Ecke läge außerhalb einer
        // runden Münze, ist aber Teil der Fläche.
        final rect = tester.getRect(stueck);
        await tester.tapAt(rect.topLeft + const Offset(6, 6));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          tipps,
          1,
          reason: 'AK1: Auch ein ungenauer Kinderfinger neben der Münze '
              'bekommt den Hinweis.',
        );
      },
    );
  });

  group('ZiehbaresGeldstueck: Hinweis als Standard (AK3)', () {
    testWidgets(
      'Ohne eigenen Callback meldet ein Tipp auf die Münze Kosmos Hinweis zum Ziehen (AK3)',
      (tester) async {
        final gemeldet = <String>[];
        void merken() =>
            gemeldet.add(KosmoZusatzHinweis.instanz.text ?? '(kein Text)');
        KosmoZusatzHinweis.instanz.addListener(merken);
        addTearDown(() => KosmoZusatzHinweis.instanz.removeListener(merken));

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(
                child: ZiehbaresGeldstueck(cent: 200, padding: EdgeInsets.zero),
              ),
            ),
          ),
        );
        final folgeVorher = KosmoZusatzHinweis.instanz.folge;

        await tester.tap(find.byKey(const Key('geldstueck_200')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          KosmoZusatzHinweis.instanz.text,
          KosmoTexte.zieheMuenze,
          reason: 'AK3: Der Standard des Geldstücks ist Kosmos Hinweis zum '
              'Ziehen – jedes Spiel mit Münzen bekommt ihn.',
        );
        expect(
          KosmoZusatzHinweis.instanz.folge,
          folgeVorher + 1,
          reason: 'AK3: Der Tipp ist eine neue Meldung.',
        );
        expect(gemeldet, [KosmoTexte.zieheMuenze], reason: 'Genau eine.');
      },
    );

    testWidgets(
      'Mit eigenem Callback reicht ZiehbaresGeldstueck ihn durch und überdeckt ihn nicht (AK3)',
      (tester) async {
        var tipps = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: ZiehbaresGeldstueck(
                  cent: 50,
                  padding: EdgeInsets.zero,
                  beimAntippen: () => tipps++,
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('geldstueck_50')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(tipps, 1, reason: 'AK3: Der eigene Callback des Spiels zählt.');
        expect(
          KosmoZusatzHinweis.instanz.text,
          isNull,
          reason: 'AK3: Der Standard meldet sich nicht zusätzlich.',
        );
      },
    );
  });

  group('Companion: Zusatz-Hinweis aus dem Spielbereich (AK1)', () {
    testWidgets(
      'Ein gemeldeter Zusatz-Hinweis erscheint in der Blase und wird gesprochen (AK1)',
      (tester) async {
        final sprache = FakeSpeechService();
        await tester.pumpWidget(
          MaterialApp(home: _HinweisScreen(sprache: sprache)),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.text(KosmoTexte.geldstadtZuordnen),
          findsOneWidget,
          reason: 'Zuerst zeigt Kosmo den Hinweis des Screens.',
        );
        final aufrufeVorher = sprache.aufrufe.length;

        KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.text(KosmoTexte.zieheMuenze),
          findsOneWidget,
          reason: 'AK1: Der Hinweis steht in der Blase.',
        );
        expect(
          find.text(KosmoTexte.geldstadtZuordnen),
          findsNothing,
          reason: 'AK1: Er verdrängt den Hinweis des Screens.',
        );
        expect(
          sprache.aufrufe.skip(aufrufeVorher),
          [KosmoTexte.zieheMuenze],
          reason: 'AK1: Und er wird genau einmal gesprochen.',
        );
      },
    );

    testWidgets(
      'Tippt das Kind erneut, spricht Kosmo denselben Hinweis noch einmal (AK1)',
      (tester) async {
        final sprache = FakeSpeechService();
        await tester.pumpWidget(
          MaterialApp(home: _HinweisScreen(sprache: sprache)),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          sprache.aufrufe.where((t) => t == KosmoTexte.zieheMuenze),
          hasLength(2),
          reason: 'AK1: Wiederholtes Tippen wiederholt den Hinweis.',
        );
      },
    );

    testWidgets(
      'Baut der Screen ohne neuen Hinweis neu auf, bleibt der Zusatz stehen und Kosmo schweigt (AK1)',
      (tester) async {
        final sprache = FakeSpeechService();
        await tester.pumpWidget(
          MaterialApp(home: _HinweisScreen(sprache: sprache)),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final state = tester.state<_HinweisScreenState>(
          find.byType(_HinweisScreen),
        );

        KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final aufrufeVorher = sprache.aufrufe.length;

        state.neuBauen();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.text(KosmoTexte.zieheMuenze),
          findsOneWidget,
          reason: 'AK1: Ein Neuaufbau ohne neuen Hinweis lässt den Zusatz '
              'stehen.',
        );
        expect(
          sprache.aufrufe.length,
          aufrufeVorher,
          reason: 'AK1: Und liest nichts erneut vor – keine erneute Anleitung.',
        );
      },
    );

    testWidgets(
      'Meldet der Screen einen neuen Hinweis, hat er wieder das Wort und der Zusatz weicht (AK1)',
      (tester) async {
        final sprache = FakeSpeechService();
        await tester.pumpWidget(
          MaterialApp(home: _HinweisScreen(sprache: sprache)),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final state = tester.state<_HinweisScreenState>(
          find.byType(_HinweisScreen),
        );

        KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final aufrufeVorher = sprache.aufrufe.length;

        state.fehler(KosmoTexte.geldstadtTippKiste);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.text(KosmoTexte.geldstadtTippKiste),
          findsOneWidget,
          reason: 'AK1: Der Fehler-Tipp des Screens ersetzt den Zusatz.',
        );
        expect(
          find.text(KosmoTexte.zieheMuenze),
          findsNothing,
          reason: 'AK1: Der Zusatz ist weg.',
        );
        expect(
          sprache.aufrufe.skip(aufrufeVorher),
          [KosmoTexte.geldstadtTippKiste],
          reason: 'AK1: Der neue Hinweis wird gesprochen.',
        );

        // Auch ein neuer Text ohne neue Ereignis-Nummer (neue Phase) weist
        // den Zusatz ab.
        KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.text(KosmoTexte.zieheMuenze), findsOneWidget);

        state.phase(KosmoTexte.geldstadtSortieren);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.text(KosmoTexte.geldstadtSortieren),
          findsOneWidget,
          reason: 'AK1: Die Anleitung der neuen Phase hat das Wort.',
        );
      },
    );

    testWidgets(
      'Zurücksetzen nimmt den Zusatz zurück, ohne den Hinweis des Screens neu vorzulesen (AK1)',
      (tester) async {
        final sprache = FakeSpeechService();
        await tester.pumpWidget(
          MaterialApp(home: _HinweisScreen(sprache: sprache)),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final state = tester.state<_HinweisScreenState>(
          find.byType(_HinweisScreen),
        );

        KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final aufrufeVorher = sprache.aufrufe.length;

        KosmoZusatzHinweis.instanz.zuruecksetzen();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.text(KosmoTexte.geldstadtZuordnen),
          findsOneWidget,
          reason: 'AK1: Nach dem Zurücksetzen zeigt Kosmo den Screen-Hinweis.',
        );
        expect(
          sprache.aufrufe.length,
          aufrufeVorher,
          reason: 'AK1: Das Zurücksetzen liest nichts neu vor.',
        );

        // Baut der Screen danach mit unverändertem Hinweis neu auf – in der
        // Bank baut das Einzahlen die Szene sofort neu –, bleibt es dabei:
        // Der Screen-Hinweis galt schon vor dem Zusatz und war bereits
        // gesprochen; ein Neuaufbau ist kein neues Ereignis.
        state.neuBauen();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.text(KosmoTexte.geldstadtZuordnen),
          findsOneWidget,
          reason: 'AK1: Nach dem Neuaufbau steht der Screen-Hinweis weiter in '
              'der Blase.',
        );
        expect(
          sprache.aufrufe.length,
          aufrufeVorher,
          reason: 'AK1: Der Neuaufbau nach dem Zurücksetzen liest die '
              'Anleitung nicht noch einmal vor.',
        );
      },
    );

    testWidgets(
      'Ein Companion, der erst nach der Meldung erscheint, zeigt sie nicht (AK1)',
      (tester) async {
        KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);
        final sprache = FakeSpeechService();

        await tester.pumpWidget(
          MaterialApp(home: _HinweisScreen(sprache: sprache)),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.text(KosmoTexte.zieheMuenze),
          findsNothing,
          reason: 'AK1: Eine Meldung aus einem früheren Bildschirm wirkt nicht '
              'nach.',
        );
        expect(
          find.text(KosmoTexte.geldstadtZuordnen),
          findsOneWidget,
          reason: 'Der neue Screen zeigt seinen eigenen Hinweis.',
        );
      },
    );
  });

  test('KosmoTexte.zieheMuenze ist zeichengleich mit der vorhandenen Sprachdatei (AK4)', () {
    expect(
      kosmoAudioDateien[KosmoTexte.zieheMuenze],
      'audio/kosmo/zieheMuenze.mp3',
      reason: 'AK4: Der Satz führt zeichengleich auf die vorhandene Datei – '
          'nichts wird neu aufgenommen.',
    );
  });
}
