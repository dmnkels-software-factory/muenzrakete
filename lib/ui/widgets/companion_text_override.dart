import 'package:material_ui/material_ui.dart';

/// Test-Hook für den angezeigten Kosmo-Text (Issue „Kosmo überlappt
/// interaktive Elemente“, Anforderung 8).
///
/// Die Widget-Tests der Layout-Prüfung setzen damit gezielt einen
/// mehrzeiligen Hinweis, ohne einen Ort oder ein Minispiel zu ändern: Der
/// [Companion] zeigt [text] statt seines eigenen Textes. **Nur die Anzeige**
/// wird überschrieben – Vorlesefunktion ([SpeechService]) und Semantik nutzen
/// weiterhin den Quelltext des Screens, damit eine gekürzte Anzeige nie
/// vorgelesen wird (Entwurf Abschnitt 5).
///
/// `text: null` ist inaktiv: Der Companion zeigt seinen eigenen Text. So kann
/// ein Test den Hook um die ganze App legen, den Ablauf spielen und den Text
/// später erst setzen, ohne dass die App beim Umschalten neu gebaut wird.
class CompanionTextOverride extends InheritedWidget {
  const CompanionTextOverride({
    super.key,
    required this.text,
    required super.child,
  });

  /// Angezeigter Text; `null` → inaktiv (der Companion zeigt seinen eigenen).
  final String? text;

  /// Der aktuell gültige Override-Text oder `null`.
  static String? von(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CompanionTextOverride>()?.text;

  @override
  bool updateShouldNotify(CompanionTextOverride oldWidget) =>
      oldWidget.text != text;
}
