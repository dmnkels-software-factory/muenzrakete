import 'welt_id.dart';

/// Die drei Orte der ersten Welt (Geldstadt, Einkaufsladen, Bank) mit ihren
/// stabilen IDs – die einzige Quelle für die Schlüssel, unter denen der
/// Fortschritt je Ort gespeichert wird (Issue „Sechs neue Welten …“, AP1
/// und R8).
///
/// Die Orte sind die, die es bisher gab; ihre Screens bleiben unverändert
/// und melden ihre ID hierher (siehe `Place.id`). Die Reihenfolge ist die
/// Anzeige-Reihenfolge der Übersicht. Der vollständige Welt-Katalog (sieben
/// Welten, je drei Orte, diese Welt zuerst) steht in `welt_katalog.dart`.
abstract final class Welt1Orte {
  static const String geldstadt = 'geldstadt';
  static const String einkaufsladen = 'einkaufsladen';
  static const String bank = 'bank';

  /// Alle drei Orts-IDs in Anzeige-Reihenfolge.
  static const List<String> alle = [geldstadt, einkaufsladen, bank];

  /// Die Welt, zu der diese Orte gehören.
  static const WeltId welt = WeltId.welt1;
}
