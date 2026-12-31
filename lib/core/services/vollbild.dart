import 'package:flutter/services.dart';

/// Immersives Vollbild (Issue „Statusleiste und Benachrichtigungen bleiben
/// im Spiel sichtbar“): Die App soll im Spiel komplett im Vollbild laufen –
/// Status- und Navigationsleiste bleiben weg, damit sie keinen Platz wegnehmen
/// und kein Kind die Benachrichtigungen öffnen kann.
///
/// Das Vollbild ist keine Einstellung der App, sondern des Betriebssystems
/// (System-UI-Modus). Diese Funktion meldet ihn an das System – an genau zwei
/// Stellen: beim Start in `main.dart` (nach `setPreferredOrientations`, vor
/// `runApp` – der Modus steht damit vor dem ersten Frame) und bei jeder
/// Rückkehr aus dem Hintergrund (`WidgetsBindingObserver` in `app.dart`, nur
/// bei `AppLifecycleState.resumed`: Android zeigt die Leisten beim
/// Hintergrundwechsel wieder, die App holt sie damit sofort zurück). Screens,
/// Layout und Design bleiben unverändert; die `SafeArea`-Widgets in den
/// Screens sorgen weiter dafür, dass nichts unter Kamera-Ausschnitt oder
/// Gestenleiste rutscht.
///
/// `SystemUiMode.immersiveSticky` ist das übliche Systemverhalten für Spiele:
/// Wischen vom Rand blendet Status- und Navigationsleiste kurz ein, sie
/// verschwinden von selbst wieder – die App muss darauf nicht reagieren.
///
/// Bewusst kein `try/catch`: Auf Android ist der Platform-Kanal immer
/// vorhanden, ein Verschlucken von Fehlern würde Probleme verdecken.
Future<void> vollbildAktivieren() =>
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
