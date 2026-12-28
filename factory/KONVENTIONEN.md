# Konventionen MünzRakete

Pflichtlektüre für Entwicklung, Review und Test. Regeln mit Beispiel: Referenzdateien in `factory/beispiele/` (Endung `.dart.txt`, damit der Analyzer sie nicht prüft; beim Übernehmen als `.dart` anlegen).

## Architektur
- Flutter-App mit `material_ui` (`import 'package:material_ui/material_ui.dart';`), Paketname `muenzrakete`.
- `lib/core/` ohne UI: `state/` (GameState, Character, über `ZustandScope` im Widget-Baum), `services/` (Sound, Sprache, Persistenz je als Schnittstelle mit Fake für Tests: `FakeSoundService`, `FakeSpeechService`, `InMemoryPersistence`).
- `lib/ui/`: `theme.dart` (alle Design-Werte), `routes.dart` (`MrRoutes`), `widgets/` (wiederverwendbare Bausteine), `screens/` (je Ort oder Minispiel ein Ordner, z. B. `screens/minigames/geldstadt/`).
- Neue Dienste kommen als Schnittstelle plus Fake nach `core/services/`, nie als direkter Plugin-Aufruf im Widget.

## Namensregeln
- Dateien `snake_case.dart`, Klassen `UpperCamelCase`. UI-Texte und Kommentare auf Deutsch, Bezeichner der Fachlogik deutsch (`taschengeldCent`, `beimStart`), technische Begriffe englisch.
- Widget-Schlüssel für Tests: `Key('bereich_element')` in `snake_case` (`start_button`, `hud_xp_balken`).
- Geld wird als ganze Cent (`int`) geführt und nur zur Anzeige formatiert.

## Gestaltung (Weltraum-Design)
- Alle Werte kommen aus `lib/ui/theme.dart`: `AppColors`, `AppSpacing` (4/8/12/16/24/32/48), `AppRadius`, `AppShadows`, `AppText`, `AppTouch`. **Keine Hex-Farben, Zahlen-Abstände oder eigenen `TextStyle` in Screens und Widgets.**
- Haupt-Aktion: `PrimaryCtaButton` (weiße Pille, Korallrot-Schrift). Hintergründe: `SceneBackground` bzw. der Weltraum-Hintergrund des Themes. Keine eigenen `Theme`-Widgets, die das zentrale Theme ersetzen (ein Test prüft das).
- Touch-Ziele mindestens `AppTouch.min` (48 dp), Haupt-Buttons `AppTouch.comfort` (56 dp). Nichts darf überlappen oder verdeckt sein.
- Layout muss ohne Overflow in 800×1280 und 1920×1200 (Hoch- und Querformat) funktionieren. Kinder bedienen die App: große Flächen, Piktogramm neben jedem Text.
- Neue Texte für Kosmo (Sprechblasen) stehen in `KosmoTexte` (`lib/ui/widgets/companion.dart`); jeder Satz braucht seine Sprachdatei (`tool/kosmo_stimme/`, ein Test prüft die Abdeckung).

## Teststil
- `test/unit/` für Logik und einzelne Widgets, `test/ui/` für Screens (Hit-Test-, Rect- und Touch-Prüfung mit den Helfern aus `test/ui/helpers/ui_checks.dart`), `test/abnahme/` gehört der Rolle Test (Entwicklung ändert dort nichts).
- Widget-Tests heißen als ganzer Satz auf Deutsch („HUD zeigt Sterne, Level, XP-Fortschritt und Taschengeld“), verweisen auf das Akzeptanzkriterium (AK) und geben bei `expect` einen `reason` an.
- Tests laufen mit Fakes statt echten Diensten und setzen die Auflösung über die Helfer (`alsAufloesung`). Während der Arbeit nur die betroffenen Dateien testen: `flutter test test/unit/hud_test.dart`.
- Vor der Übergabe müssen `flutter analyze` (ohne Befund) und `flutter test` grün sein.

## Beispiele
- `factory/beispiele/widget_primary_cta_button.dart.txt`: vollständiger Baustein, nur Theme-Tokens, Dokumentation, Zustand für Gedrückt.
- `factory/beispiele/widget_test_hud.dart.txt`: Widget-Test mit `ZustandScope`, Fake-Zustand und `reason`-Texten.
