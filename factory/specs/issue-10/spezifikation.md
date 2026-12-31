## Spezifikation

### 1. Ziel
Die App soll im Spiel komplett im Vollbild laufen: Status- und Navigationsleiste bleiben weg, auch nach dem Zurückkehren aus dem Hintergrund. Das bestehende SafeArea-Layout bleibt dabei unverändert, damit nichts unter Kamera-Ausschnitt oder Gestenleiste rutscht.

### 2. Umfang
**Umfang**
- Neu: `lib/core/services/vollbild.dart` mit `Future<void> vollbildAktivieren()`.
- `lib/main.dart`: Aufruf von `vollbildAktivieren()` nach `setPreferredOrientations`.
- `app.dart`: `WidgetsBindingObserver`, der bei `AppLifecycleState.resumed` `vollbildAktivieren()` erneut aufruft.
- Neuer Abnahmetest in `test/abnahme/`, der `SystemChannels.platform` abfängt.
- Bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben; betroffene Goldens in `test/ui` und `test/langsam` neu erzeugen und ansehen.

**Nicht im Umfang**
- Neue Pakete, Material-Icons, Zeichnungen im Code.
- Entfernen von `SafeArea` in den Screens; Design- oder Layoutänderungen.
- Werte außerhalb von `lib/ui/theme.dart`; Änderungen an anderen Dateien als den genannten plus Testdateien.

### 3. Anforderungen
1. `lib/core/services/vollbild.dart` (neu) enthält `Future<void> vollbildAktivieren()` und ruft darin `SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky)` auf.
2. In `main()` wird `vollbildAktivieren()` nach `setPreferredOrientations` aufgerufen.
3. In `app.dart` wird ein `WidgetsBindingObserver` registriert (initState, Abmeldung in dispose), der bei `AppLifecycleState.resumed` `vollbildAktivieren()` erneut aufruft.
4. Alle bestehenden `SafeArea`-Widgets in den Screens bleiben unverändert erhalten.
5. Vor der Änderung wird ein Abnahmetest in `test/abnahme/` geschrieben, der `SystemChannels.platform` abfängt und das Senden von `immersiveSticky` bei Start und nach `resumed` prüft; im ersten Schritt schlägt er fehl (Reihenfolge aus dem Issue: Test → Änderung → analyse/test → Goldens neu erzeugen).
6. Bestehende Tests werden nur angepasst, wo sie das alte Verhalten festschreiben, nie abgeschwächt.
7. Betroffene Goldens in `test/ui` und `test/langsam` werden mit `flutter test --update-goldens` neu erzeugt und angesehen.
8. Keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code; geändert werden nur die in Abschnitt 2 genannten Dateien sowie Testdateien.
9. Das Verhalten gilt geräteunabhängig auf allen Android-Geräten des Projekts (Tablets und Telefone), nicht nur für das beobachtete Pixel 7 Pro.

### 4. Akzeptanzkriterien
- AK1: Beim Start sendet die App `SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky)` über den Platform-Kanal; der Abnahmetest in `test/abnahme/` fängt `SystemChannels.platform` ab und belegt das. [test]
- AK2: Status- und Navigationsleiste sind beim Start im Spiel auf dem Gerät nicht sichtbar. [manuell]
- AK3: `flutter analyze` läuft ohne Befunde. [schritt:flutter analyze]
- AK4: Die Testsuite ohne `langsam`-Tags läuft grün, inklusive der `test/ui`-Goldens. [schritt:flutter test --exclude-tags langsam]
- AK5: Bei `AppLifecycleState.resumed` wird der Immersiv-Modus erneut aktiviert; der Abnahmetest belegt das erneute Senden nach `resumed`. [test]
- AK6: Auf dem Gerät bleibt die App auch nach Wechsel in den Hintergrund und zurück im Vollbild; Status- und Navigationsleiste bleiben weg. [manuell]
- AK7: `SafeArea` ist in allen Screens weiterhin vorhanden; der Abnahmetest prüft das. [test]
- AK8: Keine Elemente liegen unter Kamera-Ausschnitt oder Gestenleiste (Querformat). [manuell]
- AK9: Betroffene Goldens in `test/ui` und `test/langsam` sind neu erzeugt; die `langsam`-Suite läuft grün. [schritt:flutter test --tags langsam]

### 5. Annahmen
- Der Abnahmetest läuft als Flutter-Widget-Test ohne Gerät oder Emulator, da die Testumgebung „keine“ ist; `SystemChannels.platform` wird per Mock-Handler abgefangen, `resumed` über `handleAppLifecycleStateChanged` ausgelöst.
- Die Goldens werden sich inhaltlich nicht ändern, weil `SafeArea` bleibt und System-Chrome in Widget-Tests nicht wirkt; neu erzeugt wird nur, wo Tests das alte Verhalten festgeschrieben hatten.
- „Nicht sichtbar auf dem Gerät“ ist nur manuell prüfbar; der automatische Gegenpart sind die Platform-Kanal-Tests (AK1, AK5).
- „Keine Elemente unter Kamera-Ausschnitt oder Gestenleiste“ wird über das weiterhin vorhandene `SafeArea` sichergestellt; automatisch geprüft wird die SafeArea-Präsenz (AK7), manuell die Lage auf dem Gerät (AK8).

### 6. Offene Punkte (blockieren nicht)
- Beobachtet auf einem Telefon (Pixel 7 Pro); die manuellen Prüfungen (AK2, AK6, AK8) sollten ergänzend auf einem Ziel-Tablet (Fire HD 10 oder Lenovo Tab M10 Plus) erfolgen.
- Zeigt die Neu-Erzeugung der Goldens unerwartete Abweichungen, geht das als Hinweis an Entwicklung und Design zurück.

### 7. Arbeitspakete
- **AP1 – Immersives Vollbild beim App-Start aktivieren**: Nach dem Start ist die App im immersiven Vollbild. Kriterien AK1–AK4, braucht keine.
- **AP2 – Vollbild nach Hintergrundwechsel wiederherstellen, SafeArea und Goldens absichern**: Nach dem Zurückkehren aus dem Hintergrund ist die App sofort wieder im Vollbild, das Layout bleibt unverändert. Kriterien AK5–AK9, braucht AP1.
