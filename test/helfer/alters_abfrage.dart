import 'package:flutter/foundation.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';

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

/// Ändert das Alter später (Issue „Sechs neue Welten …“, AP3, R6) wie ein
/// Kind, das in der Spielwelt steht: Kosmo-Knopf (rechts oben, Key
/// `kosmo_knopf`) antippen → im Charakterbogen die Zahl [alter] antippen →
/// „Los geht's!“ antippen. Danach steht die Spielwelt wieder. Steht der
/// Knopf nicht auf dem Bildschirm, scheitert der Aufruf.
///
/// Der Tipp auf die Zahl speichert sofort (`GameState.alterSetzen`); nach
/// „Los geht's!“ ist das neue Alter im Spielstand und in der Datei.
Future<void> alterAendern(WidgetTester tester, int alter) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('kosmo_knopf')),
    findsOneWidget,
    reason: 'Der Kosmo-Knopf muss in der Spielwelt stehen.',
  );
  await tester.tap(find.byKey(const Key('kosmo_knopf')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('alter_karte')),
    findsOneWidget,
    reason: 'Der Kosmo-Knopf muss den Charakterbogen (Kosmo-Karte) öffnen.',
  );
  await tester.tap(find.byKey(AltersPicker.schluessel(alter)));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(AltersDialog.weiterKnopf));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('alter_karte')),
    findsNothing,
    reason: '„Los geht\'s!“ schließt den Charakterbogen.',
  );
}
