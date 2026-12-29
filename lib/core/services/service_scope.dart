import 'package:material_ui/material_ui.dart';

import 'sound.dart';
import 'speech.dart';

/// Stellt [sprache] und [sound] für den ganzen Widget-Baum bereit (AP4).
///
/// Die App injiziert die Services an einer Stelle (siehe `MuenzRaketeApp`);
/// Screens, Orte und künftige Minispiele holen sie sich hierüber, statt dass
/// Parameter durch alle Schichten gereicht werden müssen – die Registry
/// (`Place.buildScreen`) kennt sonst keinen Weg zu den Services.
///
/// In den Abnahmetests liegt hier seit Issue „Eltern-Bereich …“ (AP2) der
/// Schalter-Wrapper (`schaltbar.dart`) um denselben Fake, den der Test der
/// App übergeben hat: Der Fake bleibt die innere Instanz, der Test kann also
/// weiterhin `FakeSpeechService.aufrufe` auswerten – bei „aus“ kommt dort
/// einfach kein Aufruf mehr an.
class ServiceScope extends InheritedWidget {
  const ServiceScope({
    super.key,
    required this.sprache,
    required this.sound,
    required super.child,
  });

  /// Sprachausgabe (Vorlesefunktion, Anforderung 6).
  final SpeechService sprache;

  /// Soundeffekte (Anforderung 15).
  final SoundService sound;

  /// Der Scope über dem Aufrufer oder `null`, wenn keiner existiert.
  static ServiceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ServiceScope>();

  @override
  bool updateShouldNotify(ServiceScope oldWidget) =>
      oldWidget.sprache != sprache || oldWidget.sound != sound;
}
