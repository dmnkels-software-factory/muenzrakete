**1. Architektur**

Das Vollbild ist kein Zustand der App, sondern eine Einstellung des Betriebssystems (System-UI-Modus). Sie wird an genau zwei Stellen an das System gemeldet: beim Start in `main()` und bei jeder Rückkehr in den Vordergrund über einen `WidgetsBindingObserver` in `app.dart`. Die Dart-Seite dafür ist eine einzelne Funktion in der neuen Datei `lib/core/services/vollbild.dart`; Screens, Layout, Design und Datenmodell bleiben unverändert. Das ist der von Flutter ohne Zusatz-Paket vorgesehene Weg (SystemChrome), passt zum Stack (keine neuen Pakete) und hält die Änderung auf die drei in der Spezifikation genannten Dateien.

**2. Module und Verzeichnisstruktur**

- `lib/core/services/vollbild.dart` (neu): enthält nur `Future<void> vollbildAktivieren()`; diese ruft `SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky)` auf. Entwurfsentscheidung: keine Klasse, kein Zustand, kein try/catch — auf Android ist der Platform-Kanal immer vorhanden, ein Verschlucken von Fehlern würde Probleme verdecken.
- `lib/main.dart`: `await vollbildAktivieren()` direkt nach dem bestehenden `setPreferredOrientations`-Aufruf und vor `runApp`. Entwurfsentscheidung: mit `await`, damit der Modus vor dem ersten Frame gesetzt ist und der Abnahmetest nach dem Start deterministisch prüfen kann.
- `app.dart`: Das Wurzel-Widget wird, falls bisher Stateless, zum `StatefulWidget` (build-Ausgabe bleibt identisch); der State mixt `WidgetsBindingObserver` ein, meldet den Observer in `initState` an und in `dispose` ab; `didChangeAppLifecycleState` ruft nur bei `AppLifecycleState.resumed` `vollbildAktivieren()` auf.
- Screens: unverändert; alle `SafeArea`-Widgets bleiben an Ort und Stelle.

**3. Datenmodell und Zustand**

Keine Änderung: kein neues Modell, keine Persistierung, keine neuen Felder. Der System-UI-Modus lebt im Betriebssystem; die App setzt ihn nur (Start und `resumed`). Der einzige App-seitige Zustand ist die Observer-Registrierung, die an die Lebensdauer des Wurzel-Widgets gebunden ist.

**4. Screens und Bedienung**

Keine neuen oder geänderten Screens, Bedienflächen, Texte oder Animationen. Sichtbarer Unterschied: Uhrzeit, Benachrichtigungen und Akku sind weg, die Leisten belegen keinen Platz mehr; das Layout bleibt durch SafeArea identisch. Für die Zielgruppe (Kinder, Tablets im Querformat) gilt das übliche Systemverhalten von immersiveSticky: Wischen vom Rand blendet die Leisten kurz ein, sie verschwinden von selbst; die App muss darauf nicht reagieren.

**5. Gestaltung**

Keine gestalterische Änderung. Farben, Typografie und Abstände kommen weiterhin ausschließlich aus `lib/ui/theme.dart`; es werden keine Werte außerhalb der Datei geändert, keine Material-Icons ergänzt, keine Zeichnungen im Code. Der bisher von den Leisten belegte Bereich zeigt den bestehenden Hintergrund der Screens; SafeArea verhindert weiterhin, dass Inhalte unter Kamera-Ausschnitt oder Gestenleiste rutschen.

**6. Leistung**

Mehrkosten: ein Platform-Kanal-Aufruf beim Start und einer je Rückkehr aus dem Hintergrund. Budget auf der schwächsten Zielhardware (Fire HD 10): Startzeit unverändert (der Aufruf läuft vor dem ersten Frame, wenige Millisekunden), Bildrate und Speicher unberührt, da kein Frame-Callback, kein Timer und kein zusätzlicher Widget-Aufbau beteiligt sind. Eingehalten wird das durch die Struktur: eine statische Funktion ohne Rahmen-Logik, ein Observer ohne eigenen Tick.

**7. Tests**

- Neuer Abnahmetest in `test/abnahme/` (TDD: zuerst anlegen, muss vor der Umsetzung fehlschlagen). Er installiert einen Mock-Handler auf `SystemChannels.platform`, der alle MethodCalls aufzeichnet, und prüft drei Fälle:
  1. Start: App über `main()` starten, pumpen — ein Call `SystemChrome.setEnabledSystemUIMode` mit Argument `SystemUiMode.immersiveSticky` (AK1).
  2. resumed: `handleAppLifecycleStateChanged(AppLifecycleState.paused)`, dann `handleAppLifecycleStateChanged(AppLifecycleState.resumed)`, pumpen — ein weiterer Call (AK5).
  3. SafeArea: je über die Navigation erreichbarem Screen `find.byType(SafeArea)` mit `findsWidgets` (AK7).
- Bestehende Tests: nur anpassen, wo sie das alte Verhalten festgeschrieben haben; nie abschwächen.
- Goldens in `test/ui` und `test/langsam` mit `--update-goldens` neu erzeugen und ansehen; inhaltlich wird keine Änderung erwartet, da SafeArea bleibt und SystemChrome die Widget-Test-Umgebung nicht verändert.
- Keine zusätzlichen Unit-Tests nötig: `vollbildAktivieren()` ist ein dünner Wrapper über SystemChrome und über den Abnahmetest vollständig abgedeckt.

**8. Prüfbarkeit**

- AK1 [test] ✓ Fall 1 des Abnahmetests (Mock auf SystemChannels.platform, Start über main()).
- AK2 [manuell] ✓ nur auf dem Gerät sichtbar; laut Spezifikation ergänzend auf einem Ziel-Tablet prüfen.
- AK3 [schritt:flutter analyze] ✓ Befehl steht in den Werkzeugen.
- AK4 [schritt:flutter test --exclude-tags langsam] ✓ inklusive test/ui-Goldens.
- AK5 [test] ✓ Fall 2.
- AK6 [manuell] ✓ Hintergrundwechsel auf dem Gerät.
- AK7 [test] ✓ Fall 3.
- AK8 [manuell] ✓ Querformat auf dem Gerät.
- AK9 [schritt:flutter test --tags langsam] ✓ Suite grün; die Neu-Erzeugung der Golden-Dateien ist Arbeitsschritt, die Sichtprüfung erfolgt durch den Test-Lauf.

**9. Zuordnung zu den Arbeitspaketen**

- AP1 – Immersives Vollbild beim App-Start (AK1–AK4): legt `lib/core/services/vollbild.dart` an und ändert `lib/main.dart`; legt den Abnahmetest mit Fall 1 an (vor der Änderung fehlschlagend) und bringt `flutter analyze` und `flutter test` grün.
- AP2 – Vollbild nach Hintergrundwechsel (AK5–AK9): ändert `app.dart` (WidgetsBindingObserver), erweitert den Abnahmetest um Fall 2 (vor der Änderung fehlschlagend) und Fall 3 (SafeArea, besteht sofort und wirkt als Regressionsschutz), passt betroffene Bestandstests an, erzeugt betroffene Goldens in `test/ui` und `test/langsam` neu und bringt die `langsam`-Suite grün. Braucht AP1.

**10. Risiken**

- Bestehende Tests, die Lifecycle-Wechsel simulieren, erreichen nach der Änderung den Platform-Kanal ohne Mock (`MissingPluginException`) — Abhilfe: derselbe Mock-Handler in diesen Tests; Hinweis an Test.
- `main()` kann Nebenwirkungen haben (z. B. Sentry-Init), die im Widget-Test stören; der Test installiert den Mock vorher und mockt bei Bedarf weitere Kanäle, ohne Produktivcode anzufassen.
- Goldens weichen unerwartet ab (z. B. Tests, die View-Padding festnageln): Rückmeldung an Entwicklung und Design, wie in der Spezifikation vorgesehen.
- Beim Zurückkehren aus dem Hintergrund kann eine Leiste für einen Moment sichtbar sein, bevor `resumed` den Modus erneut setzt — normales Systemverhalten, kein Fehler.
