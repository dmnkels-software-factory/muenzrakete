import 'package:material_ui/material_ui.dart';

/// Ein Ort der Spielwelt (Entwurf Abschnitt 2).
///
/// Hinter dieser einen Schnittstelle stecken Geldstadt, Einkaufsladen und
/// Bank – und jeder Ort, der später dazukommt. Die Spielwelt-Übersicht kennt
/// keine konkreten Orte: Sie rendert `placeRegistry.places` als Karten
/// (AK10). Ein neuer Ort wird nur in der Registry angemeldet, die Übersicht
/// selbst bleibt unangetastet.
abstract class Place {
  const Place();

  /// Stabile ID des Orts – Teil der Route `/ort/<id>` und der Test-Keys
  /// (`ort_karte_<id>`, `ort_screen_<id>`).
  String get id;

  /// Kurzer, kindgerechter Name auf der Ortskarte.
  String get name;

  /// Kurze Unterzeile der Ortskarte (z. B. „Münzen sortieren“): sagt in zwei
  /// Worten, was das Kind dort übt (Entwurf `02_welt_*`, UI-Überholung 2,
  /// Teil 2 – AP2). Leer → die Kachel zeigt keine Unterzeile. Der Text ist
  /// statisch pro Ort; ein Status aus dem Spielstand (gesperrt, „noch … €“)
  /// gehört nicht hierher.
  String get unterzeile => '';

  /// Piktogramm der Ortskarte: auch ohne Lesekenntnisse verständlich.
  Widget get pictogram;

  /// Ist der Ort noch zu? `true` für einen Ort, dessen Minispiel erst mit
  /// einem späteren Paket kommt (Issue „Sechs neue Welten …“, AP1: die
  /// Orte des Wunschmonds neben der Eisdiele). Die Übersicht zeigt seine
  /// Kachel mit Schloss, und Kosmo sagt beim Antippen, dass hier noch zu
  /// ist – der Ort bleibt sichtbar, ist aber erkennbar noch nicht spielbar.
  bool get nochZu => false;

  /// Baut den Screen des Orts.
  Widget buildScreen(BuildContext context);
}

/// Ein Minispiel (gleiche Registry-Idee wie [Place]).
///
/// Die Schnittstelle steht seit AP3 bereit; die Registry, die Einstiege in
/// den Orten und die ersten Minispiele folgen in AP5–AP7.
abstract class Minigame {
  const Minigame();

  /// Stabile ID des Minispiels.
  String get id;

  /// Kurzer, kindgerechter Name.
  String get name;

  /// Piktogramm des Minispiel-Einstiegs.
  Widget get pictogram;

  /// Schwierigkeit als Sterne (1–3) für die Auswahl-Karte (UI-Überholung
  /// AP2, Entwurf Abschnitt 4). Standard: ein Stern – neue Minispiele
  /// überschreiben nur, wenn sie schwerer sind.
  int get schwierigkeit => 1;

  /// Baut den Screen des Minispiels.
  Widget buildScreen(BuildContext context);
}
