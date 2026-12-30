import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import '../../helfer/alters_abfrage.dart';

/// Navigation in die Minispiele für die UI-Tests (UI-Überholung AP2).
///
/// Die Tests spielen wie ein Kind: App öffnen → Charakter erstellen → in
/// die Spielwelt fliegen → den Ort des Minispiels antippen → die Auswahl-
/// Karte starten. So hängt jede Prüfung am echten Ablauf (Kriterium 6–8),
/// nicht an einer isolierten Aufbau-Variante.
Future<void> appStarten(WidgetTester tester) async {
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: FakeSpeechService(),
      persistenz: InMemoryPersistence(),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Öffnet die Garderobe für die UI-Tests (UI-Überholung AP3) über den echten
/// Ablauf: Spielstand mit Fortschritt anlegen → App startet direkt in der
/// Spielwelt → Garderoben-Knopf antippen. Mit [xp] und [sterne] lässt sich
/// Fortschritt mitgeben (100 XP = Level 2 = Zauberhut frei; 12 Sterne =
/// Sternbrille frei), ohne ihn erspielen zu müssen – die Prüfung gilt dem
/// Screen, nicht dem Leveln.
Future<void> garderobeOeffnen(
  WidgetTester tester, {
  int xp = 0,
  int sterne = 0,
}) async {
  final persistenz = InMemoryPersistence();
  final stand = GameState(persistenz: persistenz, xp: xp, sterne: sterne);
  await stand.charakterErstellen(const Character());
  await stand.alterSetzen(7); // mit Alter startet die App direkt (AP2)
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: FakeSpeechService(),
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('ankleide_screen')),
    findsOneWidget,
    reason: 'Der Garderoben-Knopf muss die Garderobe öffnen.',
  );
}

/// Erster Start ohne Spielstand: kurze Charakter-Gestaltung, dann Start –
/// dazwischen fragt Kosmo das Alter (Issue „Sechs neue Welten …“, AP2).
/// Standard ist 7 Jahre (jüngste Stufe, AP7); Minispiele, die eine andere
/// Stufe brauchen (z. B. vier Geldstücke), geben [alter] mit.
Future<void> erstenCharakterErstellen(WidgetTester tester, {int alter = 7}) async {
  await tester.tap(find.byKey(const Key('start_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await alterBeantworten(tester, alter);
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Nach dem Start steht das Kind in der Spielwelt.',
  );
}

/// Start-Screen mit vorhandenem Spielstand („Schön, dass du wieder da
/// bist!“): Charakter anlegen → Spielwelt → Haus-Knopf. Der Weg zu den
/// Goldens der Start-Begrüßung (normaler Lauf und langsamer Lauf).
Future<void> startBegruessungOeffnen(WidgetTester tester) async {
  await appStarten(tester);
  await erstenCharakterErstellen(tester);
  await tester.tap(find.byKey(const Key('welt_zurueck_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('start_button')),
    findsOneWidget,
    reason: 'Der Haus-Knopf führt zurück zum Start-Screen.',
  );
}

/// Öffnet den Ort Geldstadt über den echten Ablauf: Die Kachel der Spielwelt
/// öffnet den Ort mit Szene, Kosmo und der Auswahl-Karte des Minispiels. Der
/// Weg zum Golden des Orts (normaler Lauf und langsamer Lauf).
Future<void> ortGeldstadtOeffnen(WidgetTester tester) async {
  await appStarten(tester);
  await erstenCharakterErstellen(tester);
  await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('ort_screen_geldstadt')),
    findsOneWidget,
    reason: 'Die Geldstadt-Kachel öffnet den Ort.',
  );
  expect(
    find.byKey(const Key('spiel_karte_geldstadt_sortieren')),
    findsOneWidget,
    reason: 'Im Ort steht die Auswahl-Karte des Minispiels.',
  );
}

/// Öffnet das Minispiel mit [ortKartenKey] über seine Auswahl-Karte
/// ([spielKartenKey]) und wartet, bis der Minispiel-Screen steht. Das Kind ist
/// standardmäßig 7 (jüngste Stufe, AP7); mit [alter] gilt eine andere Stufe.
Future<void> minigameOeffnen(
  WidgetTester tester, {
  required Key ortKartenKey,
  required Key spielKartenKey,
  required Key spielScreenKey,
  int alter = 7,
}) async {
  await appStarten(tester);
  await erstenCharakterErstellen(tester, alter: alter);
  await tester.tap(find.byKey(ortKartenKey));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(spielKartenKey));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(spielScreenKey),
    findsOneWidget,
    reason: 'Die Auswahl-Karte muss das Minispiel öffnen.',
  );
}

/// Zieht per Drag-and-drop das Stück [von] auf das Ziel [zu].
Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
  final start = tester.getCenter(von);
  final ziel = tester.getCenter(zu);
  await tester.dragFrom(start, ziel - start);
}

/// Öffnet die Bank für die UI-Tests (UI-Überholung AP4) über den echten
/// Ablauf: Spielstand anlegen (mit einstellbarem Taschengeld, Sparschwein und
/// Sparziel) → App startet direkt in der Spielwelt → Bank-Kachel antippen.
/// So hängt jede Prüfung am echten Ablauf (Kriterien 12–14), nicht an einer
/// isolierten Aufbau-Variante. Mit [sparzielUngefeiert] steht die Feier zum
/// (erreichten) Ziel noch aus – die Bank öffnet mit der Sparziel-Feier
/// (Issue „Sparziel bleibt nach der Feier bei 5 €“, AP3).
Future<void> bankOeffnen(
  WidgetTester tester, {
  int taschengeldCent = 200,
  int sparschweinCent = 0,
  int sparzielCent = 500,
  bool sparzielUngefeiert = false,
}) async {
  final persistenz = InMemoryPersistence();
  final stand = GameState(
    persistenz: persistenz,
    taschengeldCent: taschengeldCent,
    sparschweinCent: sparschweinCent,
    sparzielCent: sparzielCent,
    sparzielUngefeiert: sparzielUngefeiert,
  );
  await stand.charakterErstellen(const Character());
  await stand.alterSetzen(7); // mit Alter startet die App direkt (AP2)
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: FakeSpeechService(),
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('ort_karte_bank')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('ort_screen_bank')),
    findsOneWidget,
    reason: 'Die Bank-Kachel muss die Bank öffnen.',
  );
}

/// Spielt das Einkaufsladen-Minispiel deterministisch bis zur Belohnungs-
/// Feier (UI-Überholung AP5): Apfel (1 €, Kind mit 7 Jahren – jüngste Stufe,
/// AP7) mit der 2-€-Münze bezahlen, dann das Wechselgeld (1 €) aus der
/// Schublade holen – die Belohnungs-Karte steht danach über dem Minispiel-
/// Screen. Der Einkaufsladen hat – im Gegensatz zur Geldstadt mit wechselnden
/// Aufgaben-Sets – immer dieselbe Runde, deshalb führt der Weg über ihn.
Future<void> belohnungOeffnen(WidgetTester tester) async {
  await minigameOeffnen(
    tester,
    ortKartenKey: const Key('ort_karte_einkaufsladen'),
    spielKartenKey: const Key('spiel_karte_einkaufsladen_bezahlen'),
    spielScreenKey: const Key('spiel_screen_einkaufsladen_bezahlen'),
  );
  await tester.tap(find.byKey(const Key('ware_apfel')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await ziehe(
    tester,
    find.byKey(const Key('geldstueck_200')),
    find.byKey(const Key('kasse')),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('phase_wechselgeld')),
    findsOneWidget,
    reason: 'Zu viel gezahlt – die Wechselgeld-Phase öffnet sich.',
  );
  await ziehe(
    tester,
    find.byKey(const Key('schublade_100')),
    find.byKey(const Key('wechselgeld_fach')),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('belohnung')),
    findsOneWidget,
    reason: 'Der vollständige Einkauf endet in der Belohnungs-Feier.',
  );
}

/// Startet die App mit einem fälligen, noch ungefeierten Level-Aufstieg
/// (UI-Überholung AP5): Die Spielwelt erscheint direkt mit der Level-Feier
/// als maximalem Overlay – wie nach „App während der Feier geschlossen“.
Future<void> levelFeierOeffnen(WidgetTester tester, {int xp = 120}) async {
  final persistenz = InMemoryPersistence();
  final stand = GameState(
    persistenz: persistenz,
    xp: xp,
    levelAufstiegAusstehend: true,
  );
  await stand.charakterErstellen(const Character());
  await stand.alterSetzen(7); // mit Alter startet die App direkt (AP2)
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: FakeSpeechService(),
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('levelup_feier')),
    findsOneWidget,
    reason: 'Der ungefeierte Aufstieg wird in der Spielwelt gefeiert.',
  );
}

/// Startet die App mit einem fortgeschrittenen Spielstand direkt in der
/// Spielwelt (UI-Überholung 2, Teil 2 – AP9): Level 13 · 95/100 XP, 456
/// Sterne, 123,45 € Taschengeld und 4,20 € im Sparschwein – lange Zahlen in
/// HUD, Kachel-Badges und Kosmo-Blase, wie sie nach Wochen des Spielens
/// entstehen.
Future<void> weltMitFortschrittOeffnen(WidgetTester tester) async {
  final persistenz = InMemoryPersistence();
  final stand = GameState(
    persistenz: persistenz,
    xp: 1295,
    sterne: 456,
    taschengeldCent: 12345,
    sparschweinCent: 420,
  );
  await stand.charakterErstellen(const Character());
  await stand.alterSetzen(7); // mit Alter startet die App direkt (AP2)
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: FakeSpeechService(),
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Mit Spielstand startet die App in der Spielwelt.',
  );
}

/// Garderobe mit angezogenem Zauberhut (AP9): Alle Teile sind freigeschaltet
/// (Level 2, 12 Sterne), der Hut ist angezogen – die Kachel zeigt „angezogen“,
/// „Ohne“ und die anderen Teile die Einladung.
Future<void> garderobeAngezogenOeffnen(WidgetTester tester) async {
  await garderobeOeffnen(tester, xp: 120, sterne: 12);
  await tester.tap(find.byKey(const Key('outfit_karte_hut')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('outfit_angelegt_hut')),
    findsOneWidget,
    reason: 'Der Zauberhut ist angezogen.',
  );
}

/// Bank mit der Sparziel-Feier (AP9): Das letzte Stück (2,00 € bei leerem
/// Schwein und 5,00 € Ziel wird unten mit 3,00 € im Schwein kombiniert) –
/// die Einzahlung erreicht das Ziel, die Feier steht als modales Overlay.
Future<void> sparzielFeierOeffnen(WidgetTester tester) async {
  await bankOeffnen(
    tester,
    taschengeldCent: 200,
    sparschweinCent: 300,
    sparzielCent: 500,
  );
  await ziehe(
    tester,
    find.byKey(const Key('geldsack_200')),
    find.byKey(const Key('sparschwein_einzahlen')),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('sparziel_feier')),
    findsOneWidget,
    reason: 'Die Einzahlung erreicht das Sparziel – die Feier erscheint.',
  );
}

/// Keys der Boxen mit dem Präfix (z. B. `geldstueck_`), die gerade auf dem
/// Bildschirm stehen.
List<String> boxenMitPraefix(String praefix) => [
      for (final element
          in find
              .byWidgetPredicate(
                (w) =>
                    w.key is ValueKey<String> &&
                    (w.key as ValueKey<String>).value.startsWith('${praefix}_'),
              )
              .evaluate())
        (element.widget.key as ValueKey<String>).value,
    ]..sort();

/// Geldstadt, Phase 1 gelöst (AP9): Alle Stücke liegen in ihren Kisten, das
/// Regal mit den Fächern steht da – Kosmo erklärt das Sortieren.
Future<void> geldstadtFachOeffnen(WidgetTester tester) async {
  await minigameOeffnen(
    tester,
    ortKartenKey: const Key('ort_karte_geldstadt'),
    spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
    spielScreenKey: const Key('spiel_screen_geldstadt_sortieren'),
  );
  for (final key in boxenMitPraefix('geldstueck')) {
    final cent = key.substring('geldstueck_'.length);
    await ziehe(
      tester,
      find.byKey(Key(key)),
      find.byKey(Key('kiste_$cent')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
  expect(
    find.byKey(const Key('phase_sortieren')),
    findsOneWidget,
    reason: 'Alle Stücke zugeordnet – die Sortier-Phase beginnt.',
  );
}

/// Geldstadt mit Tipp nach einer falschen Kiste (AP9): Das erste Stück landet
/// in der letzten (falschen) Kiste – Kosmo erklärt den Tipp, die Kiste
/// wackelt (beendet), das Stück bleibt oben.
Future<void> geldstadtTippOeffnen(WidgetTester tester) async {
  await minigameOeffnen(
    tester,
    ortKartenKey: const Key('ort_karte_geldstadt'),
    spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
    spielScreenKey: const Key('spiel_screen_geldstadt_sortieren'),
  );
  final stuecke = boxenMitPraefix('geldstueck');
  final kisten = boxenMitPraefix('kiste');
  final stueck = stuecke.first;
  // Eine Kiste, die nicht das erste Stück ist (sortiert: die letzte).
  final falsche = kisten.last == 'kiste_${stueck.substring('geldstueck_'.length)}'
      ? kisten.first
      : kisten.last;
  await ziehe(tester, find.byKey(Key(stueck)), find.byKey(Key(falsche)));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.text(KosmoTexte.geldstadtTippKiste),
    findsOneWidget,
    reason: 'Das Stück bleibt oben, Kosmo gibt den Tipp.',
  );
}

/// Einkaufsladen, Ware gewählt (AP9): Der Apfel ist ausgewählt – die
/// Bezahl-Phase mit Preis-Anzeige, Kasse und Münzen steht.
Future<void> einkaufsladenBezahlenOeffnen(WidgetTester tester) async {
  await minigameOeffnen(
    tester,
    ortKartenKey: const Key('ort_karte_einkaufsladen'),
    spielKartenKey: const Key('spiel_karte_einkaufsladen_bezahlen'),
    spielScreenKey: const Key('spiel_screen_einkaufsladen_bezahlen'),
  );
  await tester.tap(find.byKey(const Key('ware_apfel')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('phase_bezahlen')),
    findsOneWidget,
    reason: 'Die Ware ist gewählt – die Bezahl-Phase steht.',
  );
}

/// Einkaufsladen, Wechselgeld-Phase (AP9): Apfel (1 €) mit der 2-€-Münze
/// bezahlt – Kasse, Schublade und Wechselgeld-Fach stehen nebeneinander.
Future<void> einkaufsladenWechselgeldOeffnen(WidgetTester tester) async {
  await einkaufsladenBezahlenOeffnen(tester);
  await ziehe(
    tester,
    find.byKey(const Key('geldstueck_200')),
    find.byKey(const Key('kasse')),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('phase_wechselgeld')),
    findsOneWidget,
    reason: 'Zu viel gezahlt – die Wechselgeld-Phase öffnet sich.',
  );
}

/// Sparabenteuer mit Fortschritt (AP9, Kind mit 7 Jahren – Runde 3 € aus
/// 2 € und 1 € plus Ablenk-Münze 5 €, AP7): 2 € ist im Schwein –
/// „noch 1 €“, die 1-€-Münze und die 5-€-Münze liegen noch oben.
Future<void> sparabenteuerFortschrittOeffnen(WidgetTester tester) async {
  await minigameOeffnen(
    tester,
    ortKartenKey: const Key('ort_karte_bank'),
    spielKartenKey: const Key('spiel_karte_sparabenteuer_werfen'),
    spielScreenKey: const Key('spiel_screen_sparabenteuer_werfen'),
  );
  await ziehe(
    tester,
    find.byKey(const Key('geldstueck_200')),
    find.byKey(const Key('sparschwein_einzahlen')),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.text('noch 1,00 €'),
    findsOneWidget,
    reason: '2 € im Schwein – es fehlen noch 1 €.',
  );
}

/// Sparabenteuer mit Tipp (AP9): Die 5-€-Münze (Ablenk-Münze über dem
/// 3-€-Ziel, AP7) passt nicht ins Schwein – Kosmo erklärt den Tipp, die
/// Münze bleibt in der Reihe.
Future<void> sparabenteuerTippOeffnen(WidgetTester tester) async {
  await minigameOeffnen(
    tester,
    ortKartenKey: const Key('ort_karte_bank'),
    spielKartenKey: const Key('spiel_karte_sparabenteuer_werfen'),
    spielScreenKey: const Key('spiel_screen_sparabenteuer_werfen'),
  );
  await ziehe(
    tester,
    find.byKey(const Key('geldstueck_500')),
    find.byKey(const Key('sparschwein_einzahlen')),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.text(KosmoTexte.sparabenteuerTippZuGross),
    findsOneWidget,
    reason: 'Die zu große Münze bleibt liegen, Kosmo gibt den Tipp.',
  );
}

/// Vier Geldwerte aus Aufgaben-Set 1 von „Münzen sortieren“ für die mittlere
/// Stufe (8–9 Jahre, AP7: 50 ct, 1 €, 5 €, 10 € – der breiteste Fall mit
/// vier Kisten aus den Owner-Screenshots).
const List<int> geldstadtVierWerte = [50, 100, 500, 1000];

/// Öffnet „Münzen sortieren“ direkt in Set 1 mit vier Kisten (50 ct, 1 €,
/// 5 €, 10 €) über den echten App-Ablauf (Spielwelt → Geldstadt) – vollständig
/// auf dem aktuellen Viewport ohne Wechsel (UI-Überholung 2, Teil 3 – AP4).
/// Das Kind ist 8 (mittlere Stufe, AP7): nur sie legt vier Stücke auf den
/// Tisch – und zeigt die Spiel-Uhr.
Future<void> geldstadtVierKistenOeffnen(WidgetTester tester) async {
  GeldstadtSortieren.rundeZuruecksetzen();
  final persistenz = InMemoryPersistence();
  final stand = GameState(persistenz: persistenz);
  await stand.charakterErstellen(const Character());
  await stand.alterSetzen(8);

  await tester.pumpWidget(
    MuenzRaketeApp(
      key: UniqueKey(),
      sound: FakeSoundService(),
      sprache: FakeSpeechService(),
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('spiel_karte_geldstadt_sortieren')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  expect(
    find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
    findsOneWidget,
    reason: 'Minispiel „Münzen sortieren“ ist geöffnet.',
  );
  for (final cent in geldstadtVierWerte) {
    expect(
      find.byKey(Key('kiste-$cent')),
      findsOneWidget,
      reason: 'Aufgaben-Set 1 zeigt alle vier Kisten (fehlend: kiste-$cent).',
    );
  }
}

/// Spielt eine komplette Runde „Münzen sortieren“ (Set 2 mit vier Kisten,
/// Zuordnen + Sortieren) über die echte App bis zum Ergebnis-Dialog
/// „Geschafft!“ (UI-Überholung 2, Teil 3 – AP4).
Future<void> geldstadtBelohnungOeffnen(WidgetTester tester) async {
  await geldstadtVierKistenOeffnen(tester);
  for (final cent in geldstadtVierWerte) {
    await ziehe(
      tester,
      find.byKey(Key('muenze-$cent')),
      find.byKey(Key('kiste-$cent')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
  expect(
    find.byKey(const Key('phase_sortieren')),
    findsOneWidget,
    reason: 'Nach dem Zuordnen startet Phase 2 (Sortieren).',
  );
  for (final (i, cent) in geldstadtVierWerte.indexed) {
    await ziehe(
      tester,
      find.byKey(Key('muenze-$cent')),
      find.byKey(Key('fach_$i')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
  expect(
    find.byKey(const Key('ergebnis-dialog')),
    findsOneWidget,
    reason: 'Nach Phase 2 erscheint der Ergebnis-Dialog „Geschafft!“.',
  );
}
