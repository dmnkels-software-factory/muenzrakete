import 'package:flutter/foundation.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Text;
import 'package:muenzrakete/core/state/game_state.dart' show ZustandScope;
import 'package:muenzrakete/ui/screens/world/world_screen.dart' show WorldScreen;
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';
import 'package:muenzrakete/ui/widgets/charakterbogen.dart';

/// Beantwortet die Altersabfrage der App (Issue „Sechs neue Welten …“, AP2,
/// R6) wie ein Kind: Zahl antippen, „Los geht's!“ antippen. Steht die Abfrage
/// nicht auf dem Bildschirm, scheitert der Aufruf – die Tests sollen das
/// Fehlen der Abfrage bemerken, nicht stillschweigend weiterlaufen.
///
/// Die Abfrage steht bei der Charaktererstellung nach „Fertig – los geht's!“
/// und beim Start mit einem Spielstand ohne Alter ([AltersAbfrageScreen] der
/// App, Key `alters_abfrage_screen`).
Future<void> alterBeantworten(WidgetTester tester, int alter) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('alter_karte')),
    findsOneWidget,
    reason: 'Die Altersabfrage (Kosmo-Karte) muss auf dem Bildschirm stehen.',
  );
  await tester.tap(find.byKey(AltersPicker.schluessel(alter)));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(AltersDialog.weiterKnopf));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Löst die offene Erwachsenen-Sperre (Issue „Eltern-Bereich mit
/// Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“, AP1) wie ein
/// Erwachsener: Die Aufgabe „a × b“ wird vom Bildschirm gelesen (Key
/// `sperre_aufgabe`, sie wird bei jedem Öffnen neu gewürfelt), die Ziffern
/// der Lösung getippt und „OK“ angetippt. Danach steht die Eltern-Seite
/// (`eltern_screen`). Steht die Sperre nicht auf dem Bildschirm, scheitert
/// der Aufruf.
Future<void> sperreLoesen(WidgetTester tester) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('sperre_aufgabe')),
    findsOneWidget,
    reason: 'Die Sperre (Rechenaufgabe) muss auf dem Bildschirm stehen.',
  );
  final text = tester.widget<Text>(find.byKey(const Key('sperre_aufgabe')));
  final teile = text.data!.split(' × ');
  final loesung = int.parse(teile[0]) * int.parse(teile[1]);
  for (final ziffer in '$loesung'.split('')) {
    await tester.tap(find.byKey(Key('ziffer_$ziffer')));
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.tap(find.byKey(const Key('ziffernfeld_ok')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('eltern_screen')),
    findsOneWidget,
    reason: 'Die richtige Lösung öffnet die Eltern-Seite.',
  );
}

/// Ändert das Alter später (Issue „Eltern-Bereich mit Erwachsenen-Sperre …“,
/// AP1) wie ein Erwachsener, der in der Spielwelt steht: Knopf „Für Eltern“
/// (rechts oben, Key `eltern_knopf`) antippen → die Sperre lösen
/// ([sperreLoesen]) → in der Eltern-Seite die Zahl [alter] antippen →
/// „Zurück“ antippen. Danach steht die Spielwelt wieder. Steht der Knopf
/// nicht auf dem Bildschirm, scheitert der Aufruf.
///
/// Der Tipp auf die Zahl speichert sofort (`GameState.alterSetzen`); danach
/// ist das neue Alter im Spielstand und in der Datei.
Future<void> alterAendern(WidgetTester tester, int alter) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('eltern_knopf')),
    findsOneWidget,
    reason: 'Der Knopf „Für Eltern“ muss in der Spielwelt stehen.',
  );
  await tester.tap(find.byKey(const Key('eltern_knopf')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('sperre_screen')),
    findsOneWidget,
    reason: 'Der Knopf „Für Eltern“ muss die Sperre öffnen.',
  );
  await sperreLoesen(tester);
  await tester.tap(find.byKey(AltersPicker.schluessel(alter)));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('eltern_zurueck')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('eltern_screen')),
    findsNothing,
    reason: '„Zurück“ schließt die Eltern-Seite.',
  );
}

/// Öffnet den [Charakterbogen] direkt über der Spielwelt – seit dem Issue
/// „Eltern-Bereich mit Erwachsenen-Sperre …“ (AP1) führt kein Knopf der App
/// mehr zu ihm (das Alter ändert sich nur noch im Eltern-Bereich); der
/// Dialog selbst ist unverändert und wird als Widget weiter geprüft.
Future<void> charakterbogenZeigen(WidgetTester tester) async {
  final context = tester.element(find.byType(WorldScreen));
  final stand = ZustandScope.maybeOf(context)!;
  zeigeCharakterbogen(context, stand);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('alter_karte')),
    findsOneWidget,
    reason: 'Der Charakterbogen (Kosmo-Karte) muss offen sein.',
  );
}
