# MünzRakete – Prototyp

MünzRakete ist eine stark gamifizierte Finanzbildungs-App für Grundschulkinder
(6–10 Jahre) ohne finanzielle Vorkenntnisse: Kinder lernen den Umgang mit Geld
durch Spielen, Minispiele und Entdecken – nicht durch Lesen. Dieses Repository
enthält den **Prototypen**: den spielbaren Kern (Charaktererstellung,
Spielwelt, drei Minispiele), der Konzept und Spielgefühl prüft, bevor das
volle Konzept ausgebaut wird.

Die App ist eine Flutter-App für Android-Tablets (Fire HD 10, Lenovo Tab M10
Plus; minSdk Android 9/API 28), läuft komplett offline und speichert alles
lokal auf dem Gerät – kein Server, kein Konto, kein Internet nötig.

Seit der UI-Überholung (AP1) gilt ein zentrales Design-System
(`lib/ui/theme.dart`) mit harten Layout-Regeln: jedes interaktive Element
≥ 48×48 dp, keine überlappenden interaktiven Elemente, kein Overflow bei
1280×800 und 1920×1200 im Querformat – automatisch geprüft durch die
UI-Test-Suite (siehe unten). Die App läuft fest im Querformat (`main.dart`),
darum gibt es keine Hochformat-Prüfungen und keine Hochformat-Goldens mehr.
Seit dem Issue „Statusleiste und Benachrichtigungen bleiben im Spiel sichtbar“
(AP1, AP2) läuft die App im immersiven Vollbild: `main.dart` setzt direkt nach
der Ausrichtung und vor dem ersten Frame `SystemUiMode.immersiveSticky`
(`lib/core/services/vollbild.dart`), und `app.dart` setzt den Modus bei jeder
Rückkehr aus dem Hintergrund erneut (`WidgetsBindingObserver` bei
`AppLifecycleState.resumed`) – Status- und Navigationsleiste bleiben im Spiel
weg, auch nach einem Hintergrundwechsel; Wischen vom Rand blendet sie kurz
ein. Die `SafeArea`-Ränder in allen Screens bleiben, damit nichts unter
Kamera-Ausschnitt oder Gestenleiste rutscht.

Seit der UI-Überholung 2 (Teil 1: Fundament) trägt die App das vom Owner
freigegebene **Weltraum-Design** (Zielbilder in `docs/design/entwuerfe/`):
dunkler Weltraum-Hintergrund, halbtransparente Glas-Flächen, weiße
Haupt-Buttons mit Korallrot-Schrift, die gebündelte Schrift Poppins und
Grafiken als PNG (Münzen, Scheine, Waren, Laden, Stadt, Sparschwein, Kosmo
sowie der Charakter als PNG-Ebenen). Die Token-Namen in `lib/ui/theme.dart`
sind dieselben geblieben, nur ihre Werte haben sich geändert. Seit dem Issue
„Neue Bilder übernehmen“ (AP1, AP2) sind das App-Symbol (auf Weltraum-Violett
#3B1F8F) und die acht Münz-Bilder (realistische Euro-Münzen in echten
Größenverhältnissen) vom Owner freigegebene, byte-identisch übernommene
Grafiken; die Geldschein-Bilder sind dabei unverändert.

Die großen Grafiken – die bis zu neun Charakter-Ebenen (600×840 px) und der
Weltraum-Hintergrund (2400×2400 px) – dekodiert die App in der Größe, in der
sie auf dem Bildschirm stehen (`lib/ui/widgets/anzeige_bild.dart`, Issue
„Spielstand sicher speichern …“, AP9): weniger Grafikspeicher auf dem
Tablet, gleiche Anzeige.

Fehlerberichte: Abstürze und Fehler kann die App an den Fehlerdienst Sentry
melden (`sentry_flutter`). Das passiert nur, wenn der Bau einen gültigen
Schlüssel mitgibt (`--dart-define`, nur die Factory setzt ihn); ohne
Schlüssel – in allen Tests und lokalen Bauten – startet die App unverändert
ohne Sentry. Den Weg zum Fehlerdienst finden **nur Absturz- und
Fehlerberichte** mit technischen Daten: **keine Sitzungsverfolgung** (keine
Sitzungsmeldung beim App-Start), **keine Nutzer-, Geräte- oder
Installations-Kennung** (die App setzt keinen Nutzer, `sendDefaultPii` ist
aus), **keine persönlichen Daten** (keine Namen, Eingaben, Spielstände,
Standorte oder Bildschirmfotos). Auch Fehler, die die App bewusst abfängt
und weiterläuft (Sound, Sprachausgabe, Spielstand-Datei, Laden des
Spielstands), werden so gemeldet – siehe die Liste der Fangstellen unter
`lib/fehlerberichte.dart`. Die native Android-Seite des Pakets wird nirgends
selbst aktiviert (kein Meta-Data im App-Manifest, kein Sentry-Plugin in den
Gradle-Dateien); alles läuft über die Dart-Optionen in
`lib/fehlerberichte.dart`. Dafür deklariert die App genau eine Berechtigung:
`android.permission.INTERNET` (einziger Eintrag in
`android/app/src/main/AndroidManifest.xml`). Ohne Netz läuft die App
unverändert weiter; der Fehlerdienst wartet auf die nächste Verbindung.

## Voraussetzungen

- Flutter **stable** (getestet mit 3.50.1, Dart 3.14) – Android-Target
- Android SDK (API 28+) mit Build-Tools 36.0.0 (aapt2, zipalign, apksigner),
  JDK 17+ für den APK-Bau – auf dem Build-Runner übernimmt das
  Bootstrap-Werkzeug (siehe unten)

## Befehle

| Zweck             | Befehl                              |
| ----------------- | ----------------------------------- |
| Vorbereiten       | `flutter pub get` und `dart run tools/android_sdk_setup.dart` |
| Prüfen            | `flutter analyze` && `flutter test --exclude-tags langsam` |
| Prüfen (schnell)  | `flutter analyze` && `flutter test test/unit` |
| Prüfen (vor dem Release) | `flutter test --tags langsam` |
| Bauen (Release, Factory) | `flutter build apk --release --dart-define=FEHLERBERICHTE_DSN={fehlerberichte.dsn} --dart-define=FEHLERBERICHTE_UMGEBUNG={fehlerberichte.umgebung}` |
| Bauen (lokal, ohne Fehlerberichte) | `flutter build apk --release` |
| Abnahmetests      | `flutter test test/abnahme`         |
| Tests – normaler Lauf | `flutter test --exclude-tags langsam` |
| Tests – langsamer Lauf (vor dem Release) | `flutter test --tags langsam` |
| UI-Tests           | `flutter test test/ui`             |
| Screen-Prüfer      | `flutter test test/ui/screen_pruefer_test.dart` |
| Goldens aktualisieren | `flutter test --update-goldens test/ui` und `flutter test --update-goldens test/langsam` |
| Icon-Vordergründe ableiten (mdpi–xxhdpi aus dem freigegebenen xxxhdpi-Vordergrund) | `dart run tools/gen_icon_vordergrund.dart` |
| Sounds neu erzeugen | `dart run tools/gen_sounds.dart`  |
| Android-SDK einrichten (Runner) | `dart run tools/android_sdk_setup.dart` |

`flutter analyze` prüft seit dem Nachbericht zu Pull Request #33 nur die
Dateien der Entwicklung (`lib/`, `tool/`, `tools/`, `test/` ohne
`test/abnahme/`): Die Abnahmetests gehören der Rolle Test, die Entwicklung
darf sie nicht ändern – ein Stil-Befund dort machte den Prüfschritt rot, ohne
dass die Entwicklung ihn beheben konnte. `test/abnahme/` ist deshalb in
`analysis_options.yaml` vom Analyzer ausgenommen; die Abnahmetests kompiliert
weiterhin `flutter test test/abnahme` und zeigt Fehler dort. Einzelne Dateien
prüft die Rolle Test mit `dart analyze test/abnahme/<datei>` (ein expliziter
Dateipfad umgeht die Ausnahme).

Ergebnis des Builds: `build/app/outputs/flutter-apk/app-release.apk`
(wird über GitHub Releases als Datei ausgeliefert). Diese APK ist
**unsigniert** – der Release-Bau enthält seit dem Issue „Release-Signing aus
Secret“ keinen Schlüssel mehr; die Factory signiert sie erst beim Ausliefern
(siehe „Konfiguration und Geheimnisse“ und „Deployment“). Eine lokal
installierbare Debug-APK baut `flutter build apk --debug` (Debug-Schlüssel des
Android-SDK).

Testlauf in zwei Stufen (Issue „Testsuite verschlanken“, AP1–AP8): Das Tag
`langsam` ist in `dart_test.yaml` deklariert. `flutter test --exclude-tags
langsam` ist der normale Lauf – alle Unit- und UI-Tests, die kompakten
Abnahme-Regressionssuiten und je Screen genau ein Bildschirmfoto-Vergleich in
der Auflösung der Zielgeräte (1920×1200). `flutter test --tags langsam` führt
nur die getaggten Tests aus: die Golden-Vergleiche und Fotos in den weiteren
Auflösungen unter `test/langsam/` (vor jedem Release ausführen). Ein bloßes
`flutter test` ohne Tag-Filter läuft beides, wie bisher. Die gemessenen
Laufzeiten beider Befehle auf dem Runner stehen im Abschnitt „Laufzeiten der
Testsuite“.

`flutter test` läuft die Testdateien mit Parallelität 2 (`dart_test.yaml`
im Projektwurzel, Abschnitt Projektstruktur): Ohne Vorgabe nutzt der
Test-Runner auf einem 2-Kern-Runner nur einen Prozess (`Kerne ~/ 2` = 1)
und lässt einen Kern ungenutzt; die frühere, ungeteilte Suite (1093 Tests,
viele echte Screen-Abläufe) dauerte dort dann rund 37 Minuten (frühere Messung
mit 978 Tests), mit 2 gemessen 32:28 Minuten (2-Kern-Runner, beide Kerne
ausgelastet – eine höhere Parallelität bringt dort nichts). Auf schnelleren
Runnern lag der Lauf unter 10 Minuten (9:48, Messung der Rolle Test). Ein
explizites `-j` am Aufruf überschreibt die Datei (`flutter test -j 4`). Hinweis
für die Factory: Bricht ein `flutter test`-Schritt nach rund 25 Minuten ab, ist
das auf einem 2-Kern-Runner ein Abbruch durch die Zeitgrenze, kein Testfehler –
der Zähler steht dann ohne „-“ (z. B. `+889 ~2`). Messung vor dem Issue
„Testsuite verschlanken“ auf dem 2-Kern-Runner (1188 Tests): 26:44 min; die
aktuellen Zeiten nach der Verschlankung stehen im Abschnitt „Laufzeiten der
Testsuite“. Außerdem lastabhängig: Abnahmetests mit echter Datei-Ein-/Ausgabe
warten in festen Schleifen (`warteBis`: Pumpen + 10 ms echte Zeit je Durchlauf);
unter voller Last zweier Testdateien dauert die Zustellung eines Dateizugriffs
dort 100–200 ms, und der frühere Test `speichern_ap2_serialisiert_test.dart`
(heute in `test/abnahme/speichern_test.dart`, 23 Speichervorgänge) überschritt
dort gelegentlich sein Budget – allein lief er grün (siehe Änderungen, „AP1 –
Nachbessern zu Pull Request #62“). Messung vom 10.12. auf dem Volume des Runners
(btrfs): Das `fsync` jedes Speichervorgangs (`writeAsString(flush: true)`, in
der App bewusst für die Haltbarkeit bei Stromverlust) dauert im Median 125 ms,
in 10 % der Fälle über 750 ms und in 1 % über 1,1 s – ohne `fsync` rund 9 ms.
Der Ablauf des Tests hat 27 Speichervorgänge und dazu rund 110 weitere
Dateizugriffe; bei diesem Tempo reichte das feste Budget (3000 Durchläufe zu
etwa 10 ms) nicht immer. Das liegt am Test und seinem Runner, nicht an der
Anwendung.

Wo die Zeit hingeht (gemessen auf dem 2-Kern-Runner): `flutter test`
kompiliert jede Testdatei einzeln und nacheinander – rund 10 Sekunden je
Datei, egal ob 9 schnelle Unit-Tests oder ein ganzer Screen-Ablauf darin
stehen (drei frische Dateien: 35 s, eine davon allein: 16 s). Bei früher 86
Testdateien waren das rund 14 Minuten reiner Kompilier- und Start-Aufwand,
der auch durch Parallelität 2 nicht kürzer wird (mit `-j 6` gemessen: gleich
schnell wie `-j 2`, die Kompilierung läuft in einem Prozess). Deshalb liegen
die Unit-Tests der Entwicklung seit der Build-Reparatur in Sammeldateien
statt 30 Einzeldateien (`test/unit/`, siehe Projektstruktur), und die
Abnahmetests der sechs Bereiche sind seit AP2–AP7 des Issues „Testsuite
verschlanken“ in sechs Regressionssuiten zusammengefasst (59 statt 86
Testdateien im normalen Lauf). Seit AP6 des Issues „Spielstand sicher
speichern …“ sind die Golden-Vergleiche der Entwicklung in einer Datei
zusammengelegt (`test/ui/goldens_test.dart`); die doppelten Golden-Vergleiche
der Abnahme-Suite und ihr Abnahme-Test
`ui2_analyze_ohne_befunde_test.dart` (er startete `flutter analyze` als
Prozess) sind entfernt – Goldens liegen nur unter `test/ui/goldens/`, jeder
Screen wird genau einmal verglichen. Eine höhere Parallelität als 2 bringt auf
zwei Kernen nichts, aber auch nichts Negatives; sie ist nur für Runner mit
mehr Kernen sinnvoll (`flutter test -j 4`).

Weniger Frames je Ablauf (Build-Reparatur zum Release nach #94, dessen
`flutter test --exclude-tags langsam` das 45-Minuten-Limit des belasteten
Runners riss): Alle Tests und Helfer rufen `pumpAndSettle` mit einem Schritt
von 400 ms statt dem Standard 100 ms auf
(`pumpAndSettle(const Duration(milliseconds: 400))`) – die der Entwicklung
(`test/helfer/`, `test/ui/`, `test/unit/`, `test/langsam/`) seit der
Build-Reparatur, die 41 Abnahme-Dateien der Rolle Test seit ihrem Testlauf zu
Pull Request #95 (610 Stellen in `test/abnahme/`, keine Prüfung geändert). Ein
`pumpAndSettle()` ohne Schritt gibt es unter `test/` nicht mehr. Der Standard
pumpt für jede Animation 100 ms fake-Zeit genau einen Frame; Kosmos
Sprech-Animation dauert 2,4 s, also 26 Frames je Navigationsschritt bei 5–20 ms
je Frame. Mit 400 ms sind es 7–8 Frames mit demselben Endzustand (Timer und
Animationsende werden über die fake-Uhr weiterhin erreicht, nur Zwischenbilder
werden ausgelassen; alle Zusicherungen gelten dem Zustand nach dem Settlen).
Messung auf dem 2-Kern-Runner dieses Laufs: `test/ui` 7:42 → 4:48 min,
`test/unit` 4:08 → 2:24 min, Goldens unverändert grün. Messung der Rolle Test
auf dem belasteten Runner (Load 3,2–4,7 auf zwei Kernen, `-j 2`):
`test/abnahme` 19:47 → 14:58 min (447 Tests), übrige Suiten (`test/ui`,
`test/unit`, `test/fehlerberichte_test.dart`) 7:45 min (680 Tests) – in einem
Aufruf rund 23 min plus Kompilieren. Zweite Messung (Entwicklung, Nachbessern
zu Pull Request #95) auf demselben Runner bei Load ≈ 3,5, in fünf Aufrufen
(dreimal 15 Abnahme-Dateien, `test/unit` + `test/fehlerberichte_test.dart`,
`test/ui`): alle 1127 Tests grün in 21:50 min (`test/abnahme` 12:58, `test/ui`
6:02, `test/unit` + `test/fehlerberichte_test.dart` 2:50); unbelastet nicht
gemessen. Dritte Messung (Rolle Test, Testlauf zu Pull Request #95 auf dem
Endstand, Load 5–11, zwei Aufrufe): `test/abnahme` 15:43 min (447 Tests grün),
`test/ui` + `test/unit` + `test/fehlerberichte_test.dart` 14:31 min (rund 680
Tests grün) – rund 30 min unter dieser Last, also unter dem 45-Minuten-Limit
des Release-Schritts; das Reißen des Limits beim Release nach #94 traf den
Stand vor dieser Umstellung. Die größte Zeit bleibt im ersten Aufbau jedes
Screens (60–330 ms je Frame) und im Kaltstart jeder Testdatei; die größten
Einzelblöcke (`ui2t3_ap3_overlay_screens` 140 s für 3 Tests, `speichern` 120 s,
`ui2t2_ap9` 106 s, `ui2t2_ap1_screen_pruefer` 100 s) sind 7-Größen-Schleifen
mit App-Neustarts, die sich ohne Schwächung nicht weiter kürzen lassen.

Messung zum Nachbessern von Pull Request #105 (Issue „Release-Signing aus
Secret“, AP1; 2-Kern-Runner mit Celeron J4025, unbelastet, `-j 2`): `flutter
test test/abnahme` in vier Aufrufen 17:49 min Testzeit für 504 Tests, alle
grün (`ui2t3_ap3_overlay_screens` allein 1:30 min für drei Tests) – in einem
Aufruf rund 18 min, also über dem 15-Minuten-Ziel der Factory für diesen
Schritt. Eine höhere Parallelität bringt nichts (`-j 4` auf den 18 Dateien
von `ui2t2_ap6_auswahl_lesbar` bis `welten_ap6_raketenteile`: 8:51 statt
8:08 min, gleiche CPU-Zeit); die Zeit liegt in den Screen-Abläufen der
Abnahme-Suite selbst, nicht im Bau (Kompilieren und Start einer Datei: wenige
Sekunden, im Lauf anderer Dateien versteckt).

Fehlerberichte: Die Bau-Befehle der Factory setzen den Schlüssel des
Fehlerdienstes und die Umgebung per `--dart-define` (Platzhalter
`{fehlerberichte.dsn}` / `{fehlerberichte.umgebung}`, siehe „Konfiguration
und Geheimnisse“). Ein lokaler Bau ohne diese Schalter enthält keinen
Schlüssel – die App startet dann genau wie bisher und meldet nichts.

### Android-SDK auf dem Build-Runner einrichten (Bootstrap)

Der Build-Runner (self-hosted, `nas-runner-1`) liefert Flutter, den
Gradle-/Pub-Cache (`/data/caches`) und ein JDK 17 mit, aber **kein
Android-SDK**. `flutter build apk --release` bricht dann mit
„`[!] No Android SDK found`" ab. Die Factory ruft deshalb vor jedem Bau
automatisch auf (Schritt „vorbereiten“ der Projekt-Konfiguration):

```bash
dart run tools/android_sdk_setup.dart
```

Das Werkzeug lädt fehlende Komponenten, überspringt vorhandene und meldet
SDK und JDK selbst per `flutter config` an. Ein manueller Schritt ist nicht nötig.

`tools/android_sdk_setup.dart` lädt cmdline-tools, platform-tools,
Plattform 36 und Build-Tools 36.0.0 direkt von
`https://dl.google.com/android/repository/`, entpackt sie unter
`$RUNNER_TOOL_CACHE/android-sdk` und akzeptiert die SDK-Lizenzen
(öffentliche Prüfsummen, keine Geheimnisse). Es ist idempotent – bereits
installierte Komponenten werden übersprungen. Das NDK
(`28.2.13676358`, von Flutter vorgegeben), Plattform 35 und CMake
installiert der erste Build über die Android-CLI selbst mit, sofern die
Lizenzen akzeptiert sind (einmalig gut 3 GiB zusätzlich unter
`$RUNNER_TOOL_CACHE/android-sdk/`). Die Dev-Abhängigkeit `archive`
(reines Dart, pub.dev) braucht nur dieses Werkzeug zum Entpacken.
`flutter config` speichert SDK- und JDK-Pfad im Runner-Benutzerprofil; nach
einem Verlust des Profils stellt der nächste Lauf ihn automatisch wieder her (Java
liegt auf dem Runner nicht im `PATH`, deshalb der `--jdk-dir`-Eintrag).

Der letzte Schritt des Werkzeugs verlinkt das SDK zusätzlich an den
Standardpfad `/usr/local/lib/android/sdk` (Symlink, angelegt mit `sudo -n`,
weil `/usr/local/lib` root-owned ist). Grund: Die Werks-Artefaktprüfung der
Deploy-Pipeline (`apk/minsdk`, `apk/icon` in `pruefungen/lib.sh`) sucht
ihr aapt2 ausschließlich unter
`${ANDROID_HOME:-/usr/local/lib/android/sdk}/build-tools/*/aapt2` – nicht
im `PATH` und nicht über den `flutter config`-Eintrag, unter dem der Build
läuft. Ohne den Symlink baut `flutter build apk --release` also durch,
aber die Prüfung bricht mit „aapt2 nicht gefunden (kein Android-SDK auf
dem Runner)“ ab und der Deploy wird rot. Das Werkzeug meldet am Ende den
erreichten aapt2-Pfad und beendet sich mit Exit-Code 1, wenn der Pfad
nicht erreichbar ist (bei einem Verlust des Runner-Zustands also einfach
Werkzeug und `flutter config` erneut ausführen).

Der Release-Bau ist der Standard-Gradle-Bau von Flutter (kein eigener
Nachbearbeitungsschritt); aapt2 braucht außer der Werks-Prüfung nur AGP selbst,
zipalign (Build-Tools 36.0.0) läuft als Teil des Gradle-Baus. apksigner
signiert die Release-APK seit dem Issue „Release-Signing aus Secret“ nicht
mehr: Der `release`-Typ in `android/app/build.gradle.kts` hat keine
Signierungskonfiguration, AGP schreibt die Ausgabe als
`build/app/outputs/apk/release/app-release-unsigned.apk`, und das
Flutter-Gradle-Plugin legt sie unverändert als
`build/app/outputs/flutter-apk/app-release.apk` ab (gemessen: kein APK Signing
Block in der Datei). Die Signatur bekommt die APK erst beim Ausliefern von der
Factory.

### UI-Tests und Golden-Tests lokal ausführen

Die UI-Qualitätssicherung liegt in `test/ui/` (Helfer in
`test/ui/helpers/ui_checks.dart`) und prüft je Screen auf der kleinsten und
größten Zielauflösung im Querformat (1280×800, 1920×1200; die Größen stehen
in `test/helfer/pruefgroessen.dart`, seit AP7 des Issues „Spielstand sicher
speichern …“ nur Querformat):

1. **Bedienbarkeit:** jedes interaktive Element existiert, ist an seiner
   Mitte treffbar (nicht verdeckt) und mindestens 48×48 dp groß – die
   Mindestgröße kommt aus `AppTouch.min` in `lib/ui/theme.dart`. In den
   Minispielen gelten strengere Maße: Zieh-Objekte ≥ 64 dp
   (`AppTouch.ziehObjekt`), Ziel-Boxen ≥ 96×96 dp (`AppTouch.zielBox`).
2. **Keine Überlappung:** paarweiser Rect-Intersect-Check der globalen
   Bounding-Boxes aller interaktiven Elemente eines Screens.
3. **Kein Overflow:** der `LayoutWaechter` fängt `RenderFlex overflowed` und
   jede Layout-Exception während des Pumpens ab und reicht sie zugleich an
   `flutter_test` weiter – ein gescheitertes `expect` im Test fällt sofort
   mit seiner Meldung auf, statt bis zum Timeout zu laufen (seit AP8 der
   UI-Überholung 2, Teil 2).
4. **Goldens:** Screenshot-Vergleich je Auflösung nach fester
   Animationsphase (`pumpeFuerGolden`); Basisbilder liegen in
   `test/ui/goldens/` und sind committet. Je Screen vergleicht der normale
   Lauf (`flutter test --exclude-tags langsam`) das Golden in 1920×1200,
   der langsame Lauf (`flutter test --tags langsam`, nur vor dem Release)
   das in 1280×800 aus `test/langsam/` (Issue „Testsuite verschlanken“,
   AP1). Die Goldens zeigen die App, wie
   sie wirklich aussieht: `test/flutter_test_config.dart` lädt vor jedem
   Test die gebündelte Schrift Poppins und die Material-Icons in den
   Test-Runner (sonst rendert `flutter test` Text als Balken; die Icons
   braucht nur noch ein Test-Piktogramm, die App selbst zeigt eigene
   Symbole als PNG über `SymbolBild`), und
   `pumpeFuerGolden` löst die PNG-Grafiken (`Image.asset`) im echten
   Event-Loop auf, bevor der Screenshot entsteht. Fehlt eine Schriftdatei,
   wird der gesamte Testlauf rot.
5. **Theme-Zentralität** (AP6): `test/ui/design_system_test.dart` (Gruppe
   „Kriterium 18: Screen-Gruppen unter dem zentralen ThemeData“, früher
   `theme_zentralitaet_test.dart`)
   öffnet alle fünf Screen-Gruppen über den echten Ablauf und prüft, dass
   das wirksame ThemeData in allen Token-Feldern (Farben, Flächen, Text,
   Button-Minima aus `AppTouch`) dem zentralen `buildAppTheme()` aus
   `lib/ui/theme.dart` entspricht – kein Screen setzt ein eigenes Theme.
6. **Gebündelte Assets** (UI-Überholung 2): `test/unit/services_test.dart`
   (Funktion `gruppeAssetsGebuendelt`, früher `assets_gebuendelt_test.dart`)
   prüft, dass jede Datei unter `assets/` im Asset-Manifest steht, lädt und
   das Format ihrer Endung hat, dass Poppins mit 400/500/700 gebündelt ist
   und dass Text wirklich proportional in Poppins rendert (kein Fallback).
   Dazu die Gruppe „Gebündelte Grafiken ohne verwaiste Scheine“ (AP8 des
   Issues „Spielstand sicher speichern …“): Im Projekt liegen genau die
   Schein-Grafiken, die das Spiel anfordert (5, 10, 20 €), jedes Geldstück
   zeigt eine vorhandene Datei, die drei ungenutzten Scheine (50, 100,
   200 €) fehlen im Projekt und in `pubspec.yaml`, und unter
   `assets/images/symbole/` liegt genau eine Datei je Symbol.
7. **Screen-Prüfer** (UI-Überholung 2, Teil 2 – AP1): der Helfer
   `test/helfer/screen_pruefer.dart` geht nach `pumpAndSettle` die
   Render-Objekte eines Screens durch und meldet fünf Fehlerklassen als
   Befund-Liste: Fehlerstil (Unterstrich, kein `Material`-Vorfahre), Umbruch
   mitten im Wort (Cursor-Position je Zeichen), abgeschnittener Text
   (`didExceedMaxLines` – die Meldung unterscheidet die Zeilengrenze durch
   `maxLines` von einer Zeile, die breiter als die Box ist; dazu Zeile
   breiter als die Box im Auswahl-Rechteck; seit AP9 auch ein Text, dessen
   sichtbares Rechteck kleiner ist als er selbst – ein ausschneidender
   Vorfahre oder der Bildschirmrand verdeckt ein Stück), Überlappung
   sichtbarer Texte/Bilder/Flächen/Knöpfe (Rechtecke inkl.
   FittedBox-Skalierung, Ausnahmen: Vorfahren-Beziehung, Bild-Ebenen in
   derselben Fläche, Dialog über dem Abdunkler) und Abstand getrennter
   Blöcke unter 12 dp (Ausnahme: innerhalb derselben Karte). `screenFaelle()`
   zählt die Screens auf: feste Screens, jeder Ort aus der Place-Registry,
   jedes Minispiel aus der Minigame-Registry, Belohnungs-Dialog und
   Level-Feier – und seit AP9 die Zwischenstände über feste Abläufe in
   `test/ui/helpers/spiel_oeffnen.dart` (Spielwelt mit Level 13 · 95/100 XP
   und 123,45 €, Garderobe freigeschaltet und mit angezogenem Zauberhut,
   Bank mit leerem Geldsack und mit viel Geld, Sparziel-Feier als modaler
   Dialog, Geldstadt mit Regal-Fächern und mit Tipp nach falscher Kiste,
   Einkaufsladen mit gewählter Ware und in der Wechselgeld-Phase,
   Sparabenteuer mit Fortschritt und mit Tipp nach abgelehnter Münze). Die
   Prüfgrößen stehen zentral in `test/helfer/pruefgroessen.dart`.
   `test/ui/screen_pruefer_test.dart` läuft mit
   `flutter test test/ui/screen_pruefer_test.dart` und besteht aus zwei
   Teilen: dem **Rohnachweis** (ein künstlicher Screen mit
   jedem der fünf Fehler wird erkannt, ein sauberer nicht) und dem **Lauf
   über alle echten Screens in allen Prüfgrößen (beide Querformat)** nach
   Ende aller
   Animationen – ein neuer Screen aus der Registry wird automatisch
   mitgeprüft. Jeder Lauf wird mit `test/helfer/bekannte_befunde.dart`
   abgeglichen, die Liste darf nur schrumpfen: Ein Befund, der nicht in der
   Liste steht, ist rot (beheben oder mit Grund eintragen); ein Eintrag, der
   nicht mehr auftritt, ebenso (dann entfernen); Fehlerstil und fehlender
   `Material`-Vorfahre sind nie erlaubt, auch nicht per Liste. Die Liste
   besteht aus `ausnahmen` (bewusste Stapelungen innerhalb eines Bausteins,
   gelten auf jedem Screen) und `bekannteBefunde` (offene Fehler je Screen
   mit Grund und dem Paket, das sie behebt) – `bekannteBefunde` ist seit AP9
   leer. Die Befund-Schlüssel sind stabil (App-Keys, Bild-Dateien,
   Textanfänge; Flutter-interne Keys tauchen nicht auf), der Test druckt
   neue Schlüssel bei Bedarf als Quelltext zum Kopieren.
8. **Erweiterter Layout-Check** (UI-Überholung 2, Teil 3 – AP4): der Helfer
   `test/helfer/layout_check.dart` prüft zusätzlich zu den interaktiven
   Elementen auch **nicht bedienbare** Elemente (Hinweis-Leiste, Rakete samt
   animierter Grafik, Fortschritts-Chip, HUD-Chips, Sparziel-Anzeige,
   Aufgabentext) gegen alle Kisten/Fächer, alle bedienbaren Elemente und
   ineinander; er meldet ein Kisten-Raster, das nicht oberhalb der
   Hinweis-Leiste endet, Elemente außerhalb der Safe Area und verdeckte
   Bedienelemente. Bei offenem Dialog (Ergebnis-Dialog „Geschafft!“,
   Sparziel-Feier, Level-Feier, Material-`Dialog`) prüft er den
   **Dialog-Überlauf** (obere Kante ≥ oberes Inset, untere Kante ≤
   Screen-Höhe − unteres Inset, seitliche Insets), alle Dialog-Inhalte
   innerhalb von Karte und Dialog, die Lage der Rakete (vollständig im Dialog,
   vollständig in oder außerhalb der Karte, nie halb dahinter, nie in der
   Statusleiste), Scrollables im Dialog und die **Maske** per Hit-Test
   (Knöpfe treffbar, Hintergrund gesperrt, Tipp neben dem Dialog trifft kein
   Hintergrund-Element). Die Rechteck-Funktionen sind pure Funktionen
   (Unit-Tests in `test/unit/widgets_test.dart`, Gruppe „Layout-Check“);
   Gegenproben am Widget-Baum – Leiste über Kisten, Rakete und Chip über einer
   Kiste, Dialog bündig am Home-Balken bzw. über den Rand, Rakete halb hinter
   der Karte, defekte Maske – müssen anschlagen
   (`test/ui/layout_check_test.dart`). Der Check läuft in allen Golden-Tests
   der Entwicklung (`test/ui/goldens_test.dart`,
   `test/langsam/goldens_langsam_test.dart`, Spielwelt-Golden) ohne Befund.
   Die Prüfgrößen stehen in `test/helfer/pruefgroessen.dart`: die beiden
   Tablet-Größen `pruefgroessen` (1280×800, 1920×1200, unverändert), dazu
   neu `phoneQuerGroessen` (844×390, 926×428, 736×414 dp mit
   Safe-Area-Insets `phoneQuerSafeAreaInsets` = 47/24/47/34 dp) und
   `alleQuerPruefgroessen`; in `layout_check.dart` steht die Liste aller
   sieben Prüfgrößen `siebenPruefgroessen` (vier Tablet-Größen mit
   Systemleisten 32/48 dp plus die drei Phone-Quer-Größen) samt
   `setzePruefViewport` zum Einstellen von Größe und Insets.

Die Rolle Test pflegt dieselben Prüfungen zusätzlich als Abnahmetests in
`test/abnahme/`; beide Suiten laufen mit `flutter test` bzw.
`flutter test test/abnahme` mit. Die Vergleichsbilder (Goldens) liegen im
ganzen Projekt nur unter `test/ui/goldens/` (Issue „Spielstand sicher
speichern …“, AP6): Jeder Screen wird in der Suite der Entwicklung je
Prüfgröße genau einmal gerendert und verglichen – seit AP1 des Issues
„Testsuite verschlanken“ das 1920×1200-Golden im normalen Lauf, das
1280×800-Golden im langsamen Lauf; die Abnahme-Suite vergleicht keine Goldens
mehr (ihre Ablauf-, Layout- und Sentry-Prüfungen bleiben). Struktur-Tests
sehen das am Projekt nach, wie es im Branch liegt. `test/ui/goldens_test.dart`
hält die Suite der Entwicklung fest: kein zweiter Golden-Ordner und keine
PNG unter `test/` außerhalb von `test/ui/goldens/`, jede Golden-Datei gehört
zu genau einem laufenden Vergleich der Entwicklung, keine Golden-Referenz
ins Leere, und kein Test der Entwicklung startet `flutter analyze` als
Prozess (die Factory führt den Analyzer separat aus).
`test/abnahme/testsuite_ap6_goldens_eine_stelle_test.dart` prüft
projektweit eine Golden-Stelle, keine byte-identischen Doppelten und genau
einen Vergleich je Golden-Datei;
`test/abnahme/testsuite_ap6_kein_analyze_test.dart`, dass keine Dart-Datei
unter `test/` den Analyzer als Prozess startet. Die früheren Abnahme-Goldens
unter `test/abnahme/goldens/` (34 Dateien, 22 davon byte-identisch mit
denen unter `test/ui/goldens/`) und der Abnahme-Test
`ui2_analyze_ohne_befunde_test.dart` sind entfernt.

Nach einer beabsichtigten optischen Änderung die Basisbilder neu erzeugen
(eine Suite, beide Prüfgrößen):

```bash
flutter test --update-goldens test/ui
flutter test --update-goldens test/langsam
```

Danach `flutter test` – ein Versehens (Überlappung, verdecktes Element,
zu kleines Touch-Target, Overflow, unerwartete Optik-Änderung) wird rot.
Goldens sind umgebungsabhängig (Fonts, Renderer): sie werden ausschließlich
in der Werksumgebung erzeugt und committet, in der auch geprüft wird.

**Stand der Goldens (aktuell):** Die Vergleichsbilder liegen unter
`test/ui/goldens/` – 45 Dateien, alle im Querformat: je Screen und Größe ein
Bild in 1280×800 und 1920×1200 (36 Dateien für 18 Screens; seit AP1 des
Issues „Testsuite verschlanken“ auch die Sparziel-Feier und die Level-Feier;
seit AP3 des Issues „Sparziel bleibt nach der Feier bei 5 €“ die
Sparziel-Feier über einem Stand über dem Ziel mit geklemmter Anzeige
`bank_feier_klemme_quer_<größe>.png` und die Bank mit dem neuen Ziel nach der
Feier `bank_neues_ziel_quer_<größe>.png`) plus
seit AP4 des Issues „UI-Überholung 2 – Teil 3“ je drei Phone-Quer-Goldens
(844×390, 926×428, 736×414 dp mit Safe-Area-Insets 47/24/34 dp) für „Münzen
sortieren“ (`minispiel_geldstadt_quer_<größe>.png`, vier Kisten) und den
Ergebnis-Dialog „Geschafft!“ (`belohnung_quer_<größe>.png`) plus seit AP1 des
Issues „Alters-Dialog im Querformat“ je drei Goldens in 1280×800, 1920×1200
und 2576×1189 für den Alters-Dialog (`alters_dialog_quer_<größe>.png`) und
den Charakterbogen (`charakterbogen_quer_<größe>.png`).
Je Screen wird in jeder Prüfgröße genau einmal verglichen, in zwei Läufen
(dasselbe Issue, AP1): Der normale Lauf (`flutter test --exclude-tags
langsam`) vergleicht je Screen ein Golden in der Auflösung der Zielgeräte
(1920×1200) – die Spielwelt-Dateien `welt_quer_1920x1200.png` in
`test/ui/welt_screen_ui_test.dart`, die übrigen in `test/ui/goldens_test.dart`.
Die Vergleiche in 1280×800 tragen das Tag `langsam` und liegen in
`test/langsam/goldens_langsam_test.dart`; sie laufen nur im langsamen Lauf
(`flutter test --tags langsam`). Seit AP7 des Issues
„Spielstand sicher speichern …“ sind die 20 Hochformat-Goldens entfernt und
die beiden Feiern liegen statt in 800×1280 in 1280×800 vor
(`bank_feier_quer_1280x800.png`, `levelup_feier_quer_1280x800.png`). Seit AP6
des Issues
„Spielstand sicher speichern, Fehlerberichte schlanker, Tests schneller“
zeigt `minispiel_auswahl_*` den ganzen Ort Geldstadt (vier byte-identisch
aus der Abnahme-Suite übernommene Bilder; vorher nur die einzelne
Auswahl-Karte – der Test öffnet jetzt den Ort über den echten Ablauf). Im
selben Paket hat die Rolle Test die Abnahme-Goldens unter
`test/abnahme/goldens/` mitsamt ihren Vergleichen entfernt (34 Dateien: 22
byte-identische Doppelten der UI-Goldens – Bank mit Sparziel-Feier,
Belohnung, Level-Feier und die drei Minispiele – sowie `spielwelt_*` und
`charakter_*`, die denselben Screen wie `welt_*` und `charakter_*` unter
`test/ui/goldens/` in einem zweiten Stand zeigten). Dieser Zweit-Stand von
Spielwelt (andere Frisur) und Garderobe („alles gesperrt“ statt Level 2)
ist seit dem Zusammenlegen nur noch über die Widget-Prüfungen der
Abnahme-Tests abgedeckt, nicht mehr pixelweise; das Verzeichnis
`test/abnahme/goldens/` gibt es nicht mehr.

Seit AP9 des Issues „Spielstand sicher speichern …“ (Bilder in Anzeigegröße
dekodieren, `lib/ui/widgets/anzeige_bild.dart`) sind alle 22 Goldens unter
`test/ui/goldens/` mit `flutter test --update-goldens test/ui` neu erzeugt.
Grund: Die Charakter-Ebenen und der Weltraum-Hintergrund (auf jedem Screen)
werden jetzt direkt in Anzeigegröße dekodiert statt voll dekodiert und beim
Zeichnen verkleinert; die beiden Wege skalieren leicht unterschiedlich, daher
wichen vorher rund 1–4 % der Pixel je Bild ab – laut Differenzbildern nur
Kanten der Figuren, Sterne und das JPEG-Rauschen des Hintergrunds, ohne
Versatz, ohne fehlendes oder verschobenes Element. Layout, Inhalte und
Optik sind unverändert; im Vergleichsmodus sind alle Goldens grün.

**Verlauf der Golden-Suiten (UI-Überholung 2; die Abnahme-Goldens unter
`test/abnahme/goldens/` gibt es seit AP6 des Issues „Spielstand sicher
speichern …“ nicht mehr):** Die 42
Goldens unter
`test/ui/goldens/` (34 Screen-Goldens plus acht Start-Screen-Goldens seit
AP10) und die früheren 34 Abnahme-Goldens unter `test/abnahme/goldens/`
zeigten das Weltraum-Design (echte Schrift und aufgelöste Grafiken); die
Abnahme-Basisbilder hat die Rolle Test mit `flutter test --update-goldens
test/abnahme` neu erzeugt (PR #25), die Spielwelt- und Level-Feier-Goldens
nach AP2 noch einmal (PR #31). Seit AP3 (Teil 2) ist die Kosmo-Leiste auf
allen Screens mit Kosmo über die volle Breite gezogen; die 30 betroffenen
Goldens unter `test/ui/goldens/` sind neu erzeugt (alle außer
`minispiel_auswahl_*.png`, die nur die Auswahl-Karte zeigen), die 34
Abnahme-Goldens unter `test/abnahme/goldens/` (alle mit Kosmo-Leiste) hat die
Rolle Test in PR #32 ebenfalls neu erzeugt. Seit AP4 (Teil 2) ist
`test/ui/goldens/levelup_feier_hoch_800x1280.png` neu erzeugt (deckende
Feier-Karte, Rakete nach dem Flug außerhalb des Bilds); das Abnahme-Golden
`test/abnahme/goldens/levelup_feier_hoch_800x1280.png` hat die Rolle Test in
PR #35 nachgezogen. Seit AP5 (Teil 2) sind die vier
`test/ui/goldens/belohnung_*.png` neu erzeugt (deckende Belohnungs-Karte,
Kosmo 12 dp über der Karte); die vier Abnahme-Goldens
`test/abnahme/goldens/belohnung_*.png` hat die Rolle Test in PR #36
nachgezogen. Die Charakter-Erstellung (AP6, Teil 2) hatte bis AP10 in keiner
Suite ein Golden (bisher zeigte keine Suite den Start-Screen) – ihre Goldens
stehen seit AP10 unter `start_erstellung_*.png` (siehe unten). Seit AP7
(Teil 2) sind die vier `test/ui/goldens/charakter_*.png`
neu erzeugt (Garderobe mit Kopf-Reihe „Ohne“, „Zauberhut“, „Kappe“,
„Sternbrille“, ohne Kleiderbügel-Feld); die vier Abnahme-Goldens
`test/abnahme/goldens/charakter_*.png` hat die Rolle Test in PR #38
nachgezogen. Seit AP8 (Teil 2) sind die `test/ui/goldens/welt_*.png` (neuer
Fortschritts-Chip im HUD, 12 dp zwischen Charakter-Mini und
Garderoben-Knopf), `test/ui/goldens/bank_*.png` (12 dp zwischen Startkarte
und Kosmo-Leiste, Kopfzeile und Fußzeile),
`levelup_feier_hoch_800x1280.png` (HUD) und `minispiel_geldstadt_*.png`
(Kisten gleich groß in einer Reihe, auch quer) neu erzeugt; die 14
Abnahme-Goldens `spielwelt_*.png`, `bank_*.png` (mit
`bank_feier_hoch_800x1280.png`), `levelup_feier_hoch_800x1280.png` und
`minispiel_geldstadt_*.png` hat die Rolle Test in PR #39 nachgezogen. Seit
der HUD-Korrektur in PR #40 (12 dp zwischen den HUD-Chips) sind die fünf
`test/ui/goldens/` mit HUD (`welt_*.png`, `levelup_feier_hoch_800x1280.png`)
erneut neu erzeugt; die fünf Abnahme-Goldens mit HUD
(`spielwelt_*.png`, `levelup_feier_hoch_800x1280.png`) hat die Rolle Test in
PR #40 ebenfalls neu erzeugt. Seit AP9 (Teil 2) sind die vier
`test/ui/goldens/minispiel_sparabenteuer_*.png` neu erzeugt (Rest-Betrag
„noch … €“ der Sparziel-Karte in Weiß statt Primärfarbe); die vier
Abnahme-Goldens `test/abnahme/goldens/minispiel_sparabenteuer_*.png` hat die
Rolle Test in PR #41 nachgezogen. Seit AP10 (Teil 2) kommen acht Goldens der
beiden Start-Screen-Zustände dazu (`test/ui/goldens/start_erstellung_*.png`
für die Charakter-Erstellung beim ersten Start, `start_begruessung_*.png` für
den Start mit Spielstand – bisher zeigte keine Suite den Start-Screen), und
alle 42 UI-Goldens sind mit `flutter test --update-goldens test/ui` auf dem
Stand von `main` neu erzeugt (die 34 bestehenden ohne eine Änderung). Seit
der Review-Nachbesserung zu AP10 (PR #42) steht die Garderobe im Hochformat
im Verhältnis 2 : 3 (Vorschau : Kopf-Reihe, Entwurf `10_ankleide_hoch`) mit
gewachsenen Kacheln; deshalb sind die zwei
`test/ui/goldens/charakter_hoch_{800x1280,1200x1920}.png` neu erzeugt, die
beiden Quer-Goldens `charakter_quer_*.png` sind unverändert. Die zwei
Abnahme-Goldens `test/abnahme/goldens/charakter_hoch_*.png` zeigten damals
noch den Stand davor (in PR #42 zum Nachziehen gebeten, mit PR #50
nachgezogen – siehe unten); damit zeigten alle 42 UI-Goldens den aktuellen
Stand. Seit
AP1 des Issues „Kosmo überlappen interaktive Elemente“ (Kosmo im Ort in der
reservierten Fläche statt Overlay) hat die Rolle Test die vier Abnahme-Goldens
`test/abnahme/goldens/minispiel_auswahl_*.png` (Ort Geldstadt ganz, jetzt mit
Kosmo in Fußzeile bzw. Seitenpalte) in PR #47 neu erzeugt und den Abnahme-Test
`ui2t2_ap3_kosmo_blase_test.dart` an die Seitenpalte angepasst. Die UI-Goldens
`minispiel_auswahl_*.png` zeigten damals nur die Auswahl-Karte und waren
unverändert (seit AP6 des Issues „Spielstand sicher speichern …“ zeigen sie
den ganzen Ort, siehe oben). Fotos der Orte mit mehrzeiligem Kosmo-Text
schreibt `test/ui/orte_kosmo_frei_test.dart` nach
`build/abnahme-bilder/ap1-ort_<ort>_<viewport>.png` (nicht committet): im
normalen Lauf das im Viewport der Zielgeräte (`quer_1920x1200`); die drei
weiteren Viewports (Hochformat, 1280×800) nur im langsamen Lauf aus
`test/langsam/kosmo_fotos_langsam_test.dart` (Issue „Testsuite
verschlanken“, AP1). Seit
AP2 des Issues liegt Kosmo auch in den Minispielen in der reservierten
Fläche (Fußzeile mit Demo links bzw. Seitenpalte).
**Nachtrag AP2 (PR #50):** Die committeten Goldens zeigten den Weltraum-
Hintergrund gestreckt (`BoxFit.fill`-Geometrie), die App zeichnet ihn mit
`BoxFit.cover` – deshalb passten *alle* Goldens (auch unveränderte Screens
wie `start_*`, Vordergrund pixelgleich, nur der Hintergrund anders) nicht
mehr; das war keine abweichende Rendering-Umgebung. Alle 42 UI-Goldens unter
`test/ui/goldens/` sind deshalb mit `flutter test --update-goldens test/ui`
neu erzeugt (38 geänderte Bilder; `minispiel_auswahl_*` ohne Hintergrund
unverändert). Zusätzlich lädt das Leuchtpodest der Charakter-Vorschau
(`podest.png`, Dekorationsbild) sein Asset jetzt vor (`precacheImage`), damit
es schon im ersten Bild steht – der Abnahme-Test `sentry_ap1_startbildschirm_
wie_zuvor_test.dart` (echter Einstieg `main()`) fing vorher den ersten Frame
ohne Podest ein. Die 16 UI-Goldens `minispiel_{geldstadt,einkaufsladen,
sparabenteuer}_*.png` und `belohnung_*.png` zeigen damit die reservierte
Kosmo-Fläche. Die Abnahme-Goldens unter `test/abnahme/goldens/` hat die
Rolle Test in PR #50 alle neu erzeugt (Minispiele, Auswahl-Karte, Belohnung,
`levelup_feier_hoch_800x1280` sowie die 13 mit Hintergrund `spielwelt_*`,
`charakter_*`, `bank_*`, `bank_feier_hoch_800x1280`); sie liefen im
Vergleichsmodus grün. Der Abnahme-Test `test/abnahme/ui2t2_ap5_belohnung_
deckt_ab_test.dart` war auf schnellen Runnern rot, weil die „ohne“-Aufnahme
entstand, bevor der Weltraum-Hintergrund dekodiert war (immer die erste
Prüfgröße der Datei; App-Code in Ordnung); die Rolle Test hat ihn in PR #50 um
`await bilderAufloesen(tester);` vor der Aufnahme ergänzt – Erwartungen
unverändert. Fotos der Minispiele
mit mehrzeiligem Kosmo-Text schreibt
`test/ui/minispiele_kosmo_frei_test.dart` nach
`build/abnahme-bilder/ap2-minispiel_<ort>_<viewport>.png` (nicht
committet): im normalen Lauf das im Viewport der Zielgeräte
(`quer_1920x1200`); die drei weiteren Viewports (Hochformat, 1280×800) nur
im langsamen Lauf aus `test/langsam/kosmo_fotos_langsam_test.dart` (Issue
„Testsuite verschlanken“, AP1).

### Stichprobe auf dem Fire HD 10 (Owner, nach dem Release)

Die automatisierten Tests decken Layout-Regeln und Optik ab; die Stichprobe
auf dem Gerät prüft das, was nur auf echter Hardware sichtbar ist
(Reaktionszeit, Lesbarkeit, Sprachausgabe). Vorbereitung (AP6):

1. Aktuelles Release-APK (`build/app/outputs/flutter-apk/app-release.apk`,
   aus der GitHub Release) auf das Tablet laden und installieren.
2. Gerät um 90° drehen und jeden Schritt in **beiden** Orientierungen
   wiederholen (Auto-Rotation aktivieren oder App neu starten).
3. Schritt für Schritt durchgehen:
   - Charaktererstellung abschließen (erster Start)
   - Spielwelt-Übersicht: alle Orts-Kacheln antipppen
   - Minispiele: Geldstadt sortieren, Einkaufsladen bezahlen, Sparabenteuer
     werfen – je eine Runde bis zur Belohnungs-Karte spielen, „Nochmal“ und
     „Weiter“ antipppen
   - Garderobe: Outfit anlegen und ablegen
   - Bank: Münzeinzahlung, Sparziel-Feier bestätigen
   - Level-Feier in der Spielwelt bestätigen (nach genug XP)
4. Dabei prüfen: Jeder Button ist sichtbar, nicht verdeckt und beim ersten
   Tap bedienbar; nichts überlappt; nichts läuft aus dem Bildschirm;
   Vorlesefunktion und Sounds kommen durch.
5. Schärfe der Bilder (seit AP9 des Issues „Spielstand sicher speichern …“
   dekodiert die App Charakter-Ebenen und Weltraum-Hintergrund in
   Anzeigegröße): Die Figur in der Charaktererstellung und in der Garderobe,
   die kleine Figur in der Spielwelt und der Weltraum-Hintergrund sind in
   Spielgröße scharf, ohne sichtbare Verwaschung.
6. Phone im Querformat (UI-Überholung 2, Teil 3 – AK12, z. B. 844×390 /
   926×428 / 736×414 dp mit Statusleiste und Home-Balken): In „Münzen
   sortieren“ (vier Kisten) überdeckt die Hinweis-Leiste keine Kiste, Rakete
   und Fortschritts-Chip überlappen nichts, der Aufgabentext im Header ist
   vollständig lesbar; der Ergebnis-Dialog „Geschafft!“ ist mit Sternen,
   XP-/Geld-Chips, Rakete, „Nochmal“ und „Weiter!“ komplett innerhalb der
   Safe Area sichtbar und ohne Scrollen bedienbar; Spielwelt, Orte,
   Einkaufen, Sparabenteuer, Bank und Garderobe bleiben ebenfalls ohne
   Überlappung und ohne Scrollzwang.

## Laufzeiten der Testsuite

Gemessen am 17.12.2026 (`2026-12-17`) auf dem Factory-Runner (Linux, zwei
Kerne, Parallelität 2 laut `dart_test.yaml`) auf dem Stand nach dem Merge von
`main` (Issues #84–#94) nach Abschluss aller Konsolidierungen (AP1–AP7; 33
entfernte Abnahmetest-Dateien in sechs Regressionssuiten verdichtet, weitere
Auflösungen unter `test/langsam/` mit Tag `langsam`, alle Unit-Tests
unverändert vollständig). Der normale Lauf umfasst 68 Testdateien (45
Abnahme-, 15 UI- und 7 Unit-Dateien sowie `test/fehlerberichte_test.dart`),
der langsame Lauf 41 Tests in zwei Dateien unter `test/langsam/`. Während der
Messung liefen parallele Aufträge auf demselben Runner (Last-Durchschnitt 3
bis 5 auf zwei Kernen) – die Werte gelten für den Runner unter Last.

| Lauf | Befehl | Gemessene Dauer | Zielwert | Umfang | Messdatum |
| --- | --- | --- | --- | --- | --- |
| Normaler Lauf | `flutter test --exclude-tags langsam` | 22:06 min (22 Minuten 6 Sekunden) | < 30 min | 1131 Tests bestanden, 1 übersprungen (68 Testdateien: Unit-, UI- und Abnahmetests) | 2026-12-17 |
| Langsamer Lauf (vor dem Release) | `flutter test --tags langsam` | 03:00 min (3 Minuten) | < 40 min | 41 Tests bestanden (2 Testdateien unter `test/langsam/`) | 2026-12-17 |

Zeitpaare (Befehl → Dauer + Messdatum):

- `flutter test --exclude-tags langsam` → 22:06 min (gemessen am 2026-12-17)
- `flutter test --tags langsam` → 03:00 min (gemessen am 2026-12-17)

Messart: Beide Zeiten sind Wanduhrzeiten vom Start bis zum Ende des Befehls
(inklusive Werkzeug-Start und Kompilieren der Testdateien). Der normale Lauf
war in fünf Teilläufe mit demselben Tag-Filter geteilt (Unit-, UI- und
Fehlerberichte-Dateien sowie die Abnahme-Dateien in vier Gruppen) und ist die
Summe dieser Teilläufe; der ungeteilte Lauf liegt um den Start-Aufwand der
vier zusätzlichen Aufrufe (je rund 10 Sekunden) darunter. Der langsame Lauf
lief ungeteilt.

Zum Vergleich, frühere Messung auf demselben Runner vor dem Merge von `main`
(Stand 12.12.2026, 59 Testdateien mit 986 Tests bzw. 30 Tests in zwei
langsamen Dateien): normaler Lauf 12:28 min, langsamer Lauf 02:10 min. Vor
dem Issue „Testsuite verschlanken“ lief die ungeteilte Suite (`flutter test`,
86 Testdateien / 1188 Tests) auf dem 2-Kern-Runner 26:44 min und brach auf
langsameren Runnern nach über 75 min ab (Issue #55). Beide Läufe liegen auch
unter Last unter den Zielwerten (unter 30 min für den normalen Lauf, unter
40 min für den langsamen Lauf vor dem Release).

Stand nach dem Merge von `main` am 26.12.2026 (Pull Requests #95, #71, #97,
#99–#104, #118 und #96): Der normale Lauf umfasst auf diesem Stand 81
Testdateien (56 Abnahme-, 15 UI- und 9 Unit-Dateien sowie
`test/fehlerberichte_test.dart`; 1286 Tests laut Factory-Lauf), der langsame
Lauf weiterhin zwei Dateien. Eine eigene Messung dieses Stands liegt noch
nicht vor; die Tabelle nennt weiter die Messung vom 17.12.2026. Der
Factory-Lauf vom 26.12.2026 auf diesem Stand (zur selben Zeit auf demselben
Runner Last-Durchschnitt 18 bis 20 auf zwei Kernen gemessen) brauchte für den
normalen Lauf 58 Minuten, und der Szenario-Test
`test/abnahme/welten_ap4_fortschritt_je_ort_test.dart` überschritt dabei das
Standard-Zeitlimit von zehn Minuten je Test; derselbe Test lief auf demselben
Stand unter gleicher Last lokal in 5:03 Minuten grün. Die Zielwerte gelten für
den Runner bei normaler Auslastung.

Stand nach dem Merge von `main` am 28.12.2026 (Pull Requests #105 und #120):
Der normale Lauf umfasst auf diesem Stand 85 Testdateien (57 Abnahme-, 16
UI- und 11 Unit-Dateien sowie `test/fehlerberichte_test.dart`), der langsame
Lauf weiterhin zwei Dateien unter `test/langsam/`. Eine Messung dieses Stands
steht noch aus; die Tabelle nennt weiter die Messung vom 17.12.2026.

Stand nach dem Merge von Pull Request #35 (AP2, 31.12.2026) mit dem Abheben
der Rakete: Der normale Lauf umfasst 1616 Tests in drei Teilläufen mit `-j 4`
auf einem unbelasteten 4-Kern-Runner (Unit-, UI- und Fehlerberichte-Dateien
1:42 min, Abnahme a–s 2:01 min, Abnahme t–z 2:05 min; zusammen 5:48 min, 1615
bestanden, 1 übersprungen). Die Tabelle behält ihre Messung vom 17.12.2026.

## Projektstruktur

```
lib/
  main.dart                     Einstieg: Orientierung sperren, immersives
                                Vollbild aktivieren (vollbildAktivieren aus
                                services/vollbild.dart, nach der Ausrichtung,
                                vor runApp), App starten – je nach
                                Bauschlüssel über starteApp mit oder ohne
                                Sentry (FEHLERBERICHTE_DSN/_UMGEBUNG aus dem
                                Bau, nirgends sonst)
  fehlerberichte.dart           Fehlerberichte an Sentry (einzige Datei mit
                                sentry_flutter): fehlerberichteAktiv (nur
                                HTTPS-Schlüssel ist „an“), Options-Bau mit
                                Datenschutz-Einstellungen (sendDefaultPii aus,
                                enableAutoSessionTracking aus – keine
                                Sitzungsverfolgung –, nirgends ein Nutzer
                                gesetzt), Breadcrumb-Filter (nur Navigation
                                und Fehler), Alter-Filter als beforeSend
                                (alter/altersgruppe/age/agegroup nie in Tags,
                                Kontext oder Extras, Issue „Sechs neue
                                Welten“, AP2), meldeFehler (Wrapper um
                                Sentry.captureException, No-op ohne
                                Schlüssel; Dokumentation aller Fangstellen
                                unter lib/), starteApp (appRunner)
  app.dart                      MaterialApp: Spielstand laden, Services (seit
                                Issue „Eltern-Bereich …“, AP2 über die
                                Schalter-Wrapper aus services/schaltbar.dart
                                – im ServiceScope, in den Routen und in der
                                Altersabfrage), Routen, Neustart-Simulation
                                (sitzung, AP9); Vollbild nach
                                Hintergrundwechsel (WidgetsBindingObserver,
                                bei resumed vollbildAktivieren)
  core/
    money/money.dart            Euro-Münzen/-Scheine als Aufzählung, Cent-Werte,
                                Anzeige-Formatierung (Anforderung 16), negative
                                Beträge mit Minuszeichen (AP11)
    registry/modules.dart       Schnittstellen für Orte (Place: Name,
                                Unterzeile der Kachel, Piktogramm) und
                                Minispiele
    registry/place_registry.dart  Registry der Orte; Übersicht baut daraus.
                                Seit Issue „Sechs neue Welten“, AP1 zweite
                                Liste `weltenOrte` für die Orte der neuen
                                Welten (`weltenOrtRegistrieren`, `finde` kennt
                                beide Listen): Ein noch nicht gebautes Minispiel
                                meldet seinen Ort mit `Place.nochZu` – Kachel
                                mit Schloss, Kosmo sagt „Hier ist noch zu!“
    registry/minigame_registry.dart  Registry der Minispiele (AP5)
    services/persistence.dart   Spielstand-Schnittstelle, In-Memory-Fake,
                                JSON-Datei-Umsetzung (DateiPersistenz): atomar
                                über Zwischendatei + Umbenennen, Sicherung des
                                vorherigen Stands, Lade-Fallback auf die
                                Sicherung; alle Schreibvorgänge über eine
                                Warteschlange strikt nacheinander, `speichern`
                                liest den Stand erst zum Ausführungszeitpunkt;
                                Lese-/Lösch-Fehler werden gemeldet,
                                Schreibfehler gehen weiter an den Aufrufer
    services/dateisystem.dart   DateisystemPort (schreiben, lesen, kopieren,
                                umbenennen, existiert, löschen) mit
                                IoDateisystem – der Dateizugriff der Persistenz,
                                in Tests austauschbar und protokollierbar
    services/speech.dart        Sprachausgabe (TTS)-Schnittstelle + Fake
    services/sound.dart         Soundeffekt-Schnittstelle + Fake
    services/tts_speech.dart    Sprachausgabe über Android-System-TTS (flutter_tts);
                                Fehler laufen stumm weiter und werden gemeldet
    services/asset_sound.dart   Soundeffekte aus APK-Assets (audioplayers,
                                kleiner Player-Pool für überlappende Effekte);
                                Fehler laufen stumm weiter und werden gemeldet
    services/service_scope.dart Stellt Sprache/Sound im Widget-Baum bereit
    services/schaltbar.dart     Schalter-Wrapper (Issue „Eltern-Bereich mit
                                Erwachsenen-Sperre …“, AP2):
                                SchaltbarerSoundService und
                                SchaltbarerSpeechService umhüllen den echten
                                Dienst und fragen vor jedem Aufruf `an()`
                                (der Spielstand) ab – bei „aus“ tun play/speak
                                nichts, stop bleibt wirksam; in app.dart
                                um jeden Dienst gelegt
    services/vollbild.dart      Immersives Vollbild (Issue „Statusleiste und
                                Benachrichtigungen bleiben im Spiel sichtbar“,
                                AP1): vollbildAktivieren() setzt
                                SystemUiMode.immersiveSticky über
                                SystemChrome – aufgerufen in main.dart nach
                                der Ausrichtung und vor runApp sowie in
                                app.dart bei jedem resumed; kein Zustand,
                                kein try/catch (Fehler sollen sichtbar
                                bleiben); die SafeArea-Ränder der Screens
                                bleiben unverändert
    safe_json.dart              Typsichere Feldhelfer für Spielstand-JSON
                                (alsInt, alsBool, alsString, alsEnum, alsMap,
                                alsStringListe): liefern bei fehlendem Feld
                                oder falschem Typ den Standardwert, werfen nie,
                                protokollieren defekte Felder (nur Name/Typ)
    welten/welt_id.dart         Die sieben Welten in fester Reihenfolge
                                (WeltId: bisherige Welt zuerst, dann Wunschmond
                                … Herzstern) und der Leser für den Schlüssel
                                im Spielstand (Issue „Sechs neue Welten“, AP1)
    welten/welt1_orte.dart      Orts-IDs der ersten Welt (Welt1Orte: geldstadt,
                                einkaufsladen, bank) – einzige Quelle für die
                                Fortschritts-Schlüssel; Place.id zeigt hierhin
    welten/welt_katalog.dart    Welt-Katalog (Issue „Sechs neue Welten“, AP5):
                                sieben Welten in fester Reihenfolge mit Name,
                                „auf“-Form für Kosmo-Sätze und je drei Orten
                                (ID + Name); reine Daten, nichts wird gespeichert
    fortschritt/fortschritt_regeln.dart  Reine Regeln: geschaffte Orte,
                                Welt-Abschluss, Anteil (AP4)
    fortschritt/freischaltung_regeln.dart  Reine Freischaltungsregeln (AP5):
                                erste Welt immer frei, nächste Welt frei nach
                                drei geschafften Orten; aktuelle Welt,
                                offene Orte, Sperr-Grund für Kosmos Hinweis –
                                alles aus dem Spielstand abgeleitet
    state/ort_fortschritt.dart  Fortschritt eines Orts (OrtFortschritt:
                                geschafft, Sterne 0–3, besseres Ergebnis
                                bleibt, robust aus JSON)
    state/character.dart        Charakter-Modell: Frisur, Gesicht, Farben;
                                Kurzlabels der Auswahl-Chips (kurzLabel);
                                ausJson robust über safe_json
    state/outfit.dart           Outfit-Teile (Zauberhut, Kappe, Sternbrille) mit
                                Freischalt-Bedingungen aus Fortschritt (AP8)
                                und Kategorie Kopf (AP7 der UI-Überholung 2)
    state/game_state.dart       GameState (ChangeNotifier) + ZustandScope,
                                gibBelohnung/Sternevergabe (AP5),
                                zahleEin/insSparschweinLegen (AP7),
                                Feier-Flags und Outfit-Methoden (AP8): ein
                                Teil je Kategorie, Migration beim Laden
                                (AP7 der UI-Überholung 2); robustes Laden
                                (ausJson wirft nie, Feldstandardwerte),
                                Spielstand-Version (aktuelleSpielstandVersion 2,
                                migrationen: Schritt 1 → 2), Welt-Struktur
                                (fortschritt je Welt/Ort, ortGeschafft, alter –
                                gesetzt nur über alterSetzen, 6–10; Ton- und
                                Sprach-Schalter soundAn/spracheAn, Standard
                                an, gesetzt über setSoundAn/setSpracheAn –
                                Issue „Eltern-Bereich …“, AP2) und
                                Übernahme alter Stände (Issue „Sechs neue
                                Welten“, AP1), laden liefert immer einen Stand
                                (Issue „Spielstand sicher speichern“, AP3),
                                sparzielGefeiert hebt das Sparziel in
                                5,00-€-Schritten über den Stand
                                (_sparzielSchrittCent – Issue „Sparziel bleibt
                                nach der Feier bei 5 €“, AP1); laden hebt das
                                Ziel eines schon gefeierten Altstands über
                                dem Ziel genauso an und sichert es (AP2)
    state/alter_stufe.dart      Alter des Kindes (Issue „Sechs neue Welten“,
                                AP2): wahlbare Alter 6–10, istGueltigesAlter,
                                Altersstufe (6–7, 8–9, 10) und
                                SchwierigkeitsProfil je Stufe (Beträge,
                                Auswahl, Runden, Zeitdruck – Annahme A2);
                                reine Logik ohne UI
    spiele/welt1_schwierigkeit.dart  Schwierigkeit der drei bisherigen
                                Minispiele nach Alter (Issue „Sechs neue
                                Welten“, AP7): Zeitlimit je Zug
                                (zeitLimitFuer), Warenkatalog und Beutel des
                                Einkaufsladens, Aufgaben-Sets der Geldstadt,
                                Runden des Sparabenteuers je Altersstufe
                                (A2); reine Logik, Tests prüfen die Lösbarkeit
    spiele/tabelle_stufe.dart  Spalte der Tabelle 1 der Spezifikation zum
                                Issue „Sechs neue Welten“ zur Altersstufe der
                                App (Tabelle 1 nennt vier Stufen, die App drei:
                                6–7 / 8–9 / 10 Jahre → Spalte 1 / 2 / 3);
                                die vierte Spalte (1–50 €) hat keine
                                Entsprechung – ändert sich die Abbildung,
                                steht sie nur hier (AP1)
    spiele/welt2_schwierigkeit.dart  Schwierigkeit der Eisdiele auf dem
                                Wunschmond nach Alter (Issue „Sechs neue
                                Welten“, AP1): `EisdieleWerte` je Altersstufe
                                (5/6/8 Tage, Eis 1/1/2 €, Wunsch 4/5/6 €,
                                immer 1 € Taschengeld je Tag; der Wunsch
                                erscheint ab Tag ⌈Tage/2⌉); dazu die Werte des
                                Sparschwein-Rennens (AP2a): `RennenWerte` je
                                Altersstufe (30/40/50 s, 3/4/5 Stationen,
                                1/1/2 € je Station, Ziel 2/3/4 €) und
                                `RennenWerte.raketeMassstab` (Rakete wächst um
                                15 % je gespartem Euro); die Wunschliste-Werte
                                (AP3) kommen dazu, wenn das Paket gebaut wird
    spiele/welt3_schwierigkeit.dart  Schwierigkeit der Minispiele des
                                Brauchwas nach Alter (Issue „Sechs neue
                                Welten“, AP4 bis AP6): `RucksackWerte` je
                                Altersstufe (4/6/8 Gegenstände, davon 2/3/4
                                nötig), `EinkaufswagenWerte` je Altersstufe
                                (AP5: 5/8/12 € Budget, 4/6/8 Artikel, davon
                                3/4/5 auf dem Zettel) und `KosmoHungerWerte`
                                je Altersstufe (AP6: 3/4/4 Runden, 2/2/3
                                Teller, davon 1/1/2 gesund)
    spiele/kosmo_hunger_logik.dart
                                Zustand und Regeln von Kosmo hat Hunger (AP6):
                                `KosmoHungerZustand` (ChangeNotifier; Phasen
                                intro, spielen, geschafft) – Vorrat an zwei
                                gesunden Tellern (Brot, Apfel) und zwei
                                Süßigkeiten (Bonbon, Schokolade,
                                `KosmoHungerVorrat`); je Runde per
                                injiziertem Random so viele gesunde und süße
                                Teller, wie die Stufe verlangt, gemischt;
                                `waehlen` (gesund → Kosmo froh; süß → erst
                                froh, Teil 1, dann `folgeTeil2` Zahnweh, ein
                                Fehlversuch), `weiter` (nächste Runde oder
                                nach der letzten Runde geschafft mit Sternen
                                nach Fehlversuchen), Stimmungs-Reihe
                                (`stimmungen`) und `endStimmung`, „Nochmal“;
                                Werte in `KosmoHungerWerte`
                                (welt3_schwierigkeit)
    spiele/einkaufswagen_logik.dart
                                Zustand und Regeln des Einkaufswagens (AP5):
                                `EinkaufswagenZustand` (ChangeNotifier; Phasen
                                intro, spielen, geschafft) – Vorrat an acht
                                Lebensmitteln (Zettel) und fünf Wünschen
                                (`EinkaufswagenVorrat`); Zettel, Wünsche,
                                gemischtes Regal und Preise in ganzen Euro
                                per injiziertem Random (der Zettel passt
                                immer ins Budget, kein Wunsch zusätzlich);
                                Ware in den Wagen legen (Wunsch zählt als
                                Fehlversuch), zurücklegen (Umplanen), Kasse
                                (alles vom Zettel drin und Geld reicht →
                                geschafft mit Sternen; sonst zu teuer oder
                                es fehlt etwas), „Nochmal“; Werte in
                                `EinkaufswagenWerte` (welt3_schwierigkeit)
    spiele/rucksack_logik.dart  Zustand und Regeln des Rucksack-Packens (AP4):
                                `RucksackZustand` (ChangeNotifier; Phasen
                                intro, spielen, geschafft) – der Vorrat an
                                zwölf Sachen (`RucksackVorrat`), drei Ausflüge
                                mit Szene, Kosmo-Ansage und vier nötigen
                                Sachen (`Ausfluege`), Tisch aus nötigen und
                                überflüssigen Sachen per injiziertem Random;
                                nötige Sachen einpacken, überflüssige bleiben
                                liegen (Fehlversuch), Haken beendet (alles
                                drin → geschafft, sonst fehlt noch etwas),
                                „Nochmal“ legt einen neuen Ausflug auf
    spiele/sparschwein_rennen_logik.dart  Zustand und Regeln des
                                Sparschwein-Rennens (AP2a): `RennenZustand`
                                (ChangeNotifier; Phasen intro, fahren,
                                geschafft, nochmal) – sparen lässt das
                                Schwein wachsen und die Rakete, ausgeben nur
                                die Münze verschwinden; das Ziel beendet das
                                Rennen (Sterne über die Zahl der Ausgaben),
                                Zeitablauf (`zeitAbgelaufen`, gemeldet von
                                der Uhr des Screens) oder die letzte Station
                                ohne Ziel führen zu „Nochmal“; ohne Timer
    spiele/eisdiele_logik.dart  Zustand und Regeln der Eisdiele (AP1):
                                `EisdieleZustand` (ChangeNotifier; Phasen
                                intro, spielen, geschafft, nochmal) mit der
                                Tagesschleife – je Tag 1 € Taschengeld, „Eis
                                kaufen“ oder „Sparen“, Eis ohne genug Geld ist
                                ein freundlicher Hinweis (Tag läuft weiter),
                                nach dem letzten Tag Bewertung: Wunsch
                                erreichbar → geschafft, sonst „Nochmal“ – in
                                der Nochmal-Phase bleibt der Wunsch sichtbar
                                (das Kind vergleicht Wunschpreis und Schwein),
                                erst „Nochmal“ beendet die Runde;
                                „Nochmal“ startet aus beiden Phasen neu
                                (Tag, Geld, Eis, Sterne zurückgesetzt), im
                                Intro und im laufenden Spiel ändert es nichts;
                                Sterne nach `GameState.sterneFuerFehler`
                                (ohne Eis 3, mit einem Eis 2)
    spiele/welt4_schwierigkeit.dart  Schwierigkeit von „Zwei Läden“ (Issue
                                „Sechs neue Welten“, AP7), „Große oder kleine
                                Packung“ (AP8) und „Angebots-Detektiv“ (AP9)
                                auf dem Schnäppchen-Stern nach Alter:
                                `ZweiLaedenWerte` je Altersstufe (3/4/4
                                Vergleiche, 1–5 / 1–10 / 1–20 €, Unterschied ab
                                1 / 1 / 0,50 €; Schritt ganze Euro bis Stufe 2,
                                50 ct ab Stufe 3), `PackungWerte` (3/4/5
                                Vergleiche, Gesamtpreis bis 5 / 10 / 20 €,
                                Stückpreis 0,50–2 / 0,50–2 / 0,50–3 € in
                                50-ct-Schritten, Unterschied ab 50 ct,
                                Stückzahl-Paare 4:2 bis 10:5; in den Stufen
                                1–2 gerade Stückzahlen, damit die Gesamtpreise
                                ganze Euro bleiben) und `AngebotsDetektivWerte`
                                (3/4/5 Fälle, Preise 1–5 / 1–10 / 1–20 € wie
                                Zwei Läden, Vorteil des echten Angebots ab
                                1 / 1 / 0,50 €, Aufschlag des Schwindels bis
                                1 / 2 / 5 €)
    spiele/zwei_laeden_logik.dart
                                Zustand und Regeln von Zwei Läden (AP7):
                                `ZweiLaedenZustand` (ChangeNotifier; Phasen
                                intro, spielen, geschafft) – Vorrat an 16
                                Waren (`ZweiLaedenVorrat`, vorhandene Bilder),
                                je Spiel so viele Vergleiche, wie die Stufe
                                verlangt, mit paarweise verschiedenen Waren
                                (gemischt, ohne Zurücklegen – so sind die
                                Fächer der Waren-Reihe ohne Lesen zu
                                unterscheiden), Preise und günstige Laden-
                                Seite per injiziertem Random; `waehlen` (der
                                günstigere Laden → richtig, Stern; der teurere
                                → Fehlversuch, noch einmal), `weiter` (nächster
                                Vergleich oder nach dem letzten geschafft mit
                                Sternen nach Fehlversuchen), „Nochmal“; Werte
                                in `ZweiLaedenWerte` (welt4_schwierigkeit)
    spiele/packung_logik.dart  Zustand und Regeln von „Große oder kleine
                                Packung“ (AP8): `PackungVergleich` (eine Ware
                                als große und kleine Packung – Stückzahlen,
                                Stückpreise in Cent, Gesamtpreis = Stückzahl ×
                                Stückpreis, `guenstig` = kleinerer Stückpreis),
                                `PackungZustand` (ChangeNotifier; Phasen intro,
                                spielen, geschafft) – Vorrat an 9 Waren
                                (`PackungVorrat`), je Spiel paarweise
                                verschiedene Waren, Stückzahl-Paar, Stückpreise
                                und die günstige Seite (groß oder klein, je zur
                                Hälfte) per injiziertem Random aus den
                                gültigen `kandidaten` der Stufe; `waehlen`
                                (günstigere Packung → richtig; andere →
                                Fehlversuch, noch einmal), `weiter` (nächster
                                Vergleich oder geschafft mit Sternen nach
                                Fehlversuchen), „Nochmal“; Werte in
                                `PackungWerte` (welt4_schwierigkeit)
    spiele/angebots_detektiv_logik.dart
                                Zustand und Regeln von „Angebots-Detektiv“
                                (AP9): `AngebotsFall` (eine Ware mit Normal-
                                und Angebotspreis in Cent; `art` wirklich
                                billiger, gleich teuer oder teurer – nur
                                „billiger“ ist kein Schwindel),
                                `AngebotsDetektivZustand`
                                (ChangeNotifier; Phasen intro, spielen,
                                geschafft) – je Spiel so viele Fälle, wie die
                                Stufe verlangt, mit paarweise verschiedenen
                                Waren (aus `PackungVorrat`), Preisen und der
                                Art des Angebots per injiziertem Random aus
                                den `kandidaten` der Stufe; jedes Spiel hat
                                mindestens ein echtes Angebot und einen
                                Schwindel; `urteilen` (Lupe oder X → richtig:
                                Fall gelöst; falsch: Fehlversuch, noch einmal),
                                `weiter` (nächster Fall oder geschafft mit
                                Sternen nach Fehlversuchen), „Nochmal“; Werte
                                in `AngebotsDetektivWerte` (welt4_schwierigkeit)
    spiele/welt5_schwierigkeit.dart
                                Schwierigkeit der Spiele auf dem Fleißstern
                                (Welt 5, Issue „Sechs neue Welten“, AP10–
                                AP12) nach Alter: `JobsWerte` (Zeitlimit je
                                Job, Einheiten je Job, Lohn je Einheit in
                                Cent, Zahl der Kisten beim Pakete sortieren)
                                und `JobsRegeln.werte` – Tabelle 1, Spalten
                                1–3 über `tabelle_stufe.dart`: 60 / 50 / 45 s,
                                3 / 4 / 5 Einheiten, 1 / 1 / 2 € je Einheit,
                                2 / 3 / 3 Kisten; `UhrWerte` und `UhrRegeln`
                                (AP11: 90 / 80 / 70 s, 3 / 4 / 5 Aufgaben,
                                Lohn 3 / 4 / 6 €); `LimonadenWerte` und
                                `LimonadenRegeln` (AP12: 5 / 8 / 10 € Start,
                                Krug 1 / 2 / 2 €, vier Becher je Krug, Becher
                                1–2 € / 1–3 € / 0,50–3 € in 1-€- bzw.
                                50-ct-Schritten, 4 / 5 / 6 Kunden mit 1–2 € /
                                1–3 € / 0,50–3 € dabei; Sterne nach Ergebnis:
                                Gewinn 3, Gleichstand 2, Verlust 0)
    spiele/jobs_logik.dart      Zustand und Regeln von „Jobs“ (AP10):
                                `JobArt` (blumen, roboter, pakete),
                                `JobsZustand` (ChangeNotifier; Phasen intro,
                                wahl, spielen, nochmal, geschafft) – das Kind
                                wählt einen Job, erledigt seine Einheiten
                                (`einheitErledigen` für Blumen und Flecken,
                                `paketSortieren(kiste)` für die Pakete: die
                                falsche Kiste ist ein Fehlversuch, das Paket
                                bleibt), jeder Schritt bringt Lohn in den
                                Topf (`lohnCent`), alle drei Jobs → geschafft
                                mit Sternen nach Fehlversuchen und
                                abgelaufenen Uhren (`zeitAbgelaufen` von der
                                Uhr des Screens gemeldet, die Logik hat keinen
                                Timer); die Farbpunkte der Pakete kommen aus
                                dem injizierten Random
    spiele/fleiss_uhr_logik.dart
                                Zustand und Regeln der Fleiß-Uhr (AP11):
                                `UhrZustand` (ChangeNotifier; Phasen intro,
                                spielen, geschafft, nochmal) – Aufgaben
                                nacheinander starten (`aufgabeStarten`) und
                                fertig melden (`aufgabeFertig`: Lohn in den
                                Topf, die letzte → geschafft mit Sternen nach
                                der übrig behaltenen Zeit), die Uhr tickt über
                                `zeitSchritt()` je Sekunde (Viertel-Marken
                                `UhrSchritt.viertel`, Ablauf `abgelaufen`
                                unterbricht eine laufende Arbeit), `nochmal`
                                / `neu` starten eine Runde im Intro; die Werte
                                (`UhrWerte`, `UhrRegeln`: 90 / 80 / 70 s,
                                3 / 4 / 5 Aufgaben, 3 / 4 / 6 €) stehen in
                                `welt5_schwierigkeit.dart`
    spiele/limonadenstand_logik.dart
                                Zustand und Regeln des Limonadenstands
                                (AP12): `LimonadenPhase` (intro, einkaufen,
                                preis, verkaufen, geschafft, nochmal),
                                `KundenAusgang` (kauft, zuTeuer, ausverkauft),
                                `Kunde` (Geld und Bild), `LimonadenZustand`
                                (ChangeNotifier): Krüge plus/minus in den
                                Grenzen des Startkapitals, Becherpreis in der
                                Spanne der Stufe, Kunden einer nach dem
                                anderen bedienen (`kundeBedienen`: kauft, wenn
                                Geld reicht und ein Becher voll ist), Gewinn
                                = Einnahmen minus Ausgaben (`gewinnCent`;
                                Verlust → Phase nochmal mit derselben
                                Schlange, `neu` nach der Feier mit neuer);
                                die Schlange zieht der injizierte Random, die
                                Logik hat keinen Timer
  ui/
    theme.dart                  Zentrales Design-System (UI-Überholung): Tokens
                                (AppColors, AppSpacing, AppRadius, AppShadows,
                                AppText, AppTouch, AppMotion, AppKachel,
                                AppGarderobe) + buildAppTheme();
                                Alt-Tokens (MRColors/MRFormen) für die Screens
                                des Nachtrags (Start/Charaktererstellung, Orte
                                Geldstadt/Einkaufsladen) und Illustrationen
    routes.dart                 Routennamen (Start, Spielwelt, Garderobe,
                                /ort/<id>, /spiel/<id>, /elternsperre und
                                /elternbereich – Issue „Eltern-Bereich …“)
    widgets/screen_scaffold.dart  Screen-Gerüst: transparentes Scaffold als
                                Material-Fläche für alle Texte (kein
                                Fehlerstil), Weltraum-Hintergrund, SafeArea,
                                Slot für modale Overlays (UI-Überholung AP1;
                                Scaffold seit Teil 2, AP1a); der Inhalt bleibt
                                an seiner Stelle, während ein Overlay kommt
                                und geht – er wird nicht neu aufgebaut
    widgets/weltraum_hintergrund.dart  Hintergrund aller Screens: die Grafik
                                assets/images/weltraum.jpg (2400×2400 px) mit
                                BoxFit.cover; dekodiert in Bildschirmgröße –
                                als ResizeImage über der längeren Screen-Seite,
                                höchstens 2400 × 2400 px (Issue „Spielstand
                                sicher speichern …“, AP9)
    widgets/anzeige_bild.dart     Große Grafiken in Anzeigegröße dekodieren
                                (Issue „Spielstand sicher speichern …“, AP9 –
                                AK18): anzeigeBildQuelle/anzeigeBild liefern
                                ein ResizeImage über dem AssetImage –
                                Anzeige-Box in dp × Device-Pixel-Ratio,
                                gedeckelt auf die Originalgröße, Seiten-
                                verhältnis erhalten, kein Upscaling;
                                anzeigeGroesse rechnet die Pixelgröße. Im
                                Einsatz für die Charakter-Ebenen und den
                                Weltraum-Hintergrund (weniger Grafikspeicher,
                                gleiche Anzeige)
    widgets/scene_background.dart  Hintergrund von Start-Screen und Spielwelt:
                                zeigt den Weltraum-Hintergrund (Name erhalten)
    widgets/primary_cta_button.dart  Haupt-Button „Candy“ ≥ 56 dp (AP1):
                                weiße Pille, Korallrot-Schrift (UI-Überholung 2);
                                optional `symbolFarbe` färbt weiße Symbole
                                (z. B. den Kreispfeil „Nochmal“) multiplikativ
                                in Koralle, damit sie auf der Pille sichtbar
                                sind (PR #48)
    widgets/back_circle_button.dart  Runder Zurück-Button 56 dp (AP1)
    widgets/alters_picker.dart  Alterspicker (Issue „Sechs neue Welten“, AP2a):
                                fünf Zahlenknöpfe 6–10 in einer Reihe, je
                                ≥ 72 dp, nur Antippen, kein Textfeld
    widgets/alters_dialog.dart  Alters-Dialog (AP2a): Kosmo fragt „Wie alt
                                bist du?“ mit Sprachausgabe, darunter der
                                Picker; erst die Zahl dann „Los geht's!“;
                                zeigeAltersDialog liefert das Alter. Zwei
                                Modi (Parameter `abbrechbar`): Pflichtabfrage
                                (Standard) nicht wegklickbar; der abbrechbare
                                Dialog mit Schließen-Knopf (Key
                                `alter_schliessen`), Zurück-Geste und Tipp
                                daneben – nie mit geändertem Alter. Karte
                                intrinsisch hoch, vertikal und horizontal
                                mittig (Issue „Alters-Dialog im Querformat“,
                                AP1); bei knapper Höhe engere Abstände statt
                                kleinere Schriften
    widgets/charakterbogen.dart  Charakterbogen (Issue „Sechs neue Welten“, AP3):
                                AltersDialog im Änder-Modus mit Kopf aus Figur
                                und Alter (zeigeCharakterbogen, CharakterKopf);
                                als abbrechbarer Dialog geöffnet (Tipp neben
                                die Karte schließt); Testschlüssel des
                                Entwurfs mit Vorsatz `cb_`
    widgets/planeten_karte.dart Planet in der Planeten-Leiste (AP4/AP5) mit
                                FortschrittsRing; gesperrt: 55 % Deckkraft,
                                Schloss statt Rakete, Semantik mit Hinweis;
                                gewählt: 72-dp-Ring mit 4-dp-Rahmen in
                                AppColors.primaerHell (AppPlanet), Karte 80 dp
                                statt 72 dp; `massstab` verkleinert die Karte
                                als Ganzes (nur das kompakte Phone-Quer)
    widgets/fortschritts_ring.dart  Fortschrittsring 0/3 bis 3/3 (AP4,
                                CircularProgressIndicator, Füllung 600 ms;
                                `fuellenAnimieren: false` → sofort
                                geschlossen, so in der Welt-Feier)
    widgets/kosmo_knopf.dart    Runder Kosmo-Knopf 48 dp (AP3): zeigte Kosmos
                                Gesicht und öffnete aus der Spielwelt den
                                Charakterbogen; seit AP2 zu „Alters-Dialog:
                                ohne Auswahl nicht schließbar“ wird er nicht
                                mehr eingebaut – der Knopf oben rechts
                                (`kosmo_knopf` in `screens/world/`) zeigt jetzt
                                das Alter als Zahl
    widgets/charakter_anzeige.dart  Die eigene Figur oben rechts in der
                                Spielwelt als reine Anzeige (48-dp-Kreis, Key
                                `charakter_anzeige`, Semantik „Deine Figur“) –
                                kein Knopf, nur der Kleidungs-Knopf daneben
                                öffnet die Garderobe (Issue „Garderobe oben
                                rechts“, Variante A)
    widgets/area_tile.dart      Orts-Kachel im Aufbau des Entwurfs 02_welt_*:
                                Name in einer Zeile über die volle Breite,
                                Unterzeile, Grafik unten rechts (AP2 der
                                UI-Überholung 2, Teil 2); seit Issue „Sechs
                                neue Welten“, AP1 `gesperrt` für einen noch
                                nicht gebauten Ort: abgedunkelt wie ein
                                gesperrter Planet, Schloss (`ort_schloss`)
                                statt Häkchen, Hinweis in der Semantik
    widgets/muenz_reihe.dart    Geldbetrag als Münz-Reihe (Issue „Sechs neue
                                Welten“, AP1; Baustein `MuenzReihe` des
                                Entwurfs): zeigt Cent als Stücke des Betrags,
                                damit Kinder einen Preis ohne Lesen und
                                Rechnen sehen – in den Stufen 1–2 der Tabelle 1
                                (`einEuroStuecke`, `Geld.stueckelnZaehlbar`)
                                jeder ganze Euro als eigenes 1-€-Stück (Ziel
                                2 € = zwei Münzen, 50 ct = halber Euro),
                                ab Stufe 3 die größte Münze zuerst
                                (`Geld.stueckeln`) zusätzlich als Ziffer
                                (`mitZiffer`); mit `halbeMuenze` (Review zu
                                PR #45, „Große oder kleine Packung“) zeigt die
                                Reihe das 50-ct-Stück als halbe Münze
                                (Halbkreis, `GeldStueckWidget.halb`), ohne
                                Schalter die ganze Münze wie bisher; in zu
                                schmaler Fläche verkleinert
                                sich die Reihe proportional (FittedBox) statt
                                überzulaufen; reine Anzeige, nicht ziehbar
    widgets/preis_schild.dart   Preis-Schild (Issue „Sechs neue Welten“, AP1,
                                Teil 2; Baustein `PreisSchild` des Entwurfs):
                                Glas-Karte mit Bild (Piktogramm) über der
                                Münz-Reihe des Preises (`MuenzReihe`, Key
                                `preis_schild_muenzen`), ab Altersstufe 3 mit
                                Ziffer (Stil über `zifferStil` wählbar, z. B.
                                `AppText.zahl` für 40 sp; Standard `AppText.titel`),
                                in Stufe 1–2 mit 1-€-Stücken
                                (`einEuroStuecke`, durchgereicht); ohne Preis
                                der Platzhalter „noch nichts“; reine Anzeige,
                                kein Touch-Ziel – die
                                Karten der Eisdiele-Theke (Eis, Wunsch,
                                Sparschwein) und künftige Waren- und
                                Wunsch-Karten
    widgets/entscheid_knopf.dart  Großer Entscheidungs-Knopf mit Bild und Wort
                                (Issue „Sechs neue Welten“, AP2; bisher
                                `_EntscheidKnopf` in der Eisdiele): weiße
                                Fläche, 64 dp hoch, füllt die Breite seines
                                `Expanded` – „Eis kaufen“ / „Sparen“ in der
                                Eisdiele, „Sparen“ / „Ausgeben“ im Rennen
    widgets/auto_scale_text.dart  Einzeiliger Text, der die Schrift bis zur
                                Mindestgröße verkleinert, statt im Wort
                                umzubrechen oder abzuschneiden (AP2)
    widgets/coin_chip.dart      Kontostand-Chip Münze + Betrag (AP1)
    widgets/rocket.dart         MünzRakete „Kosmo“ als PNG (assets/images/kosmo.png),
                                drehbar: Start-Screen, Begleiter, Level-Feier
    widgets/hud.dart            HUD der Spielwelt: Sterne, Fortschritts-Chip
                                aus Level-Kreis, Textzeile „Level N · X/100 XP“
                                und Balken darunter, Taschengeld (AP8, AK27;
                                Aufbau der UI-Überholung 2, Teil 2 – AP8);
                                Chips mit fest 12 dp Zwischenraum, bei Knappheit
                                Umbruch statt Skalierung
    widgets/levelup_feier.dart  Level-Up-Feier: Raketenstart mit Fanfare (AP8;
                                Gestalt UI-Überholung AP5: Belohnungs-Karte);
                                Rakete 110 dp als Halbbadge auf der
                                Kartenoberkante (55 dp darüber), gleitet 10 dp
                                zum Anker; Kosmo 12 dp über der Rakete, Karte
                                zwischen Kopfzeile und unterem Rand mittig
                                (Issue „Level-Aufstieg-Feier im Querformat“);
                                im kompakten Phone-Querformat (< 480 dp Höhe)
                                nur die Karte in SafeArea > Center >
                                FittedBox(scaleDown), ohne Kosmo (Blocker
                                „Weiter! außerhalb des Bildes“); Tipp überall
                                auf der Feier schließt sie wie „Weiter!“;
                                Parameter `kopfzeileUnten` nennt der Screen
    widgets/feier_layout.dart   Platzierungsregel der Level-Feier als reine
                                Funktion (`berechneFeierLayout`): Karte
                                zentriert, Klemmregel zur Kopfzeile und zum
                                unteren Rand; Werte (110/55/72/560 dp)
    widgets/dialog_karte.dart   Deckende Dialog-Karte der Feiern: Unterlage
                                AppColors.hintergrund (Alpha 255) unter dem
                                Glas-Verlauf, kein BackdropFilter (AP4/AP5
                                der UI-Überholung 2, Teil 2: Level-Feier und
                                Belohnung)
    widgets/companion.dart      Begleitfigur „Kosmo“ mit Sprechblase (AP4),
                                KosmoTexte (Orte, Anleitungen, Tipps, Lob);
                                Kosmo-Leiste füllt die Breite des Screens:
                                Kosmo links, Blase rechts daneben bis zum
                                Rand bzw. zum Element rechts daneben (AP3);
                                optional begrenzt (maxLines, feste
                                Blasenhöhe, vertikale Anordnung) für die
                                reservierte Fläche, Anzeige-Override über
                                CompanionTextOverride (Issue Kosmo/AP1);
                                ereignisNr: derselbe Tipp wird bei erneutem
                                Fehler wieder vorgelesen (Issue „Spielstand
                                sicher speichern“, AP10); Zusatz-Hinweis-Kanal
                                KosmoZusatzHinweis (z. B. KosmoTexte.zieheMuenze
                                beim Tipp auf eine Münze, Issue „Münze nur
                                angetippt“, AP1)
    widgets/companion_flaeche.dart  Reservierte Kosmo-Fläche mit fester Größe
                                (Issue Kosmo/AP1+AP2): Fußzeile hoch (voll,
                                kompakt, minimal) oder Seitenpalte quer
                                (companionLayoutFuer), Blasenhöhe nur aus dem
                                Textstil (blasenHoeheFuer), optionaler Slot
                                für die Bild-Demo (Fußzeile 2 : 1 mit
                                BoxFit.contain, Palte über Kosmo); Blase
                                verlässt die Fläche nie
    widgets/companion_text_override.dart  Test-Hook: überschreibt nur den
                                angezeigten Kosmo-Text (null = inaktiv);
                                Vorlesen und Semantik bleiben beim Quelltext
    widgets/coin.dart           Münzen und Scheine als PNG in echten
                                Größenverhältnissen (UI-Überholung 2; seit
                                „Neue Bilder übernehmen“, AP2 mit den
                                realistischen Euro-Münzen – Code unverändert),
                                ziehbares Geldstück für Minispiele (AP5); ein
                                Tipp darauf zeigt Kosmos Zieh-Hinweis
                                (Issue „Münze nur angetippt“, AP1); mit
                                `halb` die halbe Münze: die rechte Hälfte der
                                50-ct-Münze als Halbkreis (ClipRect
                                `muenz_haelfte`, Review zu PR #45)
    widgets/ware.dart           Laden-Waren (Apfel, Malbuch, Ball) als PNG und
                                Preisschild mit Münz-Reihe (AP6)
    widgets/wackler.dart        Sanftes Wackeln nach Fehlversuchen (AP5/AP6)
    widgets/spiel_uhr.dart      Spiel-Uhr der Minispiele (Issue „Sechs neue
                                Welten“, AP7): Zeitdruck ab 8 Jahren als Zahl
                                und Balken neben dem Phasen-Chip (phaseMitUhr);
                                in der Phone-Quer-Fußzeile gestapelt (Zahl
                                über Balken, 64 dp breit), ein Frame je
                                Sekunde, neu gestartet je Zug
    widgets/uhr_anzeige.dart    Einfache Uhr (Issue „Sechs neue Welten“,
                                AP11): die vergangene Zeit als Kreisbogen um
                                das Uhr-Bild (`CircularProgressIndicator`,
                                `uhr_anzeige_bogen`; Farbe mint → gold → rot
                                wie die Spiel-Uhr, ab Stufe 3 die Sekunden als
                                Ziffer `uhr_anzeige_ziffer`); reine Anzeige
                                ohne Timer, ein Wert je Sekunde vom Screen
    widgets/reward.dart         Belohnungs-Overlay („Geschafft!“): Sterne,
                                Zähler, Konfetti, Jingle (AP5); „Nochmal“/
                                „Weiter“ je 56 dp (UI-Überholung AP2; Gestalt
                                AP5); deckende DialogKarte (AP5 Teil 2); seit
                                AP2 der UI-Überholung 2, Teil 3 mit SafeArea
                                (+ 8 dp Rand), ohne Scrollable und mit zwei
                                Varianten per `waehleDialogVariante` (Schwelle
                                520 dp): `aufrecht` (Tablets, Kosmo 12 dp über
                                der Karte im `ergebnis-dialog`) und `kompakt`
                                (Phone-Quer, Zweispalter max. 560 dp mit Rakete
                                links vollständig auf der Karte); Geld-Chip
                                `belohnung_geld` zeigt die Münze des HUD wie
                                `CoinChip` (28/40 dp) statt des Sparschweins
                                (Issue „Belohnungsgeld zeigt ein Sparschwein …“)
    widgets/minigame_karte.dart Auswahl-Karte eines Minispiels im Ort (AP5;
                                Gestalt UI-Überholung AP2: Vorschaubild, Name,
                                Play-Symbol, ≥ 96 dp hoch; seit dem Issue
                                „Minispiel-Karten: Schwierigkeits-Sterne …“
                                ohne Sterne – `Minigame.schwierigkeit` bleibt
                                im Modell, die Karte zeigt sie nicht)
    widgets/symbol_bild.dart   Enum `Symbol` (26 eigene Symbole) und
                                `SymbolBild(Symbol.stern, groesse: 30)`: das
                                zentrale Widget für alle Piktogramme aus
                                `assets/images/symbole/`, ohne Farbe/Tint;
                                `gedaempft: true` = Platzhalter (Opacity 0,35)
    widgets/spiel_geruest.dart  Gemeinsames Layout-Gerüst für Spiel- und
                                Orts-Screens (UI-Überholung 2, Teil 3 – AP1/AP3):
                                SafeArea → Column[Kopf, Expanded(Inhalt), Fußzeile]
                                ohne Overlay/Scrollable, Breakpoint 480 dp für
                                Phone-Quer (64-dp-Fußzeile `SpielGeruestFusszeile`,
                                56-dp-Kopfzeile), optionale Tablet-Abstände und
                                reine Maßberechnung (`berechneSortierenMasse`)
    widgets/minigame_rahmen.dart  Gemeinsamer Rahmen der Minispiel-Screens
                                (UI-Überholung AP2; baut seit Teil 3, AP1 auf
                                SpielGeruest auf): Kopfzeile (`spiel-kopf`,
                                optional mit zweizeiligem Aufgabentext
                                `aufgabentext`), Spielfeld (`spiel_feld`) und
                                Kosmo – auf Tablets unverändert in der
                                reservierten Seitenpalte/Fußzeile, im
                                Phone-Querformat (< 480 dp Höhe) als feste
                                64-dp-Fußzeile (Fortschritts-Chip – Rakete –
                                Hinweis-Leiste) unterhalb des Spielfelds
    widgets/game_drag_item.dart Zieh-Objekt der Minispiele ≥ 64 dp (AP2);
                                reagiert nur auf einen Finger zugleich
                                (`maxSimultaneousDrags: 1`) – ein zweiter
                                Finger auf demselben Stück startet keinen
                                zweiten Avatar und zählt am Ziel nicht doppelt
                                (Issue „Spielstand sicher speichern“, AP5);
                                optionaler Tipp-Callback beimAntippen (Issue
                                „Münze nur angetippt“, AP1)
    widgets/game_drop_zone.dart Ziel-Box der Minispiele ≥ 96×96 dp mit
                                dickem Farbrand (AP2)
    widgets/character_view.dart Charakter als geschichtete PNG-Ebenen
                                (assets/images/charakter/, 600×840 px, vom Owner
                                freigegeben) mit Outfit-Schichten
                                (AP8); jede Ebene wird in der Größe des
                                Figuren-Rahmens dekodiert (anzeige_bild.dart,
                                Issue „Spielstand sicher speichern …“, AP9)
    widgets/sparschwein.dart    Sparschwein als PNG (assets/images/schwein.png,
                                Bank); SparschweinZiel als Drop-Ziel mit
                                Wurf-Parabel (AP7)
    screens/alters_abfrage/    AltersAbfrageScreen: Start-Route bei Spielstand
                                ohne Alter (AP2) – Kosmo fragt das Alter einmalig
    screens/eltern/             Eltern-Bereich (Issue „Eltern-Bereich mit
                                Erwachsenen-Sperre …“, AP1/AP2): SperreScreen
                                (Rechenaufgabe a × b, Faktoren 12–19, Zufall
                                injizierbar, nach 3 Fehlern zu), Ziffernfeld
                                (3×4 Texttasten), ElternScreen mit den
                                Schaltern „Töne“ und „Sprachausgabe“
                                (Flutter-Switch, aktive Bahn im roten
                                Akzent-Token, AP2) und dem Alters-Picker –
                                alles speichert sofort; auf dem Phone im
                                Querformat stehen die Schalter nebeneinander
    screens/start_screen.dart   Start-Screen; erster Start = Charaktererstellung
                                (zuvor Altersabfrage, AP2); Begrüßung mit
                                Spielstand im Handy-Querformat kompakt (Rakete
                                96 statt 180 dp, Kopf-Rakete 48, 8 dp Abstand,
                                FittedBox scaleDown; Tablets unverändert)
    screens/character_creation/ Bedienfeld: Live-Vorschau-Karte und Auswahl-Karte
                                mit Auswahl-Chips für Frisur und Gesicht statt
                                Pfeil-Karussells (AP6 der UI-Überholung 2,
                                Teil 2), Farbpaletten Haare und Anzug
    screens/ankleide/           Garderobe: Outfits anlegen/ablegen (AP8;
                                Gestalt UI-Überholung AP3: Figur-Karte oben
                                bzw. links, Idle-Animation; Kopf-Reihe mit
                                „Ohne“ in einer Auswahl-Karte direkt an der
                                Vorschau, AP7 der UI-Überholung 2; hoch im
                                Verhältnis 2 : 3, Kacheln wachsen mit)
    screens/world/              Spielwelt-Übersicht (UI-Überholung AP1):
                                Kopfzeile aus Zurück-Button, HUD und
                                Charakter-Mini mit Garderoben-Knopf (12 dp
                                auseinander), ganz rechts der runde Knopf
                                „Für Eltern“ (Key `eltern_knopf`, 48 dp,
                                `Symbol.schloss`, öffnet die Erwachsenen-Sperre
                                – Issue „Eltern-Bereich mit Erwachsenen-Sperre
                                …“, AP1; der frühere Alters-Knopf `kosmo_knopf`
                                ist weg), Planeten-Leiste mit
                                den sieben Welten unter der Kopfzeile (AP4/AP5:
                                freie wählbar, gesperrte mit Schloss und Kosmo-
                                Hinweis; der gewählte Planet größer mit hellem
                                Rahmen, sein Name einmal darunter – `planet_name`), Kachel-Raster der Orte der
                                ausgewählten Welt (bisherige Welt: Registry),
                                füllt die Fläche bis zur Kosmo-Leiste (AP2),
                                Kosmo unten; Feiern als modale Overlays (Level-
                                Feier, Feier zum Abschluss einer Welt `widgets/
                                welt_feier.dart` – diese erst, wenn die
                                Spielwelt vorn liegt, nie unter einem Ort)
    screens/places/ort_rahmen.dart  Rahmen der Ort-Screens Geldstadt und
                                Einkaufsladen (alter Stand; Überholung ist
                                als Nachtrag offen, nicht Teil der
                                UI-Überholung AP1–AP6). Seit Issue Kosmo/AP1
                                alles im Fluss: Kopfzeile (Haus-Knopf),
                                Inhaltsbereich mit Szene und Aktion, Kosmo in
                                der reservierten CompanionFlaeche (Fußzeile
                                hoch, Seitenpalte quer) – kein Stack-Overlay
    screens/places/geldstadt/   Ort Geldstadt: Stadtszene + Startkarte Minispiel
    screens/places/einkaufsladen/  Ort Einkaufsladen: Marktstand mit Waren und
                                Preisschildern + Startkarte Minispiel
    screens/places/bank/        Ort Bank: eigener BankRahmen (UI-Überholung
                                AP4: Kopfzeile mit 56-dp-Zurück-Kreis,
                                Overlay-Slot) und große Szene mit Sparziel-
                                Kontostand, Geldsack zum Einzahlen und
                                Sparschwein (AP7; responsive Anordnung; 12 dp
                                zwischen Kopfzeile, Szene, Startkarte und
                                Kosmo-Leiste – AP8 der UI-Überholung 2, Teil
                                2); die Sparziel-Zeile zeigt links bei offener
                                Feier höchstens das Ziel (Issue „Sparziel
                                bleibt nach der Feier bei 5 €“, AP3)
    screens/places/wunschmond/  Orte des Wunschmonds (Welt 2, Issue „Sechs
                                neue Welten“, AP1 und AP2): `eisdiele_screen.dart`
                                meldet die drei Orte des Welt-Katalogs an
                                (`wunschmondOrte`: Eisdiele und
                                Sparschwein-Rennen spielbar, die Wunschliste
                                als `nochZu` bis AP3) und baut die Eisdiele
                                (`EisdieleScreen`, Key `ort_screen_eisdiele`):
                                Kosmo-Intro mit „Los!“, Theke aus drei
                                `PreisSchild`-Karten (Eis mit Preis als
                                Münz-Reihe, Wunsch oder sein Platzhalter,
                                Sparschwein mit Münzzähler), die Spieltage als
                                Symbole in der Kopfzeile, Knöpfe „Eis kaufen“ /
                                „Sparen“; ab Tag ⌈Tage/2⌉ der große Wunsch als
                                Bild mit Preis – auch in der Nochmal-Phase
                                sichtbar; geschafft → Belohnung mit Sternen, „Nochmal“
                                (frische Runde ab Tag 1, Overlay schließt,
                                Kosmo erklärt wieder, neuer Durchlauf mit
                                eigener Belohnung) und „Weiter“ zurück zum
                                Wunschmond (Häkchen, Fortschritt, Raketenteil
                                und Feier über den bestehenden Mechanismus),
                                sonst „Nochmal“ im Spielfeld
    screens/places/wunschmond/sparschwein_rennen_screen.dart  Ort und
                                Minispiel „Sparschwein-Rennen“ (AP2):
                                `SparschweinRennenOrt` (ID `sparschweinRennen`)
                                und `SparschweinRennenScreen` (Key
                                `ort_screen_sparschweinRennen`) im
                                `MinigameRahmen` – Stationen als Chip,
                                `SpielUhr` als Renndauer, Ziel mit
                                Füllbalken, Station mit Münze bzw. Blitz,
                                Schwein mit wachsender Rakete und Gespartem,
                                beim Ziel hebt die Rakete ab, bevor die
                                Belohnung erscheint; Knöpfe „Los!“ / „Sparen“ /
                                „Ausgeben“ / „Nochmal“; Erfolg über
                                `gibBelohnung`
    screens/places/brauchwas/    Orte des Brauchwas (Welt 3, Issue „Sechs
                                neue Welten“, AP4 bis AP6): `brauchwas_orte.dart`
                                meldet die drei Orte des Welt-Katalogs an
                                (`brauchwasOrte`: Rucksack packen,
                                Einkaufswagen und Kosmo hat Hunger – alle
                                drei spielbar seit AP6);
                                `kosmo_hunger_screen.dart` baut „Kosmo hat
                                Hunger“ (`KosmoHungerScreen`, Key
                                `ort_screen_kosmoHunger`: Kosmo in seiner
                                Stimmung als Bild mit Folge-Symbol Herz/Zahn,
                                Stimmungs-Reihe als Fächer, Teller mit den
                                Snacks als Bilder, Knöpfe „Los!“ / „Weiter!“ /
                                „Fertig!“; die Folge einer Süßigkeit als
                                endliche Animation: lachen → Zahnweh);
                                `einkaufswagen_screen.dart`
                                baut den Einkaufswagen (`EinkaufswagenScreen`,
                                Key `ort_screen_einkaufswagen`: Zettel, Wagen,
                                Geld-Zeile, Regal, „Los!“ / „Zur Kasse!“);
                                `rucksack_screen.dart` baut das
                                Rucksack-Packen (`RucksackScreen`, Key
                                `ort_screen_rucksack`) im `MinigameRahmen` –
                                Szene des Ausflugs und Rucksack mit Fächern
                                (eingepackte Sachen als Bild), Tisch mit den
                                Sachen als Kacheln (2 × 2/3/4 je Stufe),
                                Fortschritt als Sterne, Knöpfe „Los!“ /
                                „Fertig!“ (Haken); Erfolg über `gibBelohnung`
    screens/places/schnaepchenstern/  Orte des Schnäppchen-Sterns (Welt 4,
                                Issue „Sechs neue Welten“, AP7 bis AP9):
                                `schnaepchenstern_orte.dart` meldet die drei
                                Orte des Welt-Katalogs an (`Zwei Läden` spielbar
                                seit AP7, `Große oder kleine Packung` seit AP8,
                                `Angebots-Detektiv` seit AP9 – alle drei offen,
                                keine „noch zu“-Kachel mehr auf dem Stern);
                                `zwei_laeden_screen.dart` baut „Zwei Läden“
                                (`ZweiLaedenScreen`, Key `ort_screen_zweiLaeden`)
                                im `MinigameRahmen` – Waren-Reihe (ein Fach je
                                Vergleich), roter und blauer Laden mit derselben
                                Ware als Bild und dem Preis als Münz-Reihe
                                (Stufen 1–2 in 1-€-Stücken, ab Stufe 3 mit
                                Ziffer), Stern auf dem günstigeren Laden nach
                                der Wahl, Wackler des getippten Ladens und
                                goldener Rand an beiden Preiskarten nach einem
                                Fehlversuch, Knöpfe „Los!“ / „Weiter!“ /
                                „Fertig!“, Belohnung „Schnäppchen gefunden!“;
                                `packung_screen.dart` baut „Große oder kleine
                                Packung“ (`PackungOrt`, `PackungScreen`, Key
                                `ort_screen_packung`) im `MinigameRahmen` –
                                Waren-Reihe, große (links) und kleine Packung
                                (rechts) derselben Ware: Packungs-Bild, Inhalt
                                als Stück-Symbole (höchstens fünf je Zeile),
                                Gesamtpreis als Münz-Reihe und „ein Stück
                                kostet“ als Stück → Pfeil → Münz-Reihe (Stufen
                                1–2 in 1-€-Stücken ohne Text, ab Stufe 3 mit
                                Ziffer; 50 ct als halbe Münze – Halbkreis,
                                `MuenzReihe.halbeMuenze` –, damit der feinste
                                Fall 50 ct gegen 1 € ohne Lesen „weniger Münze“
                                ist, Review zu PR #45; nirgends ein
                                Rechenausdruck), Stern auf
                                der günstigeren Packung nach der Wahl, Wackler
                                der getippten Packung und goldener Rand an
                                beiden Stückpreis-Karten nach einem Fehlversuch,
                                Knöpfe „Los!“ / „Weiter!“ / „Fertig!“,
                                Belohnung „Günstig gekauft!“; der Zufall ist
                                injizierbar (`random`, für Tests mit Seed);
                                Erfolg über `gibBelohnung`;
                                `angebots_detektiv_screen.dart` baut den
                                „Angebots-Detektiv“ (`AngebotsDetektivOrt`,
                                `AngebotsDetektivScreen`, Key
                                `ort_screen_angebotsDetektiv`) im
                                `MinigameRahmen` – Fälle-Reihe (ein Fach je
                                Fall mit dem Waren-Bild), der laufende Fall als
                                Normalpreis-Karte (Laden-Symbol, Ware, Münz-
                                Reihe), Urteils-Spalte (Lupe, nach dem richtigen
                                Urteil der aufspringende Stempel) und rotes
                                Prozent-Schild mit dem Angebotspreis als
                                Münz-Reihe (Stufen 1–2 in 1-€-Stücken ohne
                                Ziffer, ab Stufe 3 Standard-Stückelung mit
                                Ziffer; 50 ct als halbe Münze; nirgends ein
                                Rechenausdruck), Urteils-Knöpfe „Billiger!“
                                (Lupe mit Haken – kurz genug für eine Zeile
                                auf dem Fire HD 10) und „Schwindel!“
                                (rotes X), Wackler des getippten Knopfes und
                                goldene Kante an beiden Preis-Karten nach
                                einem Fehlversuch, Knöpfe „Los!“ / „Weiter!“ /
                                „Fertig!“, Belohnung „Detektiv-Ehre!“ mit dem
                                Stempel; der Zufall ist injizierbar (`random`,
                                für Tests mit Seed); Erfolg über `gibBelohnung`
    screens/minigames/geldstadt/  Minispiel „Münzen sortieren“: zuordnen und
                                sortieren per Drag-and-drop (AP5; Gestalt
                                UI-Überholung AP2; Kisten und Regal-Fächer
                                gleich groß in einer Reihe – AP8 der
                                UI-Überholung 2, Teil 2)
    screens/minigames/einkaufsladen/  Minispiel „Einkaufen“: Ware wählen,
                                bezahlen, Wechselgeld zurückholen (AP6;
                                Gestalt UI-Überholung AP2)
    screens/minigames/sparabenteuer/  Minispiel „Sparabenteuer“: Münzen ins
                                Sparschwein werfen, Sparziel erreichen (AP7;
                                Gestalt UI-Überholung AP2)
android/                        Android-App: minSdk 28, eigenes Icon (Adaptive
                                Icon + PNG-Mipmaps: freigegebene Rakete mit
                                Euro-Münze auf Weltraum-Violett #3B1F8F, Issue
                                „Neue Bilder übernehmen“; Vordergründe unter
                                xxxhdpi aus dem xxxhdpi-Vordergrund abgeleitet,
                                siehe tools/gen_icon_vordergrund.dart),
                                Standard-Gradle-Bau; das App-Manifest
                                (app/src/main) deklariert nur
                                android.permission.INTERNET (Fehlerberichte);
                                app/build.gradle.kts signiert den release-Typ
                                nicht (kein Schlüssel im Build – die Factory
                                signiert die APK erst beim Ausliefern)
    screens/places/zinsinsel/   Orte der Zinsinsel (Welt 6, Issue „Sechs
                                neue Welten“, AP13): `zinsinsel_orte.dart`
                                meldet `BaeumchenBankOrt` (offen, Piktogramm
                                Bäumchen mit Früchten plus Münze; öffnet
                                `baeumchen_bank_screen.dart`: Geldbeutel mit
                                tippbaren Stücken, Bäumchen in vier
                                Wachstumsstufen auf der Erde mit dem
                                angelegten Geld als Münz-Reihe, Zins-Karte,
                                Sonnen-Knopf „Nächster Tag“ und „Ernten“),
                                `LeihenOrt` (AP14, offen, Piktogramm Hand mit
                                drei goldenen und einer roten Münze; öffnet
                                `leihen_screen.dart`: Kosmo mit der Angebots-
                                Karte, Rückgabe-Leiste mit sechs Fächern – fünf
                                mit goldinem Rand für die geliehenen Stücke,
                                eines mit rotem Rand für die rote Münze –,
                                darunter „Dein Geld“ mit den geliehenen
                                Stücken als Knöpfen und dem eigenen Beutel mit
                                der roten Münze; „Los!“ → „Geld nehmen“ →
                                Stück für Stück zurücklegen → „Fertig“ (ohne
                                die rote Münze erklärt Kosmo den Fehler und
                                die Leiste wackelt) → Belohnung „Alles
                                zurückgegeben!“ mit „Nochmal“) und
                                `SparenOderLeihenOrt` (noch zu, Schloss;
                                AP15). Werte je Altersstufe in
                                `core/spiele/welt6_schwierigkeit.dart`
                                (5/10/20 € anlegen, 3/4/5 Tage, 1/2/4 €
                                Zinsen; dazu Leih-Werte 5/5/10 € geliehen,
                                6/6/12 € zurück, und Spar-oder-Leih-Werte),
                                Logik in `core/spiele/baeumchen_bank_logik.dart`
                                und `core/spiele/leihen_logik.dart`
                                (`LeihZustand`: Phase, zurückgegebene Stücke,
                                rote Münze, Fehlversuche, Sterne), Bilder aus
                                `tools/gen_welt6_bilder.dart` (seit AP14 auch
                                `leihen_hand.png` und `muenze_rot.png`).
    screens/places/fleissstern/  Orte des Fleißsterns (Welt 5, Issue „Sechs
                                neue Welten“, AP10): `fleissstern_orte.dart`
                                meldet die drei Orte in Katalog-Reihenfolge –
                                `JobsOrt` (offen, Piktogramm Gießkanne, Roboter
                                und Paket), `FleissUhrOrt` (AP11, offen,
                                Piktogramm Uhr plus Münze; öffnet
                                `fleiss_uhr_screen.dart`: Aufgabenkarten mit
                                2-s-Ring, Topf mit Münz-Reihe links, Uhr als
                                Kreisbogen rechts, Ticken und Glocke, „Los!“ /
                                „Nochmal“) und `LimonadenstandOrt` (AP12,
                                offen, Piktogramm Krug und Becher; öffnet
                                `limonadenstand_screen.dart`: Geld-Karte mit
                                Restgeld und Kasse, Krug-Karte mit Plus/Minus,
                                Becher-Vorrat, Kunden-Reihe; „Los!“ →
                                Einkauf → „Preis festlegen“ (zahlende Kunden
                                leuchten) → „Verkaufen!“ (Kunden der Reihe
                                nach antippen: Haken, rotes X, leerer Becher);
                                Ergebnis-Karte mit Gewinn, Gleichstand oder
                                Verlust als Bild plus Münz-Reihe, „Nochmal“
                                nach einem Verlust mit derselben Schlange;
                                Ziffern ab Stufe 3 in 40 sp `AppText.zahl` –
                                Becherpreis und Gewinn-Betrag mit der Ziffer
                                unter den Münzen, beim Kunden die Ziffer unter
                                seinen Münzen, allein auf die Kartenbreite
                                verkleinert);
                                `jobs_screen.dart`
                                baut den Screen `ort_screen_jobs`: Intro mit
                                „Los!“ → Wahl aus drei Kacheln → Blumen gießen
                                (Knospen blühen nach Tipp), Roboter putzen
                                (Flecken nach Tipp weg, Haken), Pakete sortieren
                                (Paket mit Farbpunkt, Kisten als Knöpfe, die
                                falsche wackelt) – Lohn als Münz-Reihe im
                                Lohntopf (verkleinert sich bei viel Lohn statt
                                überzulaufen, Fortschritts-Balken in fester
                                Breite rechts, füllt sich von links), Gießkanne
                                unter der Blumenreihe, Uhr je Job in der
                                Kopfzeile, nach allen drei Jobs Belohnung
                                „Alle Jobs geschafft!“; Kosmo-Sätze
                                `KosmoTexte.jobs…`
assets/images/                  Grafiken als PNG: Münzen, Scheine (nur die
                                drei Werte des Spiels: 5, 10 und 20 €; eigenes
                                Spielgeld, kein Abbild echter Scheine), Waren,
assets/images/                  Grafiken als PNG: Münzen (die acht vom Owner
                                freigegebenen realistischen Euro-Münzen
                                `muenze_c1` … `muenze_e2`, Issue „Neue Bilder
                                übernehmen“, AP2 – byte-identisch übernommen,
                                Maße wie zuvor, also weiter in echten
                                Größenverhältnissen; nicht aus
                                docs/design/quellen/ erzeugt), Scheine (nur die
                                drei Werte des Spiels: 5, 10 und 20 €), Waren,
                                Laden, Stadt, Sparschwein, Kosmo, Stern, Pokal …
                                (übrige Quellen/Generator in
                                docs/design/quellen/)
assets/images/charakter/        Charakter-Ebenen als PNG (Frisuren hinten/vorn,
                                Körper, Knöpfe, Köpfe, Gesicht, Brille, Kappe, Hut)
assets/images/symbole/         Die 26 eigenen Symbole (256×256 px, quadratisch,
                                transparent, farbig fertig) – ersetzen alle
                                Material-Icons; Quellen und Generator in
                                docs/design/quellen/symbole/ bzw. assets_bauen.py
assets/fonts/                   Poppins Regular/Medium/Bold (SIL OFL), Schrift
                                der App (AppText.fontFamily), Lizenztext in
                                OFL-Poppins.txt
assets/audio/kosmo/             Vorgerenderte Kosmo-Sprachdateien (MP3, 153 Sätze,
                                künstliche Stimme, entworfen mit Qwen3-TTS);
                                tool/kosmo_stimme/erzeuge.py ergänzt nur fehlende
                                Sätze und überschreibt keine Aufnahme
assets/sounds/                  Soundeffekte als WAV (44,1 kHz, 16 Bit, mono),
                                erzeugt von tools/gen_sounds.dart, komplett
                                in der APK
docs/design/entwuerfe/          Vom Owner freigegebene Zielbilder (11 Screens,
                                hoch und quer) des Weltraum-Designs sowie
                                `phone_quer_masstabellen.md` mit den
                                Maßtabellen für Phone-Quer-Höhen (844×390,
                                736×414, 926×428 dp mit Safe-Area-Insets)
tools/gen_icon.dart             Früherer Generator der App-Icon-PNGs (reines
                                Dart) – ersetzt: die Icons sind jetzt vom
                                Owner freigegebene Bilder (nur die vier
                                kleineren Adaptive-Icon-Vordergründe leitet
                                gen_icon_vordergrund.dart daraus ab). Ein Lauf
                                ohne das Flag
                                `--freigegebene-symbole-ueberschreiben` wird
                                abgelehnt, bevor er eine Datei schreibt
                                (Wächter, `test/unit/gen_icon_test.dart`);
                                die Datei bleibt als Dokumentation des
                                früheren Symbols
tools/gen_icon_vordergrund.dart Rechnet die Adaptive-Icon-Vordergründe für
                                mdpi–xxhdpi (108/162/216/324 px)
                                flächengemittelt aus dem freigegebenen
                                xxxhdpi-Vordergrund herunter (Entscheidung B
                                des Owners im Issue „Neue Bilder übernehmen“;
                                reines Dart, deterministisch)
tools/gen_sounds.dart           Erzeugt die Sound-WAVs (reines Dart,
                                deterministisch mit Seed 42; seit dem Issue
                                „Töne überarbeiten“ Klick als Pop mit
                                Marimba-Anteil, Münze als zwei FM-Glocken
                                (E7, B7), Hinweis als gedämpftes
                                Marimba-Duett (G4, C5), Erfolg als
                                Marimba-Arpeggio C5–E5–G5–C6 mit Glocke C7
                                und Glitzer am Ende sowie Level-Aufstieg als
                                Marimba-Arpeggio C5–E6 über einem C-Dur-Pad
                                mit zwei Glocken (G6, C7) und Glitzer, jeweils
                                mit Schroeder-Hall außer dem Klick, Ausblendung
                                60 ms; Bausteine: Marimba, Pop, Glocke, Glitzer,
                                Pad, Hall, Pegelstufe)
tools/gen_welt2_bilder.dart     Zeichnet die kleinen Grafiken der Welt 2
                                (Wunschmond, Issue „Sechs neue Welten“, AP1
                                und AP2a) als 256-px-PNG nach assets/images/
                                (`eis.png`: Erdbeereis in der Waffel;
                                `blitz.png`: goldener Blitz, Rückmeldung
                                „Ausgeben“ im Sparschwein-Rennen); reines
                                Dart mit eigenem PNG-Encoder wie gen_rakete.dart,
                                ohne Paket-Abhängigkeit; Aufruf `dart run
                                tools/gen_welt2_bilder.dart`, Ergebnis wird
                                committet, nicht Teil des Builds
tools/gen_welt3_bilder.dart     Zeichnet die kleinen Grafiken der Welt 3
                                (Brauchwas, Issue „Sechs neue Welten“,
                                AP4 bis AP6) als 256-px-PNG nach assets/images/
                                (`rucksack.png`; die Ausflugs-Szenen
                                `ausflug_see.png`, `ausflug_berge.png`,
                                `ausflug_regen.png`; acht Sachen zum
                                Einpacken: `trinkflasche.png`,
                                `sonnenschutz.png`, `sandalen.png`,
                                `badehose.png`, `jacke.png`, `muetze.png`,
                                `regenschirm.png`, `gummistiefel.png` – Ball,
                                Kuscheltier, Buch und Apfel nutzen die
                                vorhandenen Bilder; seit AP5 der
                                `einkaufswagen.png` und die Waren des
                                Einkaufswagens: `brot.png`, `milch.png`,
                                `kaese.png`, `banane.png`, `tomate.png`,
                                `eier.png`, `saft.png`, `bonbon.png`,
                                `schokolade.png`, `keks.png`; seit AP6 für
                                Kosmo hat Hunger: Kosmo in drei Stimmungen
                                `kosmo_hunger.png`, `kosmo_satt.png`,
                                `kosmo_zahnweh.png`, der `teller.png` und das
                                Zahnweh-Symbol `zahnweh.png` – das Herz nutzt
                                das vorhandene `herz.png`); reines Dart
                                wie gen_welt2_bilder.dart mit Kreis, Ellipse,
                                rundem Rechteck, Dreieck und Strich; Aufruf
                                `dart run tools/gen_welt3_bilder.dart`,
                                Ergebnis wird committet, nicht Teil des Builds
tools/gen_welt4_bilder.dart     Zeichnet die kleinen Grafiken der Welt 4
                                (Schnäppchen-Stern, Issue „Sechs neue
                                Welten“, AP7 bis AP9) als 256-px-PNG nach
                                assets/images/: die Ladenfronten `laden_rot.png`
                                und `laden_blau.png` für Zwei Läden, die
                                Packungen `packung_gross.png`, `packung_klein.png`
                                für „Große oder kleine Packung“ (seit AP8 im
                                Spiel: Kachel-Piktogramm, Packungs-Bilder,
                                Abzeichen der Belohnung; die Stück-Symbole und
                                das Stück vor dem Stückpreis nutzen die
                                vorhandenen Waren-Bilder `keks.png`, `apfel.png`,
                                `bonbon.png`, `tomate.png`, `banane.png`,
                                `saft.png`, `milch.png`, `brot.png`,
                                `schokolade.png`) und für den Angebots-Detektiv
                                (seit AP9 im Spiel) `lupe.png` (Kachel-Piktogramm,
                                Urteils-Spalte), `prozent.png` (Kachel, Prozent-
                                Schild, Bild-Demo), `detektiv_billig.png` (Lupe
                                mit Haken: Knopf „Billiger!“, Demo),
                                `detektiv_schwindel.png` (rotes X: Knopf
                                „Schwindel!“) und `detektiv_stempel.png`
                                (Stempel nach dem richtigen Urteil, Abzeichen
                                der Belohnung); reines Dart wie
                                gen_welt3_bilder.dart; Aufruf `dart run
                                tools/gen_welt4_bilder.dart`, Ergebnis wird
                                committet, nicht Teil des Builds
tools/gen_welt5_bilder.dart     Zeichnet die kleinen Grafiken der Welt 5
                                (Fleißstern, Issue „Sechs neue Welten“,
                                AP10/AP12) als 256-px-PNG nach assets/images/:
                                `giesskanne.png`, `blume.png` (Blumen gießen),
                                `roboter.png`, `fleck.png`, `schwamm.png`
                                (Roboter putzen), `paket.png`, `kiste.png`
                                (Pakete sortieren; Farbpunkte aus den
                                Bereichsfarben der App), `uhr.png` (Kachel
                                „Fleiß-Uhr“); für den Limonadenstand `krug.png`,
                                `becher.png`, `becher_leer.png`,
                                `kunde_1.png` … `kunde_4.png`, `plus.png`,
                                `minus.png`, `gewinn.png`, `verlust.png`,
                                `gleichstand.png`, `x_rot.png`; gleicher
                                PNG-Encoder wie gen_welt4_bilder.dart; Aufruf
                                `dart run tools/gen_welt5_bilder.dart`,
                                Ergebnis wird committet, nicht Teil des Builds
tools/android_sdk_setup.dart    Bootstrapped das Android-SDK auf dem
                                Build-Runner (Download + Entpacken + Lizenzen;
                                exponiert aapt2 am Standardpfad der
                                Werks-Artefaktprüfung)
dart_test.yaml (Projektwurzel)  Testlauf-Konfiguration: Parallelität 2 für
                                `flutter test` – auf einem 2-Kern-Runner laufen
                                zwei Testdateien zugleich statt einer
                                (siehe Abschnitt Befehle); `-j` überschreibt.
                                Dazu das Tag `langsam` für Bildschirmfoto-
                                Tests in weiteren Auflösungen (Issue
                                „Testsuite verschlanken“, AP1): normaler Lauf
                                `flutter test --exclude-tags langsam`,
                                langsamer Lauf `flutter test --tags langsam`
analysis_options.yaml          Analyzer-Einstellungen: flutter_lints, ausgenommen
                                `build/`, `android/` und seit dem Nachbericht
                                zu Pull Request #33 `test/abnahme/` (Rolle
                                Test; siehe Abschnitt Befehle); der Lint
                                `unintended_html_in_doc_comment` ist wegen eines
                                Falsch-Positivs in einem Abnahmetest aus
test/flutter_test_config.dart   Globale Test-Konfiguration: lädt Poppins und
                                Material-Icons vor jedem Test in den Test-Runner
test/fehlerberichte_test.dart   Unit-Tests der Fehlerberichte: Entscheidung je
                                Bauschlüssel, Datenschutz-Optionen, Filter,
                                Start ohne Schlüssel (initialisiert Sentry nie),
                                Scan aller Fangstellen unter lib/ (jede meldet
                                oder reicht weiter), Manifest-Berechtigungen
test/unit/                      Unit- und Widget-Tests der Rollenentwicklung in
                                sieben Dateien (fortschritt_test, hud_test,
                                symbol_bild_test plus vier Sammeldateien
                                kern_modell/services/minispiele/widgets; je
                                Ursprungsdatei eine Funktion gruppe* – Grund:
                                jede Testdatei kostet rund 10 s Kompilierzeit);
                                die Tests zum Alter (Issue „Sechs neue Welten“,
                                AP2a) liegen in kern_modell_test (gruppeAlter:
                                alterSetzen, Stufen, A2-Werte) und widgets_test
                                (gruppeAltersDialog: Picker ≥ 72 dp auf vier
                                Prüfgrößen, Dialog nicht wegklickbar), der
                                Alter-Filter der Fehlerberichte (R9) in
                                test/fehlerberichte_test.dart
test/unit/eisdiele_test.dart   Eisdiele (Issue „Sechs neue Welten“, AP1): Werte
                                je Altersstufe gegen Tabelle 1 (Spalte 1/2/3
                                über `tabellenStufe`), Wunsch ab Tag
                                ⌈Tage/2⌉, Taschengeld aller Tage reicht für
                                Wunsch plus ein Eis; Tagesschleife (jeden Tag
                                sparen → geschafft mit 3 Sternen, ein Eis → 2
                                Sterne, zweimal Eis → „Nochmal“, Eis ohne Geld →
                                Hinweis, Tag bleibt; „Nochmal“ nach der Feier
                                startet Tag 1 neu und ein zweiter Durchlauf
                                zählt wieder, im Intro und im laufenden Spiel
                                ändert es nichts; mit 10 Jahren acht Tage
                                zum 6-€-Wunsch; in der Nochmal-Phase bleibt
                                der Wunsch sichtbar – mit Preis, nicht
                                bezahlbar –, erst „Nochmal“ beendet die Runde)
test/unit/sparschwein_rennen_test.dart  Sparschwein-Rennen (Issue „Sechs
                                neue Welten“, AP2a): Werte je Altersstufe gegen
                                Tabelle 1 (30/40/50 s, 3/4/5 Stationen,
                                1/1/2 € je Station, Ziel 2/3/4 €), Geld aller
                                Stationen reicht fürs Ziel auch mit einem
                                Ausgeben, Maßstab der Rakete je Euro; Logik
                                (Ziel beendet das Rennen mit 3/2/1 Sternen,
                                Zeitablauf und letzte Station ohne Ziel →
                                „Nochmal“, frische Fahrt in jeder Phase, mit
                                9 und 10 Jahren die Stufenwerte im Spiel,
                                assert der Werte)
test/unit/rucksack_test.dart    Rucksack packen (Issue „Sechs neue Welten“, AP4):
                                Werte je Altersstufe gegen Tabelle 1 (4/6/8
                                Gegenstände, davon 2/3/4 nötig), Vorrat und
                                Ausflüge (jeder Ausflug vier bekannte Sachen,
                                Szene und Ansage vorhanden, Kosmo-Satz kurz
                                genug für die Seitenpalte), Logik (Tisch je
                                Stufe: alle nötigen Sachen gehören zum
                                Ausflug, keine andere; einpacken, liegen
                                bleiben, Haken zu früh, geschafft mit Sternen
                                nach Fehlversuchen, „Nochmal“ nur aus der
                                Feier; deterministisch mit Seed, alle Ausflüge
                                und Sachen über viele Seeds), Ort und
                                Kacheln des Brauchwas (Katalog-Reihenfolge;
                                seit AP6 alle drei Orte des Brauchwas offen)
test/unit/einkaufswagen_test.dart
                                Einkaufswagen (Issue „Sechs neue Welten“, AP5):
                                Werte je Altersstufe gegen Tabelle 1 (5/8/12 €
                                Budget, 4/6/8 Artikel, davon 3/4/5 nötig),
                                Vorrat (eindeutige IDs und Bilder,
                                Lebensmittel und Wünsche getrennt), Kosmo-Sätze
                                (kurz genug für die Seitenpalte, ohne
                                Vorwurf), Logik über Seeds (Regal- und
                                Zettelgröße, Zettel passt ins Budget, kein
                                Wunsch zusätzlich, ganze Euro; legen und
                                zurücklegen mit Summe, Wunsch als
                                Fehlversuch, Kasse zu früh/zu teuer/fehlt,
                                Sterne nach Fehlversuchen, „Nochmal“ nur aus
                                der Feier; deterministisch mit Seed, alle
                                Waren über viele Seeds; assert der Werte),
                                Ort und Kacheln des Brauchwas (offen; seit
                                AP6 kein Ort des Brauchwas mehr „noch zu“,
                                Piktogramm mit Bild)
test/unit/kosmo_hunger_test.dart
                                Kosmo hat Hunger (Issue „Sechs neue Welten“,
                                AP6): Werte je Altersstufe gegen Tabelle 1
                                (3/4/4 Runden, 2/2/3 Teller, davon 1/1/2
                                gesund), Vorrat (eindeutige IDs, Bilder
                                vorhanden, Brot und Apfel gesund, Bonbon und
                                Schokolade süß), Kosmo-Sätze (kurz genug für
                                die Seitenpalte, ohne Vorwurf), Logik über
                                Seeds (Teller je Runde, keine Doppelten;
                                gesund → froh; süß → erst froh ohne Weiter,
                                dann Zahnweh als Fehlversuch; nach der
                                letzten Runde geschafft mit Sternen nach
                                Fehlversuchen und `endStimmung`;
                                „Nochmal“ nur aus der Feier; assert der
                                Werte), Ort und Kachel (offen, Piktogramm mit
                                Bild, alle drei Orte des Brauchwas offen) und
                                der Abschluss des Brauchwas (AK4: der dritte
                                Ort schaltet den Schnäppchen-Stern frei,
                                Raketenteil und Feier vorgemerkt; ein
                                bestehender Spielstand bleibt erhalten)
test/unit/zwei_laeden_test.dart Zwei Läden (Issue „Sechs neue Welten“, AP7):
                                Werte je Altersstufe gegen Tabelle 1 (3/4/4
                                Vergleiche, 1–5 / 1–10 / 1–20 €, Unterschied ab
                                1 / 1 / 0,50 €), Vorrat (eindeutige IDs, Bilder
                                vorhanden), Kosmo-Sätze (kurz, ohne Vorwurf),
                                Logik über Seeds (gleicher Seed – gleiche
                                Vergleiche; über 500 Seeds je Stufe paarweise
                                verschiedene Waren je Spiel, auch nach
                                „Nochmal“; Preise im Bereich, Unterschied ≥
                                Minimum, günstige Seite im Mittel 50 % links),
                                Sterne nach Fehlversuchen, „Nochmal“ nur aus
                                der Feier, assert der Werte, Ort und Kacheln
                                (Zwei Läden offen; seit AP9 alle drei Orte des
                                Sterns spielbar, keine „noch zu“-Kachel),
                                Freischaltung nach dem Brauchwas, Altstand bleibt
test/unit/packung_test.dart   Große oder kleine Packung (Issue „Sechs neue
                                Welten“, AP8; 20 Tests): Werte je Altersstufe
                                gegen Tabelle 1 (3/4/5 Vergleiche,
                                Stückzahl-Paare, Stückpreis 0,50–2 / 0,50–2 /
                                0,50–3 €, Gesamtpreis bis 5 / 10 / 20 €, in
                                Stufe 1–2 ganze Euro), jede Stufe hat
                                Kandidaten für beide günstigen Seiten, Vorrat
                                (eindeutige IDs, Bilder vorhanden, Packungs-
                                Bilder), Kosmo-Sätze (kurz, ohne Vorwurf), Logik
                                über Seeds (gleicher Seed – gleiche
                                Vergleiche; über 500 Seeds paarweise
                                verschiedene Waren je Spiel, auch nach
                                „Nochmal“; über 2000 Seeds Stückpreise im
                                Bereich und 50-ct-Schritt, Unterschied ≥ 50 ct,
                                Gesamtpreise ≤ Maximum, Mindest-/Höchstwerte
                                kommen vor, große und kleine Packung je zur
                                Hälfte günstiger), Fehlversuch und richtige
                                Wahl, Sterne nach Fehlversuchen, „Nochmal“ nur
                                aus der Feier, assert der Werte, Ort offen und
                                in der Registry (seit AP9 auch der
                                Angebots-Detektiv offen), Fleißstern erst mit
                                allen drei Orten frei, Altstand bleibt
test/unit/angebots_detektiv_test.dart  Angebots-Detektiv (Issue „Sechs neue
                                Welten“, AP9; 18 Tests): Werte je Altersstufe
                                gegen Tabelle 1 (3/4/5 Fälle, Preise 1–5 /
                                1–10 / 1–20 €, Vorteil ab 1 / 1 / 0,50 €,
                                Aufschlag bis 1 / 2 / 5 €), jede Stufe hat
                                Kandidaten für alle drei Angebots-Arten,
                                Kosmo-Sätze (kurz, ohne Vorwurf), Logik über
                                Seeds (gleicher Seed – gleiche Fälle, jede
                                Ware nur einmal; über viele Seeds jedes
                                Spiel mit mindestens einem echten Angebot und
                                einem Schwindel, alle drei Arten kommen vor),
                                Fehlversuch und richtiges Urteil, Sterne nach
                                Fehlversuchen, Fälle je Altersstufe (AK2),
                                „Nochmal“ nur aus der Feier, assert der Werte,
                                Ort offen mit seinen Bildern, alle drei Orte
                                des Schnäppchen-Sterns offen, Abschluss des
                                Sterns (AK4: Sterne, Ring, Raketenteil, Feier,
                                Fleißstern frei), Altstand bleibt
test/unit/jobs_test.dart        Jobs auf dem Fleißstern (Issue „Sechs neue
                                Welten“, AP10; 21 Tests): Werte je
                                Altersstufe gegen Tabelle 1, Spalten 1–3
                                (60/50/45 s, 3/4/5 Einheiten, 1/1/2 €,
                                höchster Lohn je Job, Kisten 2/3/3, mehr
                                Stufe = weniger Zeit, mehr Einheiten), Logik
                                (Intro/Wahl, Blumen und Roboter mit Lohn,
                                Pakete mit falscher Kiste als Fehlversuch,
                                alle drei Jobs → geschafft mit Sternen nach
                                Fehlversuchen, Ablauf der Uhr → Nochmal mit
                                bleibendem Lohn, neu mit leerem Topf, Stufe 3
                                mit fünf Einheiten und drei Kisten, Farbpunkte
                                nur aus dem Seed), Orte des Fleißsterns in
                                Katalog und Registry (seit AP12 alle drei
                                offen)
test/unit/fleiss_uhr_test.dart  Fleiß-Uhr auf dem Fleißstern (Issue „Sechs
                                neue Welten“, AP11; 31 Tests): Tabelle-1-Werte
                                (90/80/70 s, 3/4/5 Aufgaben, 3/4/6 €),
                                Viertel-Marken, Sterne nach der übrig
                                behaltenen Zeit, Logik über Runden, Zeitablauf
                                und Nochmal, Ort in der Registry, Baustein
                                `UhrAnzeige`
test/unit/limonadenstand_test.dart  Limonadenstand auf dem Fleißstern
                                (Issue „Sechs neue Welten“, AP12; 20 Tests):
                                Werte je Altersstufe gegen Tabelle 1, Spalten
                                1–3 (5/8/10 € Start, Krug 1/2/2 €, Becher
                                1–2 / 1–3 / 0,50–3 €, 4/5/6 Kunden, 1-€-
                                Schritte bis Stufe 2, 50 ct ab Stufe 3), Sterne
                                nach Ergebnis und Beträge in Worten, Logik
                                (Intro, Krüge plus/minus in den Grenzen des
                                Startkapitals, Preis in der Spanne, alle
                                Kunden kaufen → Gewinn, zu teuer, ausverkauft,
                                Verlust → Nochmal mit derselben Schlange,
                                Gleichstand mit zwei Sternen, neu mit neuer
                                Schlange, jede Änderung meldet genau einmal),
                                Ort in Katalog und Registry
test/unit/leihen_test.dart  „Leihen kostet etwas“ auf der Zinsinsel (Issue
                                „Sechs neue Welten“, AP14; 13 Tests): Werte je
                                Altersstufe gegen Tabelle 1 (5 € in fünf
                                1-€-Stücken und 6 € zurück bis 9 Jahre, 10 €
                                in fünf 2-€-Stücken und 12 € ab 10 Jahren; die
                                rote Münze ist 1 € bzw. 2 €), Ablauf (Intro →
                                „Los!“ → Geld nehmen → Stück für Stück zurück,
                                die rote Münze darf auch früher, mit der
                                letzten Münze geschafft mit drei Sternen;
                                „Fertig“ ohne die rote Münze zählt als Fehler
                                und kostet Sterne nach der Spielstand-Regel;
                                „Nochmal“ setzt alles zurück), jede Änderung
                                meldet genau einmal, Ort in Katalog und Registry
                                (nur Sparen-oder-Leihen noch zu), eigenes
                                Kachel-Bild
test/ui/sparschwein_rennen_ui_test.dart  Sparschwein-Rennen (Issue „Sechs
                                neue Welten“, AP2; Rolle Entwicklung): Ablauf
                                auf 1280×800 und 1920×1200 – Intro, „Los!“,
                                „Ausgeben“ mit Blitz (Rakete und Schwein
                                unverändert), „Sparen“ mit auf dem Bildschirm
                                gewachsener Rakete, letzte Station ohne Ziel →
                                „Nochmal“, neue Fahrt bis zur Belohnung (ein
                                Satz aus Kosmos Leiste), „Nochmal“ im Overlay,
                                „Weiter“ zum Wunschmond mit Häkchen; mit
                                10 Jahren fünf Stationen, 2-€-Münze, Ziel 4 €
                                mit Ziffer, Ablauf der Uhr → „Nochmal“; Ziel
                                und Gespartes in Stufe 1 als 1-€-Stücke
                                (Schwein und Ziel zeigen dieselben Stücke),
                                ab Stufe 3 die größte Münze (Review zu PR #35)
test/unit/muenz_reihe_test.dart Münz-Reihe (Issue „Sechs neue Welten“, Review
                                zu PR #35): 200 ct in Stufe 1
                                (`einEuroStuecke`) als zwei `muenz_`-Einträge
                                à 100 ct, Summe unverändert, keine Ziffer;
                                Standard (ab Stufe 3) die größte Münze zuerst
                                mit Ziffer; 3 €/5 € in 1-€-Stücken, 50 ct als
                                halbe Münze; 0 ct Platzhalter; sechs 1-€-Stücke
                                bleiben in einer Karten-Spalte in voller Größe;
                                50 ct als halbe Münze (Review zu PR #45): ohne
                                `halbeMuenze` die ganze Münze wie bisher, mit
                                Schalter die rechte Hälfte der 50-ct-Münze
                                (ClipRect `muenz_haelfte`, halb so breit, gleiche
                                Höhe, Bild in voller Größe beschnitten), andere
                                Stücke und die Ziffer unverändert
test/unit/preis_schild_test.dart Preis-Schild (Issue „Sechs neue Welten“, AP1,
                                Teil 2): Bild über der Münz-Reihe des Preises
                                (Stücke wie `MuenzReihe`, Summe = Preis), ohne
                                Ziffer bzw. mit Ziffer ab Stufe 3, `einEuroStuecke`
                                durchgereicht (4 € als vier 1-€-Stücke, Review
                                zu PR #35), ohne Preis
                                der Platzhalter „noch nichts“; drei Karten mit
                                dem größten Inhalt der Eisdiele (10 Jahre: 8 €
                                mit Ziffer) je ein Drittel der Theke, mittig,
                                ohne Überlauf auf dem Fire HD 10
test/unit/primary_cta_button_test.dart
                                Haupt-Button mit `symbolFarbe` (Issue „Sechs
                                neue Welten“, PR #48): ohne Schalter kein
                                Farbfilter und dasselbe Symbol; mit Schalter
                                ein `ColorFiltered` (modulativ, Key
                                `cta_symbol_farbe`) genau um das Symbol, die
                                PNG-Datei wird weiter gezeigt, Beschriftung
                                daneben
test/unit/symbol_bild_test.dart Eigenes Symbol-Widget (Issue „Eigene Symbole“):
                                PNG je Symbol ohne Tint, Platzhalter mit
                                Opacity 0,35, in Knöpfen kein „Bild“-Flag und
                                keine eigene Semantik; kein `Icons.`/`CustomPainter`
                                in lib/
test/unit/minigame_karte_test.dart
                                Minispiel-Karte ohne Schwierigkeits-Sterne
                                (Issue „Minispiel-Karten: Schwierigkeits-Sterne
                                sehen wie verdiente Sterne aus“, AP1): kein
                                `SymbolBild` mit `Symbol.stern`/`sternLeer` auf
                                der Karte (regulär und kompakt, alle drei
                                Minispiele), Semantik-Label nur „Minispiel …
                                starten“, Karte bleibt 96 dp (kompakt 56 dp)
                                hoch mit dem Namen mittig, `Minigame.schwierigkeit`
                                unverändert (Registry, Standard, eigene Angabe)
test/unit/planeten_karte_test.dart
                                Markierung des gewählten Planeten (Issue
                                „Planeten ohne sichtbare Namen, Auswahl kaum
                                erkennbar“, AP1): gelegte Größe des Rings
                                72 dp (gewählt) bzw. 64 dp, 4-dp-Rahmen in
                                primaerHell nur am gewählten, gesperrt nie
                                markiert, Karte 80/72 dp, Maßstab des
                                kompakten Layouts (Touch-Ziel ≥ 48 dp)
test/unit/gen_sounds_test.dart Bausteine und Gerüst von tools/gen_sounds.dart
                                (Issue „Töne überarbeiten“, AP1 bis AP5):
                                deterministischer Zufall (Seed 42), Pegelstufe
                                (Ausblendung, Normalisierung, Hochpass),
                                WAV-Header, Pop-Gleiten 1100→520 Hz,
                                Marimba-Teiltöne (offen und gedämpft), Klick
                                0,08 s / −14 dBFS mit weichem Ausklang,
                                FM-Glocke (Bessel-Seitenbänder, bandbegrenzt),
                                Schroeder-Hall (Kammfilter, Allpass), Münze
                                0,55 s / −10 dBFS als E7- und B7-Glocke mit
                                45 ms Abstand, Hinweis 0,7 s / −11 dBFS als
                                gedämpftes Marimba-Duett G4 dann C5 mit
                                110 ms Abstand und weichem Ausklang, Glitzer
                                (Hochpass 4. Ordnung über 7 kHz, 23-Hz-
                                Flimmern, klingt ab), Erfolg 1,1 s / −8 dBFS
                                als Marimba-Arpeggio mit 70 ms Abstand, Glocke
                                C7 und Glitzer am Ende, Hall 20 %, weicher
                                Ausklang, Pad (reine Sinus mit Vibrato,
                                Anstieg 160 ms, Ausklang ab 1,1 s), Level-
                                Aufstieg 1,6 s / −8 dBFS als Marimba-Arpeggio
                                C5–E6 mit 75 ms Abstand, C-Dur-Pad darunter,
                                zwei Glocken und Glitzer, Hall 22 %, weicher
                                Ausklang, Dur-Prüfung aller fünf Effekte (keine
                                Es/As/B-Töne), Doppel-Lauf byte-identisch
test/unit/gen_icon_test.dart  Wächter des ersetzten Icon-Generators
                                tools/gen_icon.dart (Issue „Neue Bilder
                                übernehmen“, AP1): ohne das Flag
                                `--freigegebene-symbole-ueberschreiben` wird
                                die Ausgabe abgelehnt, kein anderes Argument
                                schaltet ihn aus, die Meldung nennt Flag,
                                Grund und geschützte Dateien
test/unit/gen_icon_vordergrund_test.dart
                                Herunterrechnen und PNG-Codec von
                                tools/gen_icon_vordergrund.dart (Issue „Neue
                                Bilder übernehmen“, AP1): Flächenmittel bei
                                ganzen und nicht-ganzzahligen Maßen, Alpha-
                                Wichtung ohne dunklen Saum, Lesen/Schreiben
                                verlustfrei, RGB mit Alpha 255, abgelehnte
                                Varianten mit Grund; die vier Vordergründe im
                                Branch sind pixelidentisch zur Ausgabe des
                                Werkzeugs aus dem freigegebenen xxxhdpi-
                                Vordergrund (K1, Entscheidung B)
test/unit/geldstueck_bilder_test.dart
                                Geldstück-Bilder (Issue „Neue Bilder
                                übernehmen“, AP2 – Neue Euro-Münzen): die acht
                                Münz-PNGs sind gültig (Signatur, IHDR, IEND)
                                und haben die bisherigen Maße (290–438 px),
                                sind byte-identisch zu den freigegebenen
                                Vorlagen (SHA-256) und dekodieren mit deckender
                                Mitte, transparentem Rand und Durchmessern in
                                der Reihenfolge und Annäherung der echten
                                Millimeter (1 ct < 2 ct < 10 ct < 5 ct < 20 ct
                                < 1 € < 50 ct < 2 €); die drei Scheine tragen
                                die Prüfsumme des freigegebenen Spielgelds (K7)
test/ui/                        UI-Qualitätssicherung: Helfer + Screen-Tests
                                (Bedienbarkeit, Überlappung, Overflow, Goldens;
                                charakter_erstellung_ui_test: Auswahl-Chips
                                lesbar in allen vier Prüfgrößen, AP6;
                                goldens_test: Struktur-Test „Goldens der
                                Entwicklung nur unter test/ui/goldens, jede
                                Datei genau einmal verglichen, kein
                                Analyzer-Test in der Suite der Entwicklung“
                                (AP6) und die Goldens der Entwicklung in
                                einer Datei – Start-Screens (AP10),
                                Garderobe, Ort Geldstadt (ganzer Ort seit
                                AP6 des Issues „Spielstand sicher
                                speichern …“),
                                Minispiele, Bank mit Sparziel-Feier,
                                Belohnung und Level-Feier, Gruppen je
                                früherer Datei; seit AP1 des Issues
                                „Testsuite verschlanken“ je Screen genau
                                ein Golden in der Auflösung der Zielgeräte
                                (1920×1200) für den normalen Lauf;
                                design_system_test: Design-Tokens,
                                buildAppTheme und Theme-Zentralität
                                (Kriterium 18, AP6);
                                welt_screen_ui_test, bank_ui_test,
                                minispiele_ui_test: Fortschritts-Chip,
                                12-dp-Abstände und Kisten-Raster auf den
                                echten Screens, AP8 der UI-Überholung 2;
                                bank_ui_test seit AP1 des Issues „Sparziel
                                bleibt nach der Feier bei 5 €“ auch mit dem
                                Ablauf Feier → „11,40 € / 15,00 €“ →
                                Neustart → zweite Feier bei 15,40 € →
                                „15,40 € / 20,00 €“;
                                overlay_screens_quer_test: alle in AP3
                                umgestellten Screens mit Kosmo-Leiste über alle
                                sieben Prüfgrößen inkl. Phone-Quer 844×390,
                                926×428 und 736×414 dp;
                                layout_check_test (AP4): Gegenproben des
                                erweiterten Layout-Checks am Widget-Baum
                                (überlappte Leiste/Rakete/Chip, Dialog-Überlauf,
                                halbe Rakete, defekte Maske) und der Check auf
                                „Münzen sortieren“ samt Ergebnis-Dialog auf den
                                drei Phone-Quer-Größen und Tablet-Quer mit
                                Systemleisten; minispiel_zurueck_pfeil_test
                                (Issue „Haus-Symbol bedeutet mal Start, mal
                                einen Schritt zurück“, AP1): im Minispiel
                                Pfeil statt Haus, Tipp und Zurück-Geste → Ort;
                                haus_symbol_nur_welt_start_test (dasselbe
                                Issue, AP2): auf Spielwelt, Ort-Rahmen, Bank
                                und Garderobe genau ein Haus im Zurück-Knopf,
                                kein linker Pfeil, Tipp → Spielwelt bzw.
                                Start)
test/ui/eisdiele_ui_test.dart   Eisdiele (Issue „Sechs neue Welten“, AP1) auf
                                quer_1280x800 und quer_1920x1200: „Los!“ startet
                                das Spiel, jeder Tag bietet „Eis kaufen“ und
                                „Sparen“, nach einem Misserfolg startet
                                „Nochmal“ neu, jeden Tag sparen führt zur
                                Belohnung und zurück zum Wunschmond mit
                                Häkchen – ohne Layout-Fehler (AK4); mit 10
                                Jahren auf dem Fire HD 10 acht Tage, Eis 2 €,
                                am ersten Tag erklärt Kosmo ohne Geld freundlich
                                (AK5); in der Nochmal-Phase bleibt die
                                Wunsch-Karte als Geschenk mit 4 € als Münzen
                                stehen, ohne den „Nochmal“-Knopf zu überlappen,
                                nach „Nochmal“ steht der Platzhalter (Hinweis
                                des Tests zu PR #33); „Nochmal“ in der Belohnung schließt die
                                Feier, startet Tag 1 neu, die zweite Runde
                                feiert mit eigenem Lohn (Sterne und Geld
                                addieren sich, am Ort bleibt die bessere
                                Sternzahl), „Weiter“ führt zum Wunschmond mit
                                Häkchen (Review zu PR #33); Preise in Stufe 1
                                als 1-€-Stücke (Eis ein Stück, Wunsch 4 €
                                vier Stücke), ab Stufe 3 die größte Münze mit
                                Ziffer (Eis 2 € ein Stück); mit 9 Jahren
                                (Stufe 2) auf dem Fire HD 10 mit
                                Systemleisten: sechs Tage, Wunsch 5 € als fünf
                                1-€-Stücke am Tag 3, sechs Tage sparen →
                                sechs Stücke im Schwein, die längsten Reihen
                                bleiben in ihren Karten, ohne Layout-Fehler
                                (Review zu PR #35)
test/ui/rucksack_ui_test.dart   Brauchwas betreten und Rucksack packen (Issue
                                „Sechs neue Welten“, AP4; Rolle Entwicklung):
                                Brauchwas freigeschaltet, Kosmo stellt ihn per
                                Sprach-Fake vor, drei Kacheln mit
                                verschiedenen Bildern, Rucksack offen, die
                                anderen zwei mit Schloss (Tipp → Kosmo
                                „noch zu“); Rucksack auf 1280×800 und
                                1920×1200 mit 7 Jahren: vier Kacheln, zwei
                                Fächer, Szene, Kosmo nennt das Ziel, „Los!“,
                                Haken zu früh, Versuchung bleibt liegen,
                                nötige Sachen in den Fächern, „Fertig!“ →
                                Belohnung mit zwei Sternen, „Weiter“ zur
                                Kachel mit Häkchen; mit 10 Jahren acht
                                Kacheln, vier Fächer, drei Sterne, „Nochmal“
                                legt einen neuen Ausflug auf; mit 9 Jahren
                                sechs Kacheln und drei Fächer; überall
                                Touch-Ziele ≥ 48 dp, keine Überlappung
test/ui/einkaufswagen_ui_test.dart  Einkaufswagen (Issue „Sechs neue
                                Welten“, AP5; Rolle Entwicklung): Ablauf
                                auf 1280×800 und 1920×1200 mit 7 Jahren –
                                Intro, „Los!“, Kasse zu früh (die
                                fehlenden Zettel-Bilder hüpfen), Wunsch im
                                Wagen, Zettel-Waren bis „zu teuer“ (rote,
                                hüpfende Karte, rote Münzen), Umplanen
                                (kein Hüpfen mehr), Belohnung mit einem
                                Stern, „Weiter“ zur Kachel mit Häkchen;
                                mit 9 Jahren acht 1-€-Stücke unter dem
                                Geldsack (jede Münze in der Karte und
                                ≥ 28 dp – Nachbericht zu PR #39), Kasse
                                zu teuer (mitten im Hüpfer liegen alle
                                Münzen in der Karte), „Nochmal“ ohne
                                Hüpfen und zweite Runde; mit 10 Jahren
                                Ziffern ab Stufe 3 und „Nochmal“; in
                                jeder Phase alle Münzen in ihren Karten,
                                Touch-Ziele ≥ 48 dp, keine Überlappung,
                                kein Overflow
test/ui/kosmo_hunger_ui_test.dart
                                Kosmo hat Hunger (Issue „Sechs neue Welten“,
                                AP6; Rolle Entwicklung): Ablauf auf
                                1280×800 und 1920×1200 mit 7 Jahren – Intro
                                (Kosmo hungrig, zwei Teller mit Bildern, drei
                                Fächer mit Fragezeichen, Kosmo sagt die
                                Regel), „Los!“, die Süßigkeit (Kosmo lacht
                                erst, kein Weiter – dann Zahnweh mit
                                Zahn-Symbol und zweitem Satz, Fach zeigt den
                                Zahn), „Weiter!“ (Kosmo hat wieder Hunger,
                                frische Teller), der gesunde Teller (Herz,
                                Lob beim Namen), dritte Runde „Fertig!“ →
                                Belohnung „Kosmo ist satt!“ mit zwei Sternen,
                                „Weiter“ zur Kachel mit Häkchen; mit 10
                                Jahren drei Teller und vier Fächer, „Nochmal“
                                und nur Süßigkeiten (ein Stern, Belohnung mit
                                Kosmo mit Zahnweh, freundlicher Satz); als
                                dritter Ort des Brauchwas die Feier in der
                                Übersicht und der Schnäppchen-Stern frei
                                (AK4); in jeder Phase Touch-Ziele ≥ 48 dp,
                                keine Überlappung, kein Overflow, ohne Lesen
test/ui/zwei_laeden_ui_test.dart
                                Zwei Läden (Issue „Sechs neue Welten“, AP7;
                                Rolle Entwicklung): Ablauf auf 1280×800 und
                                1920×1200 mit 7 Jahren – Intro (drei
                                Waren-Fächer mit verschiedenen Waren, beide
                                Läden mit derselben Ware als Bild, Preise als
                                1-€-Stücke ohne Ziffer, Kosmo sagt die Regel,
                                im Intro kein Laden wählbar), „Los!“, der
                                teure Laden (wackelt, beide Preiskarten mit
                                goldener Kante, Kosmo ruft zum Zählen), der
                                günstige Laden (Stern, Kosmo lobt,
                                „Weiter!“), dritter Vergleich „Fertig!“ →
                                Belohnung „Schnäppchen gefunden!“ mit zwei
                                Sternen, „Weiter“ zur Kachel mit Häkchen,
                                die anderen zwei Orte offen (seit AP8/AP9,
                                kein Schloss mehr); mit 9 Jahren
                                vier Vergleiche, 1-€-Stücke in zwei Zeilen
                                und „Nochmal“; mit 10 Jahren Ziffern in
                                40 sp ab Stufe 3; größter Inhalt jeder Stufe
                                (10 € als zehn Stücke, 20 € mit Ziffer) mit
                                Systemleisten auf dem Fire HD 10 über einen
                                Seed; in jeder Phase jede Münze in ihrer
                                Karte, Touch-Ziele ≥ 48 dp, keine
                                Überlappung, kein Overflow, ohne Lesen
test/ui/packung_ui_test.dart Große oder kleine Packung (Issue „Sechs neue
                                Welten“, AP8; Rolle Entwicklung; 10 Abläufe):
                                Ablauf auf 1280×800 und 1920×1200 mit 7 Jahren –
                                Intro (drei Waren-Fächer mit verschiedenen
                                Waren, in beiden Packungen dieselbe Ware als
                                Stück-Symbole, groß vier gegen klein zwei,
                                Gesamtpreis und Stückpreis als 1-€-Stücke ohne
                                Ziffer, kein Text in den Karten und kein
                                Rechenausdruck auf dem Bildschirm, Kosmo sagt
                                die Regel, im Intro keine Packung wählbar),
                                „Los!“, die teure Packung (wackelt, beide
                                Stückpreis-Karten mit goldener Kante, Kosmo
                                verweist auf den Preis je Stück), die günstige
                                Packung (Stern, Kosmo lobt, „Weiter!“), dritter
                                Vergleich „Fertig!“ → Belohnung „Günstig
                                gekauft!“ mit zwei Sternen, „Weiter“ zur Kachel
                                mit Häkchen, Angebots-Detektiv seit AP9 offen;
                                mit 9 Jahren vier Vergleiche, 1-€-Stücke in
                                zwei Zeilen und „Nochmal“; mit 10 Jahren fünf
                                Vergleiche mit Ziffern in 40 sp ab Stufe 3;
                                größter Inhalt jeder Stufe (4 € als vier
                                Stücke, 9 € als neun Stücke in zwei Zeilen,
                                20 € mit Ziffer und zehn Stück-Symbolen) mit
                                Systemleisten auf dem Fire HD 10 über einen
                                Seed; in jeder Phase jede Münze, jede Ziffer
                                und jedes Stück-Symbol in seiner Karte,
                                Touch-Ziele ≥ 48 dp, keine Überlappung, kein
                                Overflow, ohne Lesen; dazu mit 7, 9 und 10
                                Jahren über einen Seed der feinste Vergleich
                                50 ct gegen 1 € (Review zu PR #45): das
                                50-ct-Stück als halbe Münze (`halb`, ClipRect
                                `muenz_haelfte`, halb so breit wie das
                                1-€-Stück, gleiche Höhe, Bild in voller Größe
                                beschnitten), ohne Ziffer die Stückpreis-Reihe
                                der günstigen Packung schmaler, mit 10 Jahren
                                die Ziffer „0,50 €“ daneben; Fehlversuch mit
                                hervorgehobenen Reihen und richtige Wahl
test/ui/angebots_detektiv_ui_test.dart  Angebots-Detektiv (Issue „Sechs neue
                                Welten“, AP9; Rolle Entwicklung; 8 Abläufe):
                                Ablauf auf 1280×800 und 1920×1200 mit 7 Jahren
                                – Kachel ohne Schloss, Intro (drei Fächer mit
                                verschiedenen Waren, drei leere Sterne im Chip,
                                Normalpreis-Karte mit Ware, Laden-Symbol und
                                Münzen, rotes Prozent-Schild mit Münzen, Preise
                                1–5 € als 1-€-Stücke ohne Ziffer, Kosmo sagt
                                die Regel, im Intro nicht urteilbar), „Los!“,
                                das falsche Urteil (Knopf wackelt, beide
                                Preis-Karten mit goldener Kante, Kosmo ruft zum
                                Zählen auf), das richtige (Stempel statt Lupe,
                                Kosmo lobt, „Weiter!“), zwei weitere Fälle →
                                „Fertig!“ → Belohnung „Detektiv-Ehre!“ mit
                                zwei Sternen, „Weiter“ zum Schnäppchen-Stern
                                mit Häkchen, Fleißstern gesperrt; mit 9 Jahren
                                vier Fälle, 1-€-Stücke bis zehn in zwei Zeilen
                                und „Nochmal“; mit 10 Jahren fünf Fälle mit
                                Ziffern in 40 sp und 50 ct als halbe Münze;
                                größter Inhalt jeder Stufe (5 € als fünf
                                Stücke, 10 € als zehn in zwei Zeilen, 20 € mit
                                Ziffer) mit Systemleisten auf dem Fire HD 10
                                über einen Seed; dazu der Abschluss des
                                Schnäppchen-Sterns (AK4: Welt-Feier erst in
                                der Übersicht, Kosmo feiert, Fleißstern ohne
                                Schloss, Zinsinsel gesperrt, Raketenteil); in
                                jeder Phase jede Münze und Ziffer in ihrer
                                Karte, Touch-Ziele ≥ 48 dp, treffbar, keine
                                Überlappung, kein Overflow, ohne Lesen, kein
                                Rechenausdruck, Kosmos Sätze passen in die Blase
test/ui/jobs_ui_test.dart       Jobs auf dem Fleißstern (Issue „Sechs neue
                                Welten“, AP10; Rolle Entwicklung; 14 Abläufe):
                                auf 1280×800 und 1920×1200 der Fleißstern nach
                                dem Schnäppchen-Stern – Kosmo-Intro per
                                Sprach-Fake, drei Kacheln mit verschiedenen
                                Bildern (Jobs, Fleiß-Uhr und Limonadenstand
                                seit AP11/AP12 ohne Schloss; Tippen auf den
                                Limonadenstand öffnet sein Spiel); mit
                                7 Jahren durch alle drei Jobs (Wahl, Blumen
                                blühen, Flecken weg, falsche Kiste wackelt mit
                                Kosmo-Erklärung, richtige Kiste) bis zur
                                Belohnung „Alle Jobs geschafft!“ mit zwei
                                Sternen, „Weiter“ zum Fleißstern mit Häkchen,
                                Zinsinsel gesperrt; mit 9 Jahren vier Einheiten
                                und „Nochmal“ in der Belohnung, mit 10 Jahren
                                fünf Einheiten, 2 € je Einheit mit Ziffer, drei
                                Kisten; Ablauf der Uhr → „Nochmal“ → Wahl;
                                Lohntopf mit 13 € (gemeldeter Fall aus PR #48:
                                eine abgelaufene Uhr) und 21 € (drei Uhren) –
                                jedes 1-€-Stück im Topf und zählbar, Balken in
                                voller Breite rechts, kein Layout-Fehler;
                                Balken füllt sich von links; Gießkanne unter
                                der Blumenreihe (beide Tablets); „Nochmal“-Knopf
                                mit Koralle-Symbol, Belohnung weiß auf Lila – in
                                jeder Phase Touch-Ziele ≥ 48 dp, keine
                                Überlappungen, Kosmos Sätze passen in die Blase
test/ui/fleiss_uhr_ui_test.dart Fleiß-Uhr auf dem Fleißstern (Issue „Sechs
                                neue Welten“, AP11; Rolle Entwicklung; 4
                                Abläufe): mit 7 Jahren auf 1280×800 und
                                1920×1200 durch die Runde („Los!“ startet die
                                Uhr 90 s, jede Aufgabe mit Ring, Haken und Lohn
                                im Topf, drei Aufgaben → Belohnung „Alle
                                Aufgaben geschafft!“ mit drei Sternen, „Weiter“
                                zum Fleißstern mit Häkchen, Zinsinsel gesperrt);
                                mit 9 Jahren vier Aufgaben, 80 s, Ticken bei 20
                                und 40 s, volle Uhr während einer Arbeit
                                („Nochmal“, Lohn bleibt), zweite Runde mit
                                weniger Sternen; mit 10 Jahren fünf Aufgaben,
                                70 s, Ziffern, letzte Aufgabe 2 €; in jeder
                                Phase Touch-Ziele ≥ 48 dp, keine Überlappungen,
                                Kosmos Sätze passen in die Blase
test/ui/limonadenstand_ui_test.dart  Limonadenstand auf dem Fleißstern (Issue
                                „Sechs neue Welten“, AP12; Rolle Entwicklung;
                                6 Abläufe): mit 7 Jahren auf 1280×800 und
                                1920×1200 durch die Runde – Kachel ohne
                                Schloss, Kosmo-Anleitung, „Los!“, Plus/Minus
                                bis fünf Krügen (Restgeld zählt mit, 20
                                Becher), „Preis festlegen“ (1 € / 2 €, nur die
                                zahlenden Kunden leuchten), „Verkaufen!“ (nur
                                der Kunde an der Reihe ist antippbar, Tipphand,
                                Haken, Kasse 1 € → 4 €), Belohnung „Gewinn
                                gemacht!“ mit drei Sternen, Ergebnis-Karte
                                (3 € Gewinn, Ausgaben, Einnahmen), „Weiter“ zum
                                Fleißstern mit Häkchen, Zinsinsel gesperrt; mit
                                9 Jahren Preis 2 € (Kunden mit 1 €: rotes X,
                                Kasse und Ergebnis folgen den Käufen, „Nochmal“
                                bzw. Belohnung nach Vorzeichen) sowie Verlust
                                (vier Krüge) → „Nochmal“ mit derselben
                                Schlange → ein Krug: vier Käufe, fünfter Kunde
                                mit leerem Becher, Gewinn; mit 10 Jahren sechs
                                Kunden, Ziffern in 40 sp (`AppText.zahl`:
                                Restgeld, Kasse, Krugpreis, Becherpreis und
                                Ergebnis in voller Größe, beim Kunden unter
                                seinen 28-dp-Münzen), 0,50 € als halbe Münze,
                                50-ct-Schritte bis 3 €, Gleichstand; sind Jobs
                                und Fleiß-Uhr geschafft, schafft der Gewinn den
                                Fleißstern (Welt-Feier liegt an, Zinsinsel
                                frei, drei Häkchen); die Schlange liest der
                                Test aus den Münz-Reihen; in jeder Phase
                                Touch-Ziele ≥ 48 dp, keine Überlappungen,
                                Kosmos Sätze passen in die Blase
test/ui/leihen_ui_test.dart  „Leihen kostet etwas“ auf der Zinsinsel (Issue
                                „Sechs neue Welten“, AP14; Rolle Entwicklung;
                                5 Abläufe): mit 7 Jahren auf 1280×800 und
                                1920×1200 durch die Runde – Kachel ohne
                                Schloss, Kosmo-Anleitung („Kosmo leiht dir
                                Geld! …“), fünf 1-€-Stücke im Angebot, „Los!“,
                                „Geld nehmen“, fünf Stücke als Knöpfe zurück
                                (Kosmo zählt mit, Fächer füllen sich, Fortschritts-
                                Sterne), „Fertig“ ohne die rote Münze (Kosmo
                                erklärt, Wackler, kein Erfolg), rote Münze aus
                                dem eigenen Beutel → Belohnung „Alles
                                zurückgegeben!“ mit zwei Sternen und der Hand
                                als Abzeichen, „Nochmal“ → drei Sterne,
                                „Weiter“ zur Zinsinsel mit Häkchen, Herzstern
                                gesperrt; mit 9 Jahren fünf 1-€-Stücke ohne
                                Ziffern, mit 10 Jahren fünf 2-€-Stücke, die
                                rote Münze so groß wie ein Stück, Ziffern in
                                40 sp („10 €“, „12 €“, „2 €“); in jeder Phase
                                Touch-Ziele ≥ 48 dp, keine Überlappungen,
                                Kosmo (Rakete) hält ≥ 12 dp Abstand zu seiner
                                Angebots-Karte und zur Kopfzeile (Szene:
                                16 dp), Kosmos Sätze passen in die Blase; die
                                Zinsinsel-Kacheln (Leihen offen, Sparen-oder-
                                Leihen mit Schloss, verschiedene Bilder)
test/ui/helpers/ui_checks.dart  Messhelfer der UI-Tests: Treffer, 48 dp,
                                Überlappung, Kosmo-Leiste, 12-dp-Abstand
                                (pruefeMindestAbstand) und Reihe/Raster
                                (pruefeRaster)
test/ui/helpers/spiel_oeffnen.dart Ablauf-Helfer der UI-Tests (…Oeffnen:
                                echter Weg bis zum Screen); seit AP1 des
                                Issues „Testsuite verschlanken“ auch
                                startBegruessungOeffnen und ortGeldstadtOeffnen
                                als gemeinsamer Weg der Goldens in normaler
                                und langsamer Prüfgröße; seit AP4 des Issues
                                „UI-Überholung 2 – Teil 3“ auch
                                geldstadtVierKistenOeffnen (Set 2 mit vier
                                Kisten) und geldstadtBelohnungOeffnen (Runde
                                bis zum Ergebnis-Dialog „Geschafft!“)
test/ui/helpers/minispiel_faelle.dart  Die Minispiele der Kosmo-Tests mit
                                ihrem Weg durch die App (Liste minispiele) –
                                gemeinsam für die Kosmo-Tests und die Fotos
                                im langsamen Lauf
test/ui/goldens/                Goldens: committete Vergleichsbilder je Screen
                                und Prüfgröße (36 Dateien, nur Querformat;
                                jeder Screen in 1280×800 und 1920×1200, die
                                Feiern seit AP1 des Issues „Testsuite
                                verschlanken“ auch in 1920×1200; seit AP4 des
                                Issues „UI-Überholung 2 – Teil 3“ zusätzlich
                                je drei Phone-Quer-Goldens 844×390, 926×428,
                                736×414 dp für „Münzen sortieren“ mit vier
                                Kisten und den Ergebnis-Dialog „Geschafft!“;
                                seit AP1 des Issues „Alters-Dialog im
                                Querformat“ je drei Goldens in 1280×800,
                                1920×1200 und 2576×1189 für den Alters-Dialog
                                `alters_dialog_*` und den Charakterbogen
                                `charakterbogen_*`) –
                                die einzige
                                Golden-Stelle im Projekt; das 1920×1200-Golden
                                je Screen vergleicht der normale Lauf, das
                                1280×800-Golden und die Phone-Quer-Goldens nur
                                der langsame Lauf; die
                                früheren Abnahme-Goldens unter
                                test/abnahme/goldens sind seit AP6 des
                                Issues „Spielstand sicher speichern …“
                                entfernt
test/langsam/                   Bildschirmfoto-Tests in weiteren Auflösungen
                                mit dem Tag `langsam` (Issue „Testsuite
                                verschlanken“, AP1; nur im langsamen Lauf
                                `flutter test --tags langsam`, nicht im
                                Abnahme-Befehl): goldens_langsam_test – je
                                Screen das Golden in 1280×800, seit AP4 des
                                Issues „UI-Überholung 2 – Teil 3“ die
                                Phone-Quer-Goldens von „Münzen sortieren“ und
                                Ergebnis-Dialog, seit AP1 des Issues
                                „Alters-Dialog im Querformat“ die Goldens von
                                Alters-Dialog und Charakterbogen in 1280×800
                                und 2576×1189, seit AP1 des Issues
                                „Level-Aufstieg-Feier im Querformat“ das
                                Golden der Level-Feier in 2576×1189
                                (1280×800 wie bisher);
                                kosmo_fotos_langsam_test – Fotos der Orte
                                und Minispiele mit mehrzeiligem Kosmo-Text in
                                den drei weiteren Viewports nach
                                build/abnahme-bilder
test/helfer/pruefgroessen.dart  Die Querformat-Prüfgrößen als zentrale
                                Konstanten: die beiden Tablet-Größen
                                pruefgroessen (1280×800, 1920×1200, Reihenfolge
                                klein vor groß, unverändert), dazu seit AP4 des
                                Issues „UI-Überholung 2 – Teil 3“ die drei
                                Phone-Quer-Größen phoneQuerGroessen (844×390,
                                926×428, 736×414 dp) mit Safe-Area-Insets
                                phoneQuerSafeAreaInsets (47/24/47/34 dp), seit
                                AP1 des Issues „Alters-Dialog im Querformat“
                                die Größe phoneQuerGross (2576×1189, ohne
                                Insets) und alleQuerPruefgroessen; dazu
                                aufloesungNormal (1920×1200) und
                                aufloesungenLangsam (1280×800) für die
                                Bildschirmfoto-Tests
test/helfer/alters_abfrage.dart Helfer für Ablauf-Tests: alterBeantworten
                                (Altersabfrage, AP2) und alterAendern (Kosmo-
                                Knopf → Charakterbogen, AP3)
test/helfer/screen_pruefer.dart Gemeinsamer Screen-Prüfer: Screen-Fälle aus
                                den Registries plus Zwischenstände (AP9),
                                Prüfungen 1–5 (Fehlerstil, Wortumbruch,
                                Abschneiden inkl. verdecktem Text, Überlappung,
                                12-dp-Abstand) auf den Render-Objekten
test/helfer/bekannte_befunde.dart Bekannte Befunde je Screen (Schlüssel →
                                Grund und Paket) und globale Ausnahmen; der
                                Entwicklungstest gleicht jeden Prüfer-Lauf damit
                                ab – die Liste darf nur schrumpfen (AP1b) und
                                ist seit AP9 leer
test/helfer/bild_pixels.dart    Pixel-Probe für Widget-Tests: Bild eines
                                Repaint-Bereichs aufnehmen und Pixel lesen
                                (deckt eine Dialog-Karte ab?)
test/helfer/layout_check.dart   Erweiterter Layout-Check (UI-Überholung 2,
                                Teil 3 – AP4): die sieben Prüfgrößen
                                siebenPruefgroessen (vier Tablet-Größen mit
                                Systemleisten 32/48 dp plus drei Phone-Quer-
                                Größen mit Insets 47/24/34 dp) und
                                setzePruefViewport; reine Rechteck-Funktionen
                                (rechteckeUeberlappen – Randberührung gilt
                                nicht –, liegtVollstaendigIn,
                                ueberlappungsCheckNichtBedienbar,
                                kistenUeberLeisteCheck, dialogUeberlaufCheck,
                                dialogInhaltUndRaketeCheck) und die
                                Widget-Baum-Prüfung pruefeErweiterteLayout-
                                Regeln (nicht bedienbare Elemente gegen Kisten
                                und Bedienelemente, Dialog-Überlauf, Rakete,
                                Maske per Hit-Test) samt
                                erwarteErweiterteLayoutRegeln
test/helfer/symbol_finder.dart Finder `symbol(Symbol.stern)` für die eigenen
                                Symbole (Ersatz für `find.byIcon`) und
                                `bildOhneSymbol()` für Bilder wie die Kosmo-
                                Figur; exportiert `Symbol`
test/helfer/companion_pruefung.dart  Prüfhelfer „Kosmo verdeckt nichts“
                                (Issue Kosmo/AP1+AP2): vier Viewports (800×1280 px
                                @1,0, 1920×1200 px @1,5, je hoch/quer),
                                300-Zeichen-Text, KosmoTextSchalter/
                                mitKosmoText, appMitKosmoTextStarten/
                                ortMitKosmoTextOeffnen/
                                minigameMitKosmoTextOeffnen und
                                pruefeCompanionFrei
                                (Blase in der Fläche, keine Überlappung,
                                Hit-Test in der Mitte jedes interaktiven
                                Elements, ≥ 48 dp, kein Overflow); seit AP1
                                des Issues „Testsuite verschlanken“ die
                                benannten Viewports und fotoViewportNormal
                                (Zielgerät quer) bzw. fotoViewportsLangsam
                                (die drei weiteren) für die Bildschirmfotos
test/helfer/spielstand_0_2_0.dart  Fixtur „Spielstand im Format 0.2.0“
                                (Blocker „Level-Aufstieg“, AP2 – AK5): der
                                Spielstand als JSON-Text, wie ihn 0.2.0 auf
                                das Gerät geschrieben hat (Spielstand-Version
                                3, 830 XP → Level 9, Alter 6, alle Orte der
                                ersten Welt geschafft, levelAufstiegAusstehend
                                true) samt spielstand020() – dekodiert wie die
                                Datei-Persistenz liest; für InMemoryPersistence
                                der Tests (auch der Abnahmetest der Rolle Test)
test/unit/widgets_test.dart    Logik der reservierten Fläche (Funktion
                                gruppeCompanionFlaeche, früher
                                companion_flaeche_test.dart): Layoutwahl,
                                Blasenhöhe, Rechteck-Helfer, Test-Hook,
                                begrenzte Blase, Bild-Demo-Slot; dazu Garderobe
                                (gruppeAnkleide) und Spielwelt (gruppeWorldScreen)
                                (Issue Kosmo/AP1+AP2), das Zieh-Objekt mit
                                zwei Fingern (gruppeZiehObjektEinFinger, Issue
                                „Spielstand sicher speichern“, AP5) und Bilder
                                in Anzeigegröße (gruppeAnzeigeBild, derselbe
                                Issue AP9 – AK18: Pixelgröße je DPR und
                                Originalgröße, jede Ebene als ResizeImage,
                                Hintergrund über der längeren Screen-Seite,
                                echt dekodierte Größe klein wie angezeigt und
                                nie über dem Original, gemeinsamer Cache-
                                Schlüssel, Originalgrößen der Dateien)
test/ui/orte_kosmo_frei_test.dart  Jeder Ort × vier Viewports mit
                                mehrzeiligem Kosmo-Text: pruefeCompanionFrei
                                und echter Tipp auf Startkarte und Haus-Knopf
                                (Issue Kosmo/AP1, AK1–AK3); Fotos nach
                                build/abnahme-bilder (Regression, kein
                                Kriterium) im normalen Lauf nur im Viewport
                                der Zielgeräte
test/ui/minispiele_kosmo_frei_test.dart  Jedes Minispiel × vier Viewports mit
                                mehrzeiligem Kosmo-Text: pruefeCompanionFrei
                                mit Spielfeld, feste Lage der Fläche, echte
                                Runde (Ziehen/Tippen), Tipp auf die Blase liest
                                den Quelltext vor, Drehen des Tablets
                                (Issue Kosmo/AP2, AK5–AK8); Fotos nach
                                build/abnahme-bilder (Regression, kein
                                Kriterium) im normalen Lauf nur im Viewport
                                der Zielgeräte
test/abnahme/                   Abnahmetests (Rolle Test): Ablauf-, Layout-
                                und Sentry-Prüfungen ohne eigene Goldens
                                (seit AP6 des Issues „Spielstand sicher
                                speichern …“); dazu die Struktur-Tests
                                testsuite_ap6_kein_analyze_test (kein
                                Analyzer als Prozess in der Testsuite) und
                                testsuite_ap6_goldens_eine_stelle_test
                                (Goldens nur unter test/ui/goldens, keine
                                Doppelten, jede Datei genau ein Vergleich)
test/abnahme/sechs_welten_ap1_wunschmond_test.dart  Abnahme AP1 des Issues
                                „Sechs neue Welten“ (Rolle Test, mit
                                sechs_welten_ap1_kit.dart): Bestandskind mit
                                Fortschritt nur in der ersten Welt sieht
                                sieben Planeten in fester Reihenfolge, sechs
                                gesperrt mit Schloss, Kosmo nennt jeden beim
                                Namen und sagt kindgerecht, was noch fehlt,
                                Sterne und Häkchen unverändert – in der Datei
                                und nach Neustart (AK1); Kind mit drei
                                geschafften Orten der ersten Welt: Wunschmond
                                frei und betretbar, drei Orts-Kacheln mit
                                Bildern, Eisdiele offen, die anderen beiden
                                mit Schloss, Tipp darauf → Kosmo „noch zu“
                                (AK2); Kosmo stellt den Wunschmond per
                                Sprachausgabe vor (AK3)
test/abnahme/sechs_welten_ap2_rennen_test.dart  Abnahme AP2 des Issues „Sechs
                                neue Welten“ (Rolle Test, mit
                                sechs_welten_ap2_kit.dart): Rennen-Kachel
                                offen, Durchfahrten auf Fire HD 10 und Lenovo
                                Tab M10 Plus mit wachsender Rakete, Münze,
                                Ziel und Uhr je Altersstufe (7/9/10 Jahre),
                                Ablauf der Zeit, Belohnung mit Sternen,
                                „Nochmal“ im Overlay und im Spielfeld,
                                „Weiter“ zur Kachel mit Häkchen und Fortschritt
                                in der Datei (AK1–AK3)
test/abnahme/sechs_welten_ap7_zwei_laeden_test.dart  Abnahme AP7 des Issues
                                „Sechs neue Welten“ (Rolle Test, mit
                                sechs_welten_ap7_kit.dart): Schnäppchen-Stern
                                nach dem Brauchwas betretbar, drei Orte als
                                Kacheln mit Bildern, Kosmo stellt ihn per
                                Sprachausgabe vor (AK1/AK2); Zwei Läden mit
                                Fehlversuch, Stern, „Weiter!“/„Fertig!“,
                                Belohnung, „Nochmal“, Häkchen und Fortschritt
                                in der Datei (AK3); Preise als Münz-Reihen je
                                Altersstufe 7/9/10 gegen Tabelle 1 (AK4/AK5)
                                und derselbe Ablauf auf dem Lenovo Tab M10
                                Plus (AK5); in jeder Phase Touch-Ziele
                                ≥ 48 dp, keine Überlappung
test/abnahme/sechs_welten_ap8_packung_test.dart  Abnahme AP8 des Issues
                                „Sechs neue Welten“ (Rolle Test, mit
                                sechs_welten_ap8_kit.dart): Kachel „Große oder
                                kleine Packung“ offen, ein Tipp öffnet das
                                Spiel, Kosmo erklärt per Fake-Sprachausgabe;
                                Intro mit beiden Packungen, Gesamtpreis und
                                „ein Stück kostet“ nur als Münz-Reihen, kein
                                Text in den Karten bis Stufe 2, ab Stufe 3 nur
                                Ziffern, kein Rechenausdruck; Fehlversuch
                                (Wackler, goldener Rand an beiden
                                Stückpreis-Karten), richtige Wahl (Stern,
                                „Weiter!“/„Fertig!“), Belohnung „Günstig
                                gekauft!“, „Nochmal“, Häkchen, Fortschritt in
                                der Datei und nach Neustart (AK1); Zahl der
                                Vergleiche je Altersstufe 7/9/10 gegen
                                Tabelle 1 (AK2); in jeder Phase Touch-Ziele
                                ≥ 48 dp, keine Überlappung, auch auf dem
                                Lenovo Tab M10 Plus (AK3)
test/abnahme/orte_test.dart     Regressionssuite Orte (Issue „Testsuite
                                verschlanken“, AP2): Spielwelt-Übersicht mit
                                Ortskacheln, Orte betreten und verlassen,
                                Kosmo mit mehrzeiligem Hinweis im Ort (Kosmo-
                                Prüfung aus test/helfer/
                                companion_pruefung.dart) – 17 Tests nur im
                                Querformat; fasst fünf frühere Abnahme-Dateien
                                zusammen, der Kopfkommentar listet Funktion →
                                Test
test/abnahme/minispiele_test.dart Regressionssuite Minispiele (Issue „Testsuite
                                verschlanken“, AP3): Münzen sortieren,
                                Einkaufen, Sparabenteuer – Durchspielen,
                                Anleitung, freundliche Fehler mit
                                wiederholtem Tipp, Belohnung, Zwei-Finger-Zug,
                                Kosmo mit mehrzeiligem Hinweis, UI-Prüfung,
                                Stand der Vergleichsbilder und die mit den
                                alten Dateien entfernten Bank-Tests (Sparziel-
                                Feier, Einzahlung) – 34 Tests nur im
                                Querformat; fasst acht frühere Abnahme-Dateien
                                zusammen, der Kopfkommentar listet Funktion →
                                Test
test/abnahme/bank_test.dart     Regressionssuite Bank (Issue „Testsuite
                                verschlanken“, AP4): UI-Prüfung, Overflow und
                                SafeArea, Durchspielen, 12-dp-Abstände im
                                Golden-Ablauf vor und nach Einzahlung,
                                Sparziel-Feier, knapper Platz mit vollem
                                Geldsack, XP-Chip im HUD, Kisten-Raster in
                                „Münzen sortieren“ (Runde 1 und 2, nach
                                Fehler, knappes Querformat) und vier
                                Gegenproben – 23 Tests nur im Querformat;
                                fasst drei frühere Abnahme-Dateien zusammen,
                                der Kopfkommentar listet Funktion → Test
test/abnahme/garderobe_test.dart Regressionssuite Garderobe (Issue „Testsuite
                                verschlanken“, AP5): Fortschritt, Level-Aufstieg
                                und Garderobe im gemeinsamen Durchlauf (HUD,
                                Level-2-Feier, Kappe über 6 Sterne, Zauberhut
                                über Level 2, Anziehen und Ausziehen), UI-Prüfung
                                mit Overflow und SafeArea, Golden-Ablauf ohne
                                Fortschritt, ein Kopf-Teil in der Reihe „Kopf“,
                                gesperrt bleibt gesperrt, Altstand mit mehreren
                                Kopf-Teilen sowie Kopfzeile ohne Kleiderbügel-
                                Feld und Abstände – 13 Tests nur im Querformat;
                                fasst vier frühere Abnahme-Dateien zusammen,
                                der Kopfkommentar listet Funktion → Test
test/abnahme/speichern_test.dart Regressionssuite Speichern (Issue „Testsuite
                                verschlanken“, AP6): atomares Speichern mit
                                Sicherung, Start aus der Sicherung bei
                                abgeschnittener oder leerer Hauptdatei, 20+
                                schnelle Änderungen ohne await, strikte
                                Serialisierung, robustes Laden (falsche Typen,
                                Liste, fehlende/unbekannte Version), Rundlauf
                                mit Neustart sowie Altstand-Übernahme offline –
                                12 Tests; fasst fünf frühere Abnahme-Dateien
                                zusammen, der Kopfkommentar listet Funktion →
                                Test
test/abnahme/fehlerberichte_test.dart Regressionssuite Fehlerberichte (Issue
                                „Testsuite verschlanken“, AP7): Einbindung von
                                sentry_flutter und Bau-Variablen,
                                fehlerberichteAktiv, echter Start ohne Schlüssel
                                (1280×800 und 1920×1200), Datenschutz-Optionen,
                                Breadcrumb-Filter, Fangstellen statisch und
                                gespielt (Speicher voll, ohne Sprache/Audio),
                                INTERNET-Berechtigung, kein Test startet Sentry,
                                keine Sitzungsverfolgung und keine native
                                Android-Aktivierung, keine Nutzer- oder
                                Geräte-Kennung sowie widerspruchsfreie
                                README-Beschreibung – 14 Tests; fasst acht
                                frühere Abnahme-Dateien zusammen, der
                                Kopfkommentar listet Funktion → Test
test/abnahme/struktur_test.dart Strukturprüfungen des Issues „Testsuite
                                verschlanken“ (Rolle Test, ungetaggt, 35 Tests):
                                Tag-Deklaration und -Verteilung (AK1–AK3, AK5),
                                sechs Regressionssuiten mit 1:1-Kopfkommentar
                                und REGRESSION.md-Abgleich (AK6–AK23),
                                Laufzeiten-Abschnitt im README (AK24) sowie
                                Ausschluss von Unit-Test-Dateien aus
                                test/REGRESSION.md (AK27)
test/abnahme/figur_oben_rechts_ap1_test.dart Abnahme AP1 des Issues
                                „Garderobe oben rechts: nur ein Knopf führt in
                                die Garderobe“: Tipp auf die Figur öffnet die
                                Garderobe nicht, Tipp auf den Kleidungs-Knopf
                                öffnet sie, Garderobe und Kosmo-Knopf laufen
                                weiter – 5 Tests auf 1280×800 und 1920×1200
test/abnahme/start_screen_kompakt_test.dart Layout-Test zu AP1 des Issues
                                „Startbildschirm: ‚Los geht's!‘ verdeckt die
                                Begrüßung“ (laut Issue von Entwicklung
                                angelegt): Start-Begrüßung auf dem Pixel 7 Pro
                                (891×411 dp, Status- und Gestenleiste 24/24) –
                                Begrüßung, große Rakete (96 dp) und „Los geht's!“
                                überlappen sich nicht, liegen im Bild, kein
                                Overflow; Gegenprobe Tablet 1280×800: Rakete
                                180 dp, Layout unverändert
test/abnahme/eltern_ap1_test.dart Abnahme AP1 des Issues „Eltern-Bereich mit
                                Erwachsenen-Sperre …“ (Rolle Test, 8 Tests):
                                Knopf „Für Eltern“ ersetzt `kosmo_knopf`, Sperre
                                mit Ziffernfeld, drei Fehler schließen, richtige
                                Lösung öffnet die Eltern-Seite, geändertes Alter
                                überlebt das Neuladen, Pflichtabfrage beim
                                ersten Start unverändert – auf der echten App
                                mit Datei-Persistenz im Temporärverzeichnis
test/abnahme/eltern_ap2_test.dart Abnahme AP2 desselben Issues (Rolle Test,
                                4 Tests, mit echten Neustarts): Ton-Schalter nur
                                über Sperre und Eltern-Seite erreichbar, Zustand
                                überlebt den Neustart (AK6); Töne und Sprache
                                aus lassen FakeSoundService und
                                FakeSpeechService leer, stop bleibt wirksam
                                (AK7); soundAn/spracheAn überleben das
                                Neuladen, Altstand ohne die Felder lädt mit
                                „an“ (AK8); dazu das Layout der Eltern-Seite im
                                Phone-Querformat (Schalter nebeneinander)
test/REGRESSION.md              Entfernte Abnahme-Dateien mit dem verbleibenden
                                Test derselben Abdeckung (Issue „Testsuite
                                verschlanken“; abgeschlossen für alle sechs
                                Bereiche AP2–AP7: 33 entfernte Abnahme-Dateien,
                                keine Unit-Test-Datei entfernt)
```

Der Spielstand liegt als JSON-Datei (`muenzrakete_spielstand.json`) im
Application-Support-Verzeichnis des Geräts und wird bei jeder Änderung sofort
gespeichert (Start-Screen bestätigen, Belohnungen aus Minispielen,
Einzahlungen ins Sparschwein …). Das Speichern ist atomar: Der neue Stand
wird zuerst in die Zwischendatei `muenzrakete_spielstand.json.tmp` geschrieben
und erst danach über die Hauptdatei umbenannt – wird die App genau beim
Speichern beendet, ist die Hauptdatei nie leer oder halb geschrieben. Der
Stand vor dem letzten Speichern liegt als Sicherung
(`muenzrakete_spielstand.sicherung.json`, ab dem zweiten Speichern) bereit; ist
die Hauptdatei leer, abgeschnitten oder ungültig, lädt die App die Sicherung
und das Kind setzt bei seinem letzten guten Fortschritt fort.

Alle Schreibvorgänge laufen strikt nacheinander: Die Oberfläche startet
Speicherungen ohne `await` direkt hintereinander (Sparabenteuer: Einzahlen und
Belohnung; Bank: schnelles Einzahlen), die Datei-Persistenz reiht jeden
Vorgang in eine Warteschlange ein – nie schreiben zwei Vorgänge zugleich an
Zwischendatei, Sicherung und Hauptdatei. `GameState` übergibt den Stand als
Callback (`speichern(() => toJson())`), der erst gelesen wird, wenn der
Vorgang an der Reihe ist – am Ende steht so immer der neueste Stand in der
Datei. Ein gescheiterter Vorgang reißt die Kette nicht (sein Fehler geht an
den Aufrufer, der ihn meldet), `clear` reiht sich ebenfalls ein. Ohne
Spielstand startet die
App direkt in der Charaktererstellung, mit vorhandenem Spielstand direkt in der
Spielwelt.

## Konfiguration und Geheimnisse

Die App läuft ausschließlich lokal auf dem Gerät und braucht keinen Server und
kein Konto. Die Sprachausgabe nutzt die TTS-Engine des Android-Systems (auf
Fire OS die mitgelieferte) und braucht dafür keine Google-Dienste und kein
Internet; ist keine deutsche Stimme installiert, bleiben Text und Piktogramme
allein.

**Signierung der Release-APK:** Der Release-Build enthält keinen Schlüssel und
liest keine Signier-Geheimnisse. `android/app/build.gradle.kts` hat im
`release`-Typ keine Signierungskonfiguration mehr – bis zum Issue
„Release-Signing aus Secret“ stand dort der Debug-Schlüssel der Flutter-Vorlage
(`signingConfigs.debug`), sodass die Release-APK mit dem Debug-Schlüssel des
Runners signiert war. Im Repo liegt keine Keystore-Datei (.jks, .keystore, .p12)
und keine `key.properties`; keine Gradle-Datei lädt Signier-Geheimnisse
(`android/.gitignore` sperrt `key.properties`, `*.keystore` und `*.jks` weiter).
Die Signierung übernimmt die Factory beim Ausliefern mit dem Schlüssel aus dem
Environment `muenzrakete` der Registry (Secrets `SIGNIER_SCHLUESSEL`,
`SIGNIER_PASSWORT`, `SIGNIER_ALIAS` – nur Namen; die Werte kennt nur die
Factory, Mechanismus `deploy.signieren`, ohne Projektcode). Die APK aus dem
Projektbau ist deshalb unsigniert und lässt sich so nicht installieren; nur
der Debug-Build (`flutter run`, `flutter build apk --debug`) nutzt weiter den
Debug-Schlüssel des Android-SDK außerhalb des Repos.

Die einzigen Bau-Variablen betreffen die Fehlerberichte (Sentry). Sie werden
zur Bauzeit per `--dart-define` gesetzt und stehen nirgends im Code; die
Factory trägt sie in der Projekt-Registry ein:

- `FEHLERBERICHTE_DSN` – Schlüssel (DSN) des Fehlerdienstes, den nur die
  Factory kennt. Beginnt er nicht mit einer HTTPS-Adresse (leer, Platzhalter
  `{fehlerberichte.dsn}`), startet die App ohne Sentry und meldet nichts.
- `FEHLERBERICHTE_UMGEBUNG` – Name der Umgebung für die Berichte (z. B.
  `test` oder `produktion`); fehlt die Variable, gilt `test`.

Datenschutz der Fehlerberichte (Zielgruppe sind Kinder): Unabhängig vom
Schlüssel setzt `konfiguriereSentryOptions` in `lib/fehlerberichte.dart`
`sendDefaultPii = false` und `enableAutoSessionTracking = false`. Damit
verschickt die App nur Absturz- und Fehlerberichte – keine
Sitzungsverfolgung (der Paket-Standard würde sonst bei jedem App-Start eine
Sitzungsmeldung senden), keine Nutzer-ID (die App setzt nirgends einen
Nutzer), keine Geräte- oder Installations-Kennung und keine persönlichen
Daten. Die native Android-Seite des Pakets wird nicht über das Manifest oder
Gradle aktiviert; `sentry_flutter` reicht die beiden Dart-Optionen an sein
natives Android-SDK weiter (Paket-Verhalten, Version 10.7.0 unverändert).

## Deployment

Art **Dateien**, Anbieter **GitHub Releases**: das Release-APK unter
`build/app/outputs/flutter-apk/app-release.apk` wird als Anhang einer Release
hochgeladen und von dort auf die Tablets geladen (Sideload). Die Version
steht in `pubspec.yaml` (`version:`). Vor dem Upload prüft die Factory die
APK automatisch (minSdk ≥ 28, App-Icon); das dafür nötige aapt2 kommt über
den SDK-Bootstrap am Standardpfad (siehe Abschnitt „Android-SDK auf dem
Build-Runner einrichten“).

**Signierung:** Die aus dem Projektbau kommende `app-release.apk` ist
unsigniert (kein Schlüssel im Release-Build, siehe „Konfiguration und
Geheimnisse“). Die Signatur bekommt sie erst beim Ausliefern: Die Factory
signiert sie mit dem Schlüssel aus dem Environment `muenzrakete` der Registry
(Secrets `SIGNIER_SCHLUESSEL`, `SIGNIER_PASSWORT`, `SIGNIER_ALIAS`;
Mechanismus `deploy.signieren`, ohne Projektcode) und liefert die signierte
Datei aus. Bis zum Issue „Release-Signing aus Secret“ war die Release-APK mit
dem Debug-Schlüssel des Runners signiert. Android lehnt ein Update mit
geänderter Signatur ab – der Wechsel auf die neu signierte APK ist deshalb
eine **einmalige Neuinstallation** auf dem Tablet (alte App deinstallieren,
neue APK installieren; dabei werden die lokalen Spielstände gelöscht). Danach
installieren Updates wieder über die bestehende App, ohne Datenverlust. Der
SHA-256-Fingerabdruck des neuen Schlüssels gehört in die Registry, sobald der
Owner ihn nennt (Issue „Release-Signing aus Secret“, AP2).

**Signatur der ausgelieferten APK prüfen** (manuell, Issue „Release-Signing
aus Secret“, AP2): `${ANDROID_HOME:-/usr/local/lib/android/sdk}/build-tools/*/apksigner
verify --print-certs app-release.apk` meldet `Verifies` und listet das
Signierzertifikat mit seinem SHA-256-Fingerabdruck (Zeile `Signer #1
certificate SHA-256 digest`); er muss mit dem in der Registry eingetragnten
Fingerabdruck des Schlüssels aus dem Environment `muenzrakete` übereinstimmen.
Auf der APK aus dem Projektbau schlägt der Befehl fehl (keine Signatur in der
Datei) – das ist erwartet; nur die ausgelieferte Datei ist signiert.

**App-Icon in der APK (Stand der Build-Reparatur):** Das App-Icon ist seit AP1
ein Adaptive Icon (`mipmap-anydpi-v26/ic_launcher.xml`); AGP 9 legt es unter
dem verkürzten Pfad `res/BW.xml` ans Ende des Pakets, hinter den Flutter-Assets.
Die Werks-Prüfung `apk/icon` meldet seit dem Deploy nach PR #25 „Icon-Datei
res/BW.xml fehlt im Paket“, obwohl `aapt2 dump badging` genau diesen Pfad als
Icon nennt und die Datei im Paket liegt – zweimal unabhängig bestätigt
(`unzip -l`, ZIP-Zentralverzeichnis, `aapt2`). Die beiden Vermutungen aus dem
Projekt sind widerlegt: die Position in der APK (Umsortieren mit `zipalign`/
`apksigner`, Icon vorn statt hinten – gleiches Ergebnis) und das Dateiformat
(das Icon war schon vor PR #25 ein XML, als die Prüfung grün war). Die
Release-APK wird deshalb wieder im Standard-Gradle-Bau erzeugt, ohne eigenen
Nachbearbeitungsschritt. Die Ursache liegt damit in der Anwesenheitsprüfung
von `apk/icon` (`pruefungen/lib.sh` der Factory), nicht in der APK; der Bau,
`apk/minsdk` und der Icon-Nachweis sind von Projektsicht erledigt.

## Stand

Änderungen (neueste oben):

- **AP14 – Leihen kostet etwas** (Issue „Sechs neue Welten mit 18
  Minispielen“): Der zweite Ort der Zinsinsel ist spielbar. Kosmo leiht dem
  Kind Geld in gleich großen Stücken („Los!“ → „Geld nehmen“); das Kind
  legt die Stücke in die Rückgabe-Leiste (fünf Fächer mit goldinem Rand)
  und dazu die **rote** Münze aus seinem eigenen Beutel (rotes Fach) – sie
  ist der Preis des Leihens. „Fertig“ ohne die rote Münze wackelt mit der
  Leiste, Kosmo erklärt „Geliehenes kommt teurer zurück!“ und der Versuch
  kostet Sterne; mit der letzten Münze folgt die Belohnung „Alles
  zurückgegeben!“ (Abzeichen: Hand mit Münzen), „Nochmal“ startet Kosmos
  Angebot von vorn. Beträge je Altersstufe nach Tabelle 1: bis 9 Jahre 5 €
  als fünf 1-€-Stücke, 6 € zurück (rote Münze 1 €); ab 10 Jahren 10 € als
  fünf 2-€-Stücke, 12 € zurück (rote Münze 2 €) mit Ziffern in 40 sp
  (`AppText.zahl`). Ohne Lesen: Münzen statt Zahlen, farbige Fächer,
  Bild-Demo Hand → Stück → rote Münze → Haken, Kosmo-Sätze per
  Sprachausgabe (`KosmoTexte.leihen…`). Neue Dateien:
  `lib/core/spiele/leihen_logik.dart` (`LeihZustand`, `LeihPhase`),
  `lib/ui/screens/places/zinsinsel/leihen_screen.dart` (`LeihenScreen`,
  `RoteMuenze`), Bilder `leihen_hand.png` (Kachel, Knopf, Abzeichen) und
  `muenze_rot.png` aus `tools/gen_welt6_bilder.dart` – die Leihen-Kachel
  hat damit ein eigenes Bild (vorher teilte sie sich `leihen.png` mit der
  Sparen-oder-Leih-Kachel). `LeihenOrt` ist offen (kein Schloss mehr);
  `SparenOderLeihenOrt` bleibt „noch zu“ (AP15). Angepasst: die
  noch-zu-Erwartungen in `test/unit/jobs_test.dart`,
  `fleiss_uhr_test.dart`, `limonadenstand_test.dart` (nur noch
  `sparenOderLeihen`) und der Zinsinsel-Ablauf in
  `test/ui/baeumchen_bank_ui_test.dart` (Leihen offen, Sparen-oder-Leihen
  mit Schloss). Tests neu: `test/unit/leihen_test.dart` (13),
  `test/ui/leihen_ui_test.dart` (5 Abläufe: beide Tablet-Größen, 9 und 10
  Jahre, Kacheln). Der Abnahmetest der Rolle Test
  `test/abnahme/sechs_welten_ap13_baeumchen_bank_test.dart` erwartet Leihen
  noch mit Schloss (zwei seiner sechs Abläufe rot) – dort gemeldet; AP10–AP12
  laufen grün (18/18). Keine neuen Abhängigkeiten.
- **AP13 – Bäumchen-Bank: Zins-Ziffer in 40 sp** (Issue „Sechs neue Welten
  mit 18 Minispielen“; Hinweis der Rolle Test zu PR #52, Foto ap13-0-8): Die
  Ziffer der Zins-Karte (`bank_zinsen`) stand im Standard-Stil des
  Preis-Schilds (`AppText.titel`, 28 sp), die Ziffer des angelegten Gelds
  daneben schon in `AppText.zahl` (40 sp) – der Entwurf verlangt für Zahlen
  ab Stufe 3 40–56 sp. Der Baustein `PreisSchild` (`lib/ui/widgets/preis_schild.dart`)
  hat dafür den optionalen Parameter `zifferStil` (an `MuenzReihe`
  durchgereicht, Standard unverändert `AppText.titel`, alle anderen Aufrufer
  unverändert); die Zins-Karte übergibt `AppText.zahl`, beide Ziffern sind ab
  10 Jahren gleich groß, die Reihe skaliert nicht (FittedBox greift nicht).
  Keys unverändert. Keine neuen Abhängigkeiten. Tests:
  `test/ui/baeumchen_bank_ui_test.dart` prüft mit 10 Jahren beide Ziffern auf
  `AppText.zahl`, unverkleinerte 52-dp-Zeilen und dass die Zins-Ziffer ganz
  in der Zins-Karte liegt, mit 9 Jahren keine Ziffer (6 Abläufe grün); die
  Abnahmetests AP10–AP13 der Rolle Test laufen unverändert grün (24/24).
- **AP13 – Zinsinsel betreten und Bäumchen-Bank** (Issue „Sechs neue Welten
  mit 18 Minispielen“): Die Zinsinsel ist nach dem Fleißstern betretbar und
  zeigt drei Orte (Kosmo stellt sie per `weltIntroZinsinsel` vor). Die
  Bäumchen-Bank ist spielbar: Münzen aus dem Beutel in die Erde tippen, mit
  dem Sonnen-Knopf Tage vergehen lassen (das Bäumchen wächst in vier
  Stufen), nach der Spardauer Früchte als Zinsen ernten; zu frühes Ernten
  erklärt Kosmo und kostet Sterne. Betrag, Spardauer und Zinsen je
  Altersstufe nach Tabelle 1 (5/10/20 €, 3/4/5 Tage, 1/2/4 €); Leihen und
  Sparen-oder-Leihen sind noch zu (AP14/AP15). Tests:
  `test/unit/welt6_schwierigkeit_test.dart`,
  `test/unit/baeumchen_bank_test.dart`,
  `test/ui/baeumchen_bank_ui_test.dart` (6 Abläufe, 25 Tests grün). Der
  volle Prüflauf `flutter test --exclude-tags langsam` (zwei Teilläufe mit
  `-j 4`) war bis auf `test/abnahme/struktur_test.dart` AK12 rot;
  dessen Namensregel „keine weitere Datei mit dem Segment `bank`“ traf die
  neue Abnahmedatei der Rolle Test
  `sechs_welten_ap13_baeumchen_bank_test.dart` – die Rolle Test hat die
  Regel seitdem angepasst (Dateien nach dem Schema `sechs_welten_ap<n>_…`
  zählen nicht), der Prüflauf ist grün.
- **AP12 – Limonadenstand: Ziffern ab Stufe 3 in 40 sp** (Issue „Sechs neue
  Welten mit 18 Minispielen“; Review zu PR #51, Foto ap12-0-7): Die Ziffern
  der Münz-Reihen im Limonadenstand standen in 20 sp (`AppText.karte`),
  der Entwurf verlangt 40–56 sp. Jetzt nutzen Restgeld, Kasse, Krugpreis,
  Becherpreis, Ausgaben, Einnahmen und das Abzeichen der Belohnung
  `AppText.zahl` (40 sp); der Becherpreis trägt die Ziffer unter Becher und
  Münzen (zwischen Plus/Minus), der Gewinn-Betrag der Ergebnis-Karte unter
  seinen Münzen, das Geld jedes Kunden die Ziffer unter seinen 28-dp-Münzen –
  dort allein auf die 108-dp-Karte verkleinert, weil sechs Kunden nebeneinander
  keine 40-sp-Ziffer neben den Münzen fassen; die Münzen bleiben zählbar.
  Dafür sind die Geld-Karte 84 dp, die Kunden-Reihe 176 dp (Kunden-Bild 64
  dp), der kleine Vorrat über der Preiswahl elf Becher je Zeile und die
  Ergebnis-Reihen mit 28-/36-dp-Münzen; Keys unverändert
  (`limo_becher_preis`, `limo_kunde_geld_$i`, `limo_ergebnis_betrag` liegen
  jetzt auf der Gruppe aus Münzen und Ziffer). Keine Änderung am Baustein
  `MuenzReihe`, keine neuen Abhängigkeiten. Tests:
  `test/ui/limonadenstand_ui_test.dart` prüft mit 10 Jahren jede Ziffer auf
  `AppText.zahl`, Restgeld, Kasse, Krugpreis, Becherpreis und Ergebnis auf
  unverkleinerte 52-dp-Zeilen und die Kunden-Ziffer unter ihren Münzen in
  der Karte (6 Abläufe grün); die AP12-Abnahmetests der Rolle Test laufen
  unverändert grün (6/6).
- **AP12 – Limonadenstand** (Issue „Sechs neue Welten mit 18 Minispielen“):
  Der dritte Ort des Fleißsterns ist spielbar – `LimonadenstandOrt`
  (`lib/ui/screens/places/fleissstern/fleissstern_orte.dart`, ohne Schloss,
  Piktogramm Krug und Becher) öffnet
  `lib/ui/screens/places/fleissstern/limonadenstand_screen.dart` (Key
  `ort_screen_limonadenstand`, Aufbau im `MinigameRahmen` wie die Fleiß-Uhr,
  Spielfeld 688 × 576 dp): Kosmo erklärt den Stand
  (`KosmoTexte.limonadeAnleitung`), nach „Los!“ führt das Kind den Stand in
  drei Schritten (Fortschritts-Chip Krug → Becher → Kunde): **Einkaufen** –
  Krüge zum Krugpreis mit Plus/Minus (mindestens einer, das Startkapital
  grenzt ein; jeder Krug füllt vier Becher, das Restgeld im Geldbeutel zählt
  mit); **Preis festlegen** – Becherpreis in der Spanne der Altersstufe mit
  Plus/Minus, die Kunden, die ihn bezahlen können, leuchten auf; **Verkaufen**
  – die Kunden der Schlange einer nach dem anderen antippen: Wer genug Geld
  hat, kauft (Münzklang, Haken über dem Kunden, Becher weniger, Münzen in
  der Kasse), wem der Becher zu teuer ist, geht mit rotem X, sind die Krüge
  leer, geht einer mit leerem Becher. Am Ende steht das Ergebnis als Bild
  plus Münz-Reihe auf der Ergebnis-Karte (Gewinn = grüner Pfeil,
  Gleichstand = Waage, Verlust = roter Pfeil; dazu Ausgaben an den Krügen
  und Einnahmen der Kasse), die Schlange bleibt mit ihren Ausgängen sichtbar:
  Gewinn und Gleichstand feiern die Belohnung „Gewinn gemacht!“ /
  „Gleichstand!“ (3 bzw. 2 Sterne, +30 XP, +0,20 €; Ort im Spielstand →
  Sterne, Fortschrittsring, Raketenteil, Feier und – als dritter Ort – die
  Freischaltung der Zinsinsel über den bestehenden Mechanismus), ein
  Verlust bietet „Nochmal“ mit derselben Schlange (neuer Plan), „Nochmal“
  in der Belohnung startet eine Runde mit neuer Schlange. Alles ohne Lesen:
  Bilder, Münz-Reihen (bis Stufe 2 in 1-€-Stücken, ab Stufe 3 zusätzlich
  Ziffern, 50 ct als halbe Münze). Werte je Altersstufe in
  `lib/core/spiele/welt5_schwierigkeit.dart` (`LimonadenWerte`,
  `LimonadenRegeln`; Tabelle 1, Spalten 1–3): 5 / 8 / 10 € Startkapital,
  Krug 1 / 2 / 2 €, Becher 1–2 € / 1–3 € / 0,50–3 €, 4 / 5 / 6 Kunden mit
  1–2 € / 1–3 € / 0,50–3 € dabei. Logik
  `lib/core/spiele/limonadenstand_logik.dart` (`LimonadenZustand`, Phasen
  intro / einkaufen / preis / verkaufen / geschafft / nochmal; die Kunden
  zieht der injizierte Zufall, kein Timer), Kosmo-Sätze `KosmoTexte.
  limonade…` (wie bei AP1–AP11 ohne eigene Sprachdatei, System-Sprachausgabe).
  Grafiken aus `tools/gen_welt5_bilder.dart`: `krug.png`, `becher.png`,
  `becher_leer.png`, `kunde_1.png` … `kunde_4.png`, `plus.png`, `minus.png`,
  `gewinn.png`, `verlust.png`, `gleichstand.png`, `x_rot.png`. Keine neuen
  Abhängigkeiten. Tests: `test/unit/limonadenstand_test.dart` (20 Tests:
  Tabelle-1-Werte, Sterne, Logik über alle Ausgänge, Nochmal, neu, Ort in
  der Registry) und `test/ui/limonadenstand_ui_test.dart` (6 Abläufe: 7
  Jahre auf beiden Tablets bis zur Belohnung mit Häkchen; 9 Jahre mit Preis
  2 € und gemischten Ausgängen, Verlust → „Nochmal“ → Gewinn; 10 Jahre mit
  Ziffern, halber Münze und Gleichstand; Welt-Abschluss mit Zinsinsel frei;
  in jeder Phase Touch-Ziele ≥ 48 dp, keine Überlappungen, Kosmos Sätze
  passen in die Blase; die Schlange liest der Test aus den Münz-Reihen, da
  der Screen echten Zufall nutzt). Die Abnahmetests der Rolle Test
  (`test/abnahme/sechs_welten_ap12_limonadenstand_test.dart`,
  `sechs_welten_ap12_kit.dart`) prüfen alle vier Kriterien des Pakets
  einschließlich Welt-Abschluss mit Feier; `sechs_welten_ap10_jobs_test.dart`
  und `sechs_welten_ap11_uhr_test.dart` erwarten den Limonadenstand jetzt
  offen (angepasst von der Rolle Test). README: Projektstruktur um
  Limonadenstand (Ort, Logik, Werte, Grafiken, Tests) und die bisher
  fehlenden AP11-Test-Einträge ergänzt.
- **AP11a – Mehr Arbeit, mehr Lohn, einfache Uhr (Teil 1: Spiel, Logik,
  Baustein UhrAnzeige, Unit- und UI-Tests)** (Issue „Sechs neue Welten mit
  18 Minispielen“): Der Ort „Fleiß-Uhr“ auf dem Fleißstern ist spielbar –
  `FleissUhrOrt` (`lib/ui/screens/places/fleissstern/fleissstern_orte.dart`,
  ohne Schloss, Piktogramm Uhr plus Münze) löst die „noch zu“-Kachel ab und
  öffnet `lib/ui/screens/places/fleissstern/fleiss_uhr_screen.dart` (Key
  `ort_screen_fleissUhr`): Intro mit „Los!“ → die einfache Uhr läuft → das
  Kind tippt die Aufgabenkarten (Blumen gießen, Roboter putzen, Pakete
  sortieren, Kiste tragen, Spielzeug aufräumen – je Stufe die ersten 3 / 4 /
  5) eine nach der anderen an; jede Arbeit dauert 2 s (Ring über dem Bild,
  die anderen Karten warten), dann steht der Haken und die Münze wandert in
  den Topf (Geldsack mit Münz-Reihe, ab Stufe 3 mit Ziffer), Kosmo nennt den
  Lohn. Rechts im Topf steht die Uhr als Kreisbogen, der sich mit der
  vergangenen Zeit füllt (`lib/ui/widgets/uhr_anzeige.dart`, Baustein
  `UhrAnzeige` des Entwurfs: `CircularProgressIndicator` um das Uhr-Bild,
  Farbe mint → gold → rot wie die Spiel-Uhr, ab Stufe 3 die Sekunden als
  Ziffer); Ticken (Klick) bei 25 / 50 / 75 %, Glocke (Hinweis-Ton) am Ende.
  Sind alle Aufgaben vor Ablauf erledigt, feiert „Alle Aufgaben geschafft!“
  (Sterne nach der übrig behaltenen Zeit: ≥ 50 % → 3, ≥ 25 % → 2, sonst 1;
  +30 XP, +0,20 €; Ort im Spielstand → Sterne, Ring, Raketenteil und Feier
  über den bestehenden Mechanismus, die Zinsinsel bleibt bis AP12 gesperrt).
  Läuft die Uhr vorher voll, unterbricht sie eine laufende Arbeit (der Lohn
  der fertigen Aufgaben bleibt), Kosmo bietet „Nochmal“ an: neue Runde im
  Intro mit leerem Topf und Uhr auf null; „Nochmal“ in der Belohnung ebenso.
  Werte je Altersstufe in `lib/core/spiele/welt5_schwierigkeit.dart`
  (`UhrWerte`, `UhrRegeln`; Tabelle 1, Spalten 1–3): 90 / 80 / 70 s,
  3 / 4 / 5 Aufgaben, Lohn 3 / 4 / 6 € – jede Aufgabe 1 €, ab Stufe 3 bringt
  die letzte Aufgabe 2 € (Annahme der Entwicklung: Der Lohn der Tabelle ist
  der Lohn der Runde). Logik `lib/core/spiele/fleiss_uhr_logik.dart`
  (`UhrZustand`, Phasen intro / spielen / geschafft / nochmal; ohne Timer –
  der Screen meldet `zeitSchritt()` je Sekunde und das Ende der Arbeit),
  Kosmo-Sätze `KosmoTexte.uhr…` (wie bei AP1–AP10 ohne eigene Sprachdatei,
  System-Sprachausgabe). Keine neuen Grafiken (Uhr, Gießkanne, Schwamm,
  Paket, Kiste, Teddy, Geldsack sind vorhanden), keine neuen Abhängigkeiten.
  Tests: `test/unit/fleiss_uhr_test.dart` (31 Tests: Tabelle-1-Werte,
  Viertel-Marken, Sterne, Logik über Runden, Zeitablauf und Nochmal, Ort in
  der Registry, `UhrAnzeige`), `test/ui/fleiss_uhr_ui_test.dart` (4 Abläufe:
  7 Jahre auf beiden Tablets bis zur Belohnung mit Häkchen; 9 Jahre mit
  Ticken, unterbrochener Arbeit, „Nochmal“ und zweiter Runde; 10 Jahre mit
  fünf Aufgaben, Ziffern und 2-€-Aufgabe; in jeder Phase Touch-Ziele
  ≥ 48 dp, keine Überlappungen, Kosmos Sätze passen in die Blase);
  `test/unit/jobs_test.dart` und `test/ui/jobs_ui_test.dart` erwarten die
  Fleiß-Uhr jetzt offen. AP11b (voller Prüflauf, AP11-Abnahmetests der Rolle
  Test in `sechs_welten_ap11_uhr_test.dart`, angepasste
  `sechs_welten_ap10_jobs_test.dart`) ist mit Pull Request #49 abgeschlossen.
- **AP10 – Fleißstern betreten und Jobs spielen** (Issue „Sechs neue Welten
  mit 18 Minispielen“): Der Fleißstern ist nach dem Schnäppchen-Stern
  betretbar (bestehender Welt-Screen, Kosmo-Intro `KosmoTexte.
  weltIntroFleissStern` per Sprachausgabe) und zeigt drei Orte ohne Lesen
  erkennbar: „Jobs“ offen (Piktogramm Gießkanne, Roboter, Paket), „Fleiß-Uhr“
  (AP11) und „Limonadenstand“ (AP12) mit Schloss und „noch zu“-Hinweis –
  die Liste steht in `lib/ui/screens/places/fleissstern/fleissstern_orte.dart`
  und wird in `place_registry.dart` angemeldet. „Jobs“
  (`lib/ui/screens/places/fleissstern/jobs_screen.dart`, Key
  `ort_screen_jobs`) ist ein Ort mit drei Geschicklichkeitsspielen: Intro
  mit „Los!“ → Wahl aus drei Kacheln → **Blumen gießen** (Knospen als
  gedämpfte Blumen, jede angetippte blüht auf), **Roboter putzen** (Roboter
  mit voll sichtbaren Flecken, jeder angetippte Fleck verschwindet aus der
  Szene, Haken im Topf), **Pakete sortieren**
  (Paket mit Farbpunkt in einer Bereichsfarbe, Kisten mit Farbpunkten als
  Knöpfe; die falsche Kiste wackelt, Kosmo erklärt den Farbpunkt, das Paket
  bleibt). Jede erledigte Einheit bringt Lohn als Münz-Reihe in den
  Lohntopf (ab Stufe 3 mit Ziffer); je Job läuft die Uhr in der Kopfzeile
  (`SpielUhr`, wie beim Sparschwein-Rennen – die Logik hat keinen Timer);
  läuft sie ab, bleibt der Lohn und „Nochmal“ führt zur Wahl. Nach allen
  drei Jobs Belohnung „Alle Jobs geschafft!“ (Sterne nach Fehlversuchen
  und abgelaufenen Uhren; +30 XP, +0,20 €; Ort im Spielstand → Sterne, Ring,
  Raketenteil und Feier über den bestehenden Mechanismus, die Zinsinsel
  bleibt bis AP11/AP12 gesperrt). Werte je Altersstufe in
  `lib/core/spiele/welt5_schwierigkeit.dart` (Tabelle 1, Spalten 1–3):
  60 / 50 / 45 s, 3 / 4 / 5 Einheiten, 1 / 1 / 2 € je Einheit, 2 / 3 / 3
  Kisten; Logik `lib/core/spiele/jobs_logik.dart` (`JobsZustand`,
  `JobArt`), Kosmo-Sätze `KosmoTexte.jobs…` (wie bei AP1–AP9 ohne eigene
  Sprachdatei, System-Sprachausgabe). Grafiken aus
  `tools/gen_welt5_bilder.dart` (`dart run tools/gen_welt5_bilder.dart`):
  `giesskanne.png`, `blume.png`, `roboter.png`, `fleck.png`, `schwamm.png`,
  `paket.png`, `kiste.png`, `uhr.png`. Abweichung vom Entwurf: „Flecken
  wegwischen“ ist ein Tipp (der Fleck blendet aus, der Haken erscheint im
  Topf) statt eines Ziehens – für 6-Jährige direkter und ohne Lesen; Hinweis
  an das Design. Tests:
  `test/unit/jobs_test.dart` (21 Tests: Tabelle-1-Werte, Logik über alle
  Jobs, Zeitablauf, Sterne, Orte) und `test/ui/jobs_ui_test.dart`
  (15 Abläufe: Fleißstern mit drei Kacheln und Kosmo-Intro auf beiden
  Tablets, Durchlauf mit 7 Jahren inklusive Fehlversuch bis zur Belohnung
  und Häkchen, 9 Jahre mit „Nochmal“, 10 Jahre mit Ziffer und drei Kisten,
  Ablauf der Uhr, Lohntopf mit 13 € und 21 €, Balkenfüllung von links,
  Gießkanne unter der Blumenreihe, Koralle-Symbol auf „Nochmal“, im
  Roboter-Job verschwindet der weggeputzte Fleck bei voll sichtbaren offenen
  Flecken, beim Blumen gießen bleibt Knospe gedämpft und Blüte hell; in jeder
  Phase Touch-Ziele ≥ 48 dp, keine Überlappungen, Kosmos Sätze passen in
  die Blase) sowie `test/unit/primary_cta_button_test.dart` (2 Tests zum
  Schalter `symbolFarbe`). Keine neuen Abhängigkeiten; `test/abnahme`
  unverändert.
  *Nachbesserung (PR #48, Test-Befund und Sichtprüfung):* Der Lohntopf lief
  bei 9 Jahren mit 13 € als 1-€-Stücken über (die Münz-Reihe stand ohne
  Breitengrenze in der Reihe und verdrängte die Fortschritts-Spalte). Jetzt
  füllt die Münz-Reihe die Fläche zwischen Geldsack und Spalte und
  verkleinert sich bei viel Lohn proportional (`FittedBox`, `scaleDown`,
  wie beim Einkaufswagen in PR #39); die Fortschritts-Spalte (Balken plus
  Sternchen) hat eine feste Breite von 120 dp rechts. Die Füllung des
  Balkens beginnt links (vorher mittig ausgerichtet). Unter der
  Blumenreihe steht die Gießkanne (wie der Schwamm unter dem Roboter). Der
  „Nochmal“-Knopf zeigt den Kreispfeil in Koralle: `PrimaryCtaButton` hat
  dafür den optionalen Schalter `symbolFarbe` (multiplikativer Farbfilter um
  das Symbol; `SymbolBild` selbst bleibt ohne Tint, die Belohnung zeigt
  „Nochmal“ weiterhin weiß auf Lila). *Zweite Nachbesserung (roter Schritt
  `flutter test`, `sechs_welten_ap8_packung_test`):* Die Level-Feier wurde
  wie zuvor die Welt-Feier (Review zu PR #37) schon unter dem Minispiel
  gebaut, sobald eine Belohnung einen Level-Aufstieg auslöste – unsichtbar,
  aber mit Fanfare und Kosmos Lob, das dem Minispiel das Wort abschnitt
  (zwei Sätze auf einmal; in der Packung in Runde 4 durch die gesammelten
  XP). `world_screen.dart` baut jetzt beide Feiern erst, wenn die
  Spielwelt vorn liegt; die Flag wartet im Spielstand, mit der Rückkehr
  feiert die Spielwelt. Test: `test/ui/welt_screen_ui_test.dart`
  („Level-Feier wartet auf die Rückkehr …“). *Dritte Nachbesserung (Review
  zu PR #48, Roboter-Job):* Die Einblend-Animation der Einheiten war für
  den Roboter-Job vertauscht – ein weggeputzter Fleck stand voll da, die
  offenen gedämpft, sodass der Fortschritt in der Szene nicht zu sehen war.
  `_einheitsZelle` hat dafür den Schalter `erledigtAusblenden` (nur
  `_roboter()` setzt ihn): offene Flecken voll sichtbar, der weggeputzte
  blendet aus (200 ms) und ist nicht mehr tippbar; die Blumen bleiben
  unverändert (Knospe gedämpft, gegossene Blüte hell mit Pop). Tests in
  `test/ui/jobs_ui_test.dart`: zwei neue Abläufe („Roboter putzen: Ein
  weggeputzter Fleck verschwindet …“, „Blumen gießen bleibt unverändert
  …“) plus Sichtbarkeitsprüfungen im 7-Jahre-Durchlauf.

- **AP9c – Angebots-Detektiv (Nachbesserung aus dem Review zu PR #47:
  Knopf-Beschriftung)** (Issue „Sechs neue Welten mit 18 Minispielen“): Auf
  dem Fire HD 10 (1280 × 800 dp) wurde das Wort am Urteils-Knopf mit der
  Ellipse abgeschnitten („Wirklich billig…“). Der Knopf heißt jetzt
  „Billiger!“ (Lupe mit Haken) – die kurze Antwort auf Kosmos Frage „Ist
  das Angebot wirklich billiger?“, die der Sprachausgabe-Satz weiter
  vollständig stellt; „Schwindel!“, beide Bilder und alle Kosmo-Sätze sind
  unverändert, Keys und Ablauf ebenfalls.
  `test/ui/angebots_detektiv_ui_test.dart` prüft jetzt in jeder Phase und
  auf beiden Tablet-Größen, dass beide Worte an den Urteils-Knöpfen in einer
  Zeile stehen, nicht mit Ellipse abgekürzt sind, weniger als die halbe
  Knopfbreite brauchen und vollständig im Knopf liegen (mit dem alten Wort
  war der Test rot, mit dem neuen ist er grün). Keine neuen Abhängigkeiten;
  `test/abnahme` unverändert (der AP9-Abnahmetest der Rolle Test prüft das
  Wort nicht wörtlich).

- **AP9b – Angebots-Detektiv (Teil 2: UI-Test mit größtem Inhalt, README)**
  (Issue „Sechs neue Welten mit 18 Minispielen“): Der offene Rest von AP9 –
  `test/ui/angebots_detektiv_ui_test.dart` (jetzt 8 Abläufe, Rolle
  Entwicklung) prüft wie bei AP8b den größten Inhalt jeder Stufe (Erkenntnis
  „Layout-Overflow bei Maximalinhalt“) auf dem Fire HD 10 mit den
  Systemleisten der Prüfgrößen (oben 32, unten 48 dp), deterministisch über
  einen Seed, dessen erster Fall den Höchstpreis der Stufe als Normalpreis
  zieht: mit 7 Jahren 5 € als fünf 1-€-Stücke in einer Zeile, mit 9 Jahren
  10 € als zehn Stücke in zwei Zeilen (je fünf), mit 10 Jahren 20 € in der
  Standard-Stückelung mit Ziffer daneben – jede Münze und Ziffer vollständig
  in ihrer Karte, das Prozent-Schild daneben, nach „Los!“ ein Fehlversuch
  (beide Preis-Karten mit goldener Kante, Knopf wackelt, Kosmo ruft zum Zählen
  auf) und das richtige Urteil (Stempel, Kosmo lobt) ohne Layout-Fehler,
  alle Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt, Kosmos Sätze passen
  in die Blase, auch wenn das Spielfeld zwischen den Leisten maßstäblich
  verkleinert ist. Keine Änderung an der App; der README-Eintrag von AP9a
  (Teil 1) wurde nachgeholt (Projektstruktur: `angebots_detektiv_logik.dart`,
  `angebots_detektiv_screen.dart`, `AngebotsDetektivWerte` in
  `welt4_schwierigkeit.dart`, die drei Detektiv-Bilder in
  `gen_welt4_bilder.dart`; Testliste: Unit- und UI-Test des Detektivs; die
  „noch zu“-Aussagen zu Zwei Läden und Packung korrigiert). Die
  AP7-/AP8-Abnahmetests der Rolle Test erwarten den Detektiv seit PR #46
  offen und laufen grün; der AP9-Abnahmetest und die AP9-Fotos schreibt die
  Rolle Test. Keine neuen Abhängigkeiten; `test/abnahme` unverändert.

- **AP9a – Angebots-Detektiv (Teil 1: Logik, Screen, Kosmo, Unit- und
  UI-Test)** (Issue „Sechs neue Welten mit 18 Minispielen“): Der dritte Ort
  des Schnäppchen-Sterns ist spielbar (`AngebotsDetektivOrt` in
  `lib/ui/screens/places/schnaepchenstern/angebots_detektiv_screen.dart`;
  der Platzhalter `noch_zu_orte.dart` ist entfernt). Ein Sonderangebot – die
  Ware mit ihrem normalen Preis als Münz-Reihe am Laden-Symbol, daneben das
  rote Prozent-Schild mit dem Angebotspreis – wird nur mit Bildern
  verglichen; das Kind urteilt mit „Billiger!“ (Lupe mit Haken; bis zum
  Review zu PR #47 „Wirklich billiger!“) oder „Schwindel!“ (rotes X).
  Richtig → Detektiv-Stempel, Kosmo lobt (je nach Art
  des Angebots), „Weiter!“; falsch → der Knopf wackelt, beide Preis-Karten
  bekommen eine goldene Kante, Kosmo ruft zum Zählen auf. Die Logik liegt in
  `lib/core/spiele/angebots_detektiv_logik.dart` (`AngebotsFall`,
  `AngebotsDetektivZustand`), die Werte je Altersstufe in
  `lib/core/spiele/welt4_schwierigkeit.dart` (`AngebotsDetektivRegeln`: 3 /
  4 / 5 Fälle, Preise 1–5 / 1–10 / 1–20 €, Vorteil ab 1 / 1 / 0,50 €, Aufschlag
  des Schwindels bis 1 / 2 / 5 €); jedes Spiel hat mindestens ein echtes
  Angebot und einen Schwindel. Schafft das Kind alle drei Orte des
  Schnäppchen-Sterns, schaltet der bestehende Mechanismus den Fleißstern frei
  (Welt-Feier, Raketenteil). Neue Grafiken aus
  `tools/gen_welt4_bilder.dart`: `detektiv_billig.png`,
  `detektiv_schwindel.png`, `detektiv_stempel.png`. Neue Kosmo-Sätze
  `KosmoTexte.detektiv…` (ohne Sprachdateien, System-Sprachausgabe wie die
  anderen neuen Spiele). Tests: `test/unit/angebots_detektiv_test.dart`
  (18 Tests), `test/ui/angebots_detektiv_ui_test.dart` (5 Abläufe: 7 Jahre
  auf beiden Tablet-Größen, 9 Jahre mit „Nochmal“, 10 Jahre mit Ziffern,
  Abschluss des Schnäppchen-Sterns mit Feier und freiem Fleißstern); die
  Tests zu Zwei Läden und Packung erwarten den Detektiv jetzt offen. Die
  AP7-/AP8-Abnahmetests der Rolle Test erwarteten den Detektiv bei PR #46
  noch als „noch zu“ und wurden von der Rolle Test angepasst (Detektiv offen,
  beide Dateien grün); der Abnahmetest und die Fotos zum Detektiv selbst
  schreibt die Rolle Test. Keine neuen Abhängigkeiten.

- **AP8 – Nachbesserung zu PR #45: 50 ct als halbe Münze** (Issue „Sechs
  neue Welten mit 18 Minispielen“; Review-Mangel): In „Große oder kleine
  Packung“ erschien 50 ct in den Stück- und Gesamtpreis-Reihen als ganze
  goldene 50-ct-Münze – im feinsten Fall der Stufe (50 ct gegen 1 €, Fotos
  ap8-0-2 und ap8-0-7) zeigten beide Packungen genau eine ganze Münze, der
  günstigere Stückpreis war ohne Ziffer nur über die Münzfarbe (und die
  sogar größere Münze) erkennbar, und Kosmos „Hier sind es mehr Münzen.
  Such die mit weniger!“ passte nicht zum Bild – entgegen dem Entwurf
  (Baustein `MuenzReihe`: „50 ct als halbe Münze“). Jetzt zeigt der Screen
  50 ct als **halbe Münze**: `GeldStueckWidget` hat den Schalter `halb`
  (nur für 50 ct; die rechte Hälfte der 50-ct-Münze als Halbkreis – das Bild
  in voller Größe, links auslaufend und mit einem `ClipRect` beschnitten,
  Key `muenz_haelfte`; halb so breit wie die ganze Münze, gleiche Höhe),
  `MuenzReihe` den Schalter `halbeMuenze`, und „Große oder kleine Packung“
  setzt ihn an Gesamtpreis, Stückpreis und der Bild-Demo neben Kosmo (alle
  Stufen; ab Stufe 3 zusätzlich die Ziffer). Ohne den Schalter bleibt alles
  wie bisher – die Darstellung der anderen Screens (Eisdiele, Rennen,
  Wunschliste, Zwei Läden …) ist unverändert, sie zeigen weiter die ganze
  50-ct-Münze. Tests: `test/unit/muenz_reihe_test.dart` (3 neue Abläufe:
  ohne Schalter ganze Münze, mit Schalter halbe Münze mit Breite, Höhe,
  ClipRect und Bildgröße, nur das 50-ct-Stück halbiert) und
  `test/ui/packung_ui_test.dart` (3 neue Abläufe mit 7, 9 und 10 Jahren
  über einen Seed mit dem Stückpreis-Vergleich 50 ct gegen 1 €: Darstellung
  der halben Münze gegen die ganze, Reihenbreite ohne Ziffer, Ziffer
  „0,50 €“ ab Stufe 3, Fehlversuch mit hervorgehobenen Reihen, richtige
  Wahl). Die AP7-/AP8-Abnahmetests der Rolle Test lesen die Stücke weiter
  über `muenz_0` und den Cent-Wert und bleiben grün (11 Abläufe); die
  AP8-Bilder erzeugt die Rolle Test neu. Keine neuen Abhängigkeiten;
  `test/abnahme` unverändert.

- **AP8b – Große oder kleine Packung (Teil 2: UI-Test des Screens, README)**
  (Issue „Sechs neue Welten mit 18 Minispielen“): Der offene Rest von AP8 –
  `test/ui/packung_ui_test.dart` (7 Abläufe, Rolle Entwicklung) spielt
  „Große oder kleine Packung“ wie ein Kind durch die App (Brauchwas
  geschafft → Schnäppchen-Stern → Kachel „Große oder kleine Packung“): auf
  1280×800 und 1920×1200 mit 7 Jahren den ganzen Ablauf (Intro mit drei
  verschiedenen Waren und derselben Ware als Stück-Symbole in beiden
  Packungen – groß vier, klein zwei –, Gesamtpreis und Stückpreis als
  zählbare 1-€-Stücke ohne Ziffer, kein Text in den Packungs-Karten und
  kein Rechenausdruck auf dem Bildschirm, im Intro keine Packung wählbar,
  „Los!“, Fehlversuch mit Wackler und goldener Kante an beiden
  Stückpreis-Karten, richtige Wahl mit Stern, „Weiter!“/„Fertig!“,
  Belohnung „Günstig gekauft!“ mit zwei Sternen, Häkchen auf der Kachel,
  Angebots-Detektiv noch zu, Fleißstern gesperrt); mit 9 Jahren vier
  Vergleiche, 1-€-Stücke in zwei Zeilen, „Nochmal“ (der Ort behält seine
  drei Sterne, die Runde zählt zwei); mit 10 Jahren fünf Vergleiche mit
  Ziffern in 40 sp ab Stufe 3 – nur die Ziffern als Text in den Karten;
  dazu der größte Inhalt jeder Stufe (4 € als vier Stücke, 9 € als neun
  Stücke in zwei Zeilen, 20 € mit Ziffer und zehn Stück-Symbolen) mit
  Systemleisten (32/48 dp) auf dem Fire HD 10, deterministisch über einen
  Seed (die Tests suchen einen Seed, dessen erster Vergleich den
  Höchstpreis der Stufe zieht, und bauen den Screen mit `random` direkt
  auf). In jeder Phase: jede Münze, jede Ziffer und jedes Stück-Symbol
  liegt vollständig in seiner Karte, Bild → Inhalt → Gesamtpreis →
  Stückpreis stehen untereinander, die große Packung links mit größerem
  Bild, Touch-Ziele ≥ 48 dp, treffbar, keine Überlappung, kein Overflow,
  Kosmos Sätze (Anleitung, Falsch, Richtig, Fertig) passen vollständig in
  die Blase. Keine Änderung an der App; der README-Eintrag von AP8a (Teil 1)
  wurde nachgeholt (Projektstruktur: `packung_logik.dart`,
  `packung_screen.dart`, `welt4_schwierigkeit.dart`, Unit- und UI-Test,
  Abnahme-Tests der Rolle Test, Bild-Generator). Keine neuen
  Abhängigkeiten; `test/abnahme` unverändert.

- **AP8a – Große oder kleine Packung (Teil 1)** (Issue „Sechs neue Welten
  mit 18 Minispielen“; Pull Request #44, gemergt): Der Ort „Große oder
  kleine Packung“ auf dem Schnäppchen-Stern ist offen und spielbar
  (`lib/ui/screens/places/schnaepchenstern/packung_screen.dart`, Key
  `ort_screen_packung`); nur der „Angebots-Detektiv“ bleibt bis AP9 als
  geschlossene Kachel. Spiel (Entwurf Abschnitt 4 „Große oder kleine
  Packung“): große (links) und kleine Packung (rechts) derselben Ware mit
  Packungs-Bild, Inhalt als Stück-Symbole (das Waren-Bild so oft wie
  Stücke in der Packung sind, höchstens fünf je Zeile), Gesamtpreis als
  Münz-Reihe und „ein Stück kostet“ als Stück → Pfeil → Münz-Reihe – nur
  Bilder, kein Rechenausdruck (Stufen 1–2 in 1-€-Stücken ohne Text, ab
  Stufe 3 die Standard-Stückelung mit Ziffer); die Packung mit dem
  günstigeren Stückpreis → Kasse-Ton, Stern auf der Packung, Kosmo lobt,
  „Weiter!“ (letzter Vergleich „Fertig!“); die andere → Packung wackelt,
  beide Stückpreis-Karten mit goldenem Rand hervorgehoben, Kosmo verweist
  auf den Preis je Stück – ein Fehlversuch ohne Vorwurf, noch einmal; nach
  dem letzten Vergleich Belohnung „Günstig gekauft!“ mit Sternen nach den
  Fehlversuchen, Fortschritt und Raketenteil über den bestehenden
  Mechanismus; „Nochmal“ legt neue Vergleiche an, gleich im Spiel. Werte
  je Altersstufe (`PackungWerte` in `lib/core/spiele/
  welt4_schwierigkeit.dart`, Tabelle 1 Spalten 1–3): 3 / 4 / 5 Vergleiche,
  Gesamtpreis bis 5 / 10 / 20 €, Stückpreis 0,50–2 / 0,50–2 / 0,50–3 € in
  50-ct-Schritten, Unterschied ab 50 ct, Stückzahl-Paare 4:2 bis 10:5.
  Logik `lib/core/spiele/packung_logik.dart` (`PackungZustand`,
  ChangeNotifier; Waren paarweise verschieden je Spiel, Stückzahl-Paar,
  Stückpreise und die günstige Seite – groß oder klein, je zur Hälfte –
  ausschließlich aus dem injizierten `Random`). Kosmo-Sätze in
  `KosmoTexte.packung…` (ohne Sprachdateien im Index, System-Sprachausgabe
  wie bei AP1 bis AP7). Grafiken: `packung_gross.png`, `packung_klein.png`
  aus `tools/gen_welt4_bilder.dart` (seit AP7 vorhanden), Stück-Symbole
  und Stück vor dem Stückpreis nutzen die vorhandenen Waren-Bilder.
  Tests: `test/unit/packung_test.dart` (20 Tests: Werte je Stufe,
  Kandidaten beider Seiten, Vorrat, Kosmo-Sätze, Logik über Seeds inkl.
  Verteilung der günstigen Seite, Sterne, „Nochmal“, Ort und Kacheln,
  Altstand bleibt) und – von der Rolle Test –
  `test/abnahme/sechs_welten_ap8_packung_test.dart` (5 Abläufe mit
  `sechs_welten_ap8_kit.dart`; die AP7-Abnahme erwartet seitdem die
  Packungs-Kachel als offen). Keine neuen Abhängigkeiten.

- **AP7b – Schnäppchen-Stern betreten und zwei Läden vergleichen (Teil 2:
  UI-Test des Screens)** (Issue „Sechs neue Welten mit 18 Minispielen“): Der
  offene Rest von AP7 – `test/ui/zwei_laeden_ui_test.dart` (6 Abläufe, Rolle
  Entwicklung) spielt Zwei Läden wie ein Kind durch die App (Brauchwas
  geschafft → Schnäppchen-Stern → Kachel „Zwei Läden“): auf 1280×800 und
  1920×1200 mit 7 Jahren den ganzen Ablauf (Intro mit drei verschiedenen
  Waren und 1-€-Stücken, im Intro kein Laden wählbar, „Los!“, Fehlversuch mit
  Wackler und goldener Kante, richtige Wahl mit Stern, „Weiter!“/„Fertig!“,
  Belohnung „Schnäppchen gefunden!“ mit zwei Sternen, Häkchen auf der Kachel,
  die anderen zwei Orte noch zu, Fleißstern gesperrt); mit 9 Jahren vier
  Vergleiche, 1-€-Stücke in zwei Zeilen, „Nochmal“ (der Ort behält seine drei
  Sterne, die Runde zählt zwei); mit 10 Jahren Ziffern in 40 sp ab Stufe 3;
  dazu der größte Inhalt jeder Stufe (10 € als zehn 1-€-Stücke, 20 € mit
  Ziffer) mit Systemleisten (32/48 dp) auf dem Fire HD 10, deterministisch
  über einen Seed (die Tests suchen einen Seed, dessen erster Vergleich den
  Höchstpreis der Stufe zieht, und bauen den Screen mit `random` direkt auf).
  In jeder Phase: jede Münze und Ziffer liegt vollständig in ihrer
  Preiskarte, Touch-Ziele ≥ 48 dp, treffbar, keine Überlappung, kein
  Overflow, ohne Lesen, Kosmos Sätze (Anleitung, Falsch, Richtig, Fertig)
  passen vollständig in die Blase. Einzige Änderung an der App: Der goldene
  Rand nach einem Fehlversuch sitzt jetzt an beiden **Preiskarten**
  (`zweiLaeden_preis_<seite>`) statt an der ganzen Laden-Karte – so hebt das
  Spiel genau die beiden Preise hervor, die das Kind noch einmal zählen soll
  (Entwurf Abschnitt 4: „beide Preise werden noch einmal hervorgehoben“); der
  Abnahme-Kit der Rolle Test akzeptiert beide Orte und bleibt grün. Keine
  neuen Abhängigkeiten; `test/abnahme` unverändert.

- **AP7a – Nachbesserung zu PR #42: paarweise verschiedene Waren je Spiel**
  (Issue „Sechs neue Welten mit 18 Minispielen“): Der Abnahmetest der Rolle
  Test (`test/abnahme/sechs_welten_ap7_zwei_laeden_test.dart`) erwartet, dass
  jeder Vergleich eine andere Ware bringt – die Waren-Reihe ist so ohne Lesen
  zu unterscheiden. Die Logik zog bisher nur „nicht dieselbe Ware wie im
  Vergleich davor“, sodass etwa [banane, keks, banane] vorkam und der Test
  je nach Zufall rot wurde (im Factory-Lauf auf dem Lenovo Tab M10 Plus).
  `ZweiLaedenZustand` mischt den Vorrat jetzt mit dem injizierten Random und
  zieht ohne Zurücklegen (assert: höchstens so viele Vergleiche wie Waren);
  das gilt auch für das neue Spiel nach „Nochmal“. Unit-Test ergänzt (über
  500 Seeds je Stufe: paarweise verschiedene Waren, auch nach „Nochmal“;
  vielfältige Reihungen). Die sechs AP7-Abnahmetests laufen jetzt auch ohne
  festen Seed grün. Die Einträge der AP7-Dateien (Welt-4-Werte, Logik,
  Screen-Ordner, Bild-Generator, Unit- und Abnahmetest) stehen im Abschnitt
  Projektstruktur. Der UI-Test des Screens in `test/ui/` ist mit AP7b
  umgesetzt (siehe oben). Keine neuen Abhängigkeiten.

- **AP7a – Schnäppchen-Stern betreten und zwei Läden vergleichen (Teil 1)**
  (Issue „Sechs neue Welten mit 18 Minispielen“): Der Schnäppchen-Stern ist
  nach dem Brauchwas betretbar und zeigt drei Orte: „Zwei Läden“ ist offen
  und öffnet das Spiel (`lib/ui/screens/places/schnaepchenstern/
  zwei_laeden_screen.dart`, Key `ort_screen_zweiLaeden`); „Große oder kleine
  Packung“ und „Angebots-Detektiv“ stehen bis AP8/AP9 als geschlossene
  Kacheln mit eigenen Bildern da (`noch_zu_orte.dart`, Schloss, Kosmo sagt
  „Hier ist noch zu!“); die Liste steht in `schnaepchenstern_orte.dart` und
  ist in der Ort-Registry angemeldet. Kosmo stellt den Stern mit dem
  bereits vorhandenen Intro-Satz vor (`KosmoTexte.weltIntroSchnaepchenStern`,
  mit Sprachdatei). Spiel (Entwurf Abschnitt 4 „Zwei Läden“): roter und
  blauer Laden nebeneinander mit derselben Ware als Bild und ihrem Preis als
  Münz-Reihe (Stufen 1–2 in 1-€-Stücken, ab Stufe 3 mit Ziffer); der
  günstigere Laden → Kasse-Ton, Stern auf dem Laden, Kosmo lobt, „Weiter!“
  (letzter Vergleich „Fertig!“); der teurere → Laden wackelt, beide Preise
  mit goldener Kante hervorgehoben, Kosmo ruft zum Zählen der Münzen – ein
  Fehlversuch ohne Vorwurf, noch einmal; nach dem letzten Vergleich Belohnung
  „Schnäppchen gefunden!“ mit Sternen nach den Fehlversuchen, Fortschritt
  und Raketenteil über den bestehenden Mechanismus; „Nochmal“ legt neue
  Vergleiche an. Werte je Altersstufe (`ZweiLaedenWerte` in
  `lib/core/spiele/welt4_schwierigkeit.dart`, Tabelle 1 Spalten 1–3): 3 / 4 /
  4 Vergleiche, 1–5 / 1–10 / 1–20 €, Unterschied ab 1 / 1 / 0,50 €. Logik
  `lib/core/spiele/zwei_laeden_logik.dart` (`ZweiLaedenZustand`,
  ChangeNotifier; Waren, Preise und Laden-Seite ausschließlich aus dem
  injizierten `Random`). Kosmo-Sätze in `KosmoTexte.zweiLaeden…` (ohne
  Sprachdateien im Index, System-Sprachausgabe wie bei AP1 bis AP6). Neue
  Grafiken über `dart run tools/gen_welt4_bilder.dart`: `laden_rot.png`,
  `laden_blau.png`, `packung_gross.png`, `packung_klein.png`, `lupe.png`,
  `prozent.png`. Tests: `test/unit/zwei_laeden_test.dart` (17 Tests: Werte
  je Stufe, Vorrat, Kosmo-Sätze, Logik über Seeds inkl. Verteilung der
  Laden-Seiten, Sterne, „Nochmal“, Ort und Kacheln, Altstand bleibt) und –
  seit der Rolle Test – `test/abnahme/sechs_welten_ap7_zwei_laeden_test.dart`
  (6 Abläufe, siehe Projektstruktur). Der mit Teil 1 offene UI-Test des
  Screens (`test/ui/zwei_laeden_ui_test.dart`) ist mit AP7b umgesetzt (siehe
  oben). Keine neuen Abhängigkeiten.

- **AP6 – Kosmo hat Hunger** (Issue „Sechs neue Welten mit 18 Minispielen“):
  Der dritte Ort des Brauchwas ist offen (kein Schloss mehr) und öffnet das
  Spiel (`lib/ui/screens/places/brauchwas/kosmo_hunger_screen.dart`, Key
  `ort_screen_kosmoHunger`) – der Brauchwas ist damit vollständig; schließt
  das Kind ihn mit diesem Ort ab, schaltet das über den bestehenden
  Mechanismus den Schnäppchen-Stern frei (Sterne, Fortschrittsring,
  Raketenteil, Feier). Spiel (Entwurf Abschnitt 4 „Kosmo hat Hunger“): Kosmo
  steht mit knurrendem Bauch da (`kosmo_hunger.png`); auf dem Tisch stehen
  zwei Teller (ab Stufe 3: drei) – gesunde Snacks (Brot, Apfel) und eine
  Süßigkeit (Bonbon, Schokolade) als Bilder auf Tellern (`teller.png`). Ein
  Tipp: Kosmo isst. Gesund → Kosmo lacht (`kosmo_satt.png`), ein Herz
  erscheint, Kosmo lobt den Teller beim Namen; Süßigkeit → Kosmo lacht erst
  („Mmh, süß!“), nach 1,1 s bekommt er Zahnweh (`kosmo_zahnweh.png`,
  Zahn-Symbol `zahnweh.png`, „Au, au! …“) – ein Fehlversuch, ohne Vorwurf.
  Die Stimmungs-Reihe (im Kopf und neben Kosmo, ein Fach je Runde:
  Fragezeichen offen, Herz froh, Zahn Zahnweh) zeigt den Fortschritt ohne
  Lesen; „Weiter!“ (letzte Runde „Fertig!“) bringt die nächste Runde mit
  frischen Tellern; nach der letzten Runde Belohnung „Kosmo ist satt!“ mit
  Sternen nach den Fehlversuchen und Kosmos End-Stimmung als Bild; „Nochmal“
  legt ein neues Spiel auf. Werte je Altersstufe (`KosmoHungerWerte` in
  `welt3_schwierigkeit.dart`, Tabelle 1 Spalten 1–3): 3 / 4 / 4 Runden,
  2 / 2 / 3 Teller, davon 1 / 1 / 2 gesund. Logik
  `lib/core/spiele/kosmo_hunger_logik.dart` (`KosmoHungerZustand`,
  ChangeNotifier; Zufall ausschließlich aus dem injizierten `Random`). Kosmo-
  Sätze in `KosmoTexte.kosmoHunger…` (wie bei AP1 bis AP5 ohne Sprachdateien
  im generierten Index – System-Sprachausgabe, wie beim Review zu #36
  notiert). Neue Grafiken über `dart run tools/gen_welt3_bilder.dart`:
  `kosmo_hunger.png`, `kosmo_satt.png`, `kosmo_zahnweh.png`, `teller.png`,
  `zahnweh.png`. Tests: `test/unit/kosmo_hunger_test.dart` (24 Tests: Werte
  je Stufe, Vorrat, Kosmo-Sätze, Logik über Seeds, Sterne, „Nochmal“, Ort
  und Kachel, Abschluss des Brauchwas mit Freischaltung des
  Schnäppchen-Sterns, Altstand bleibt) und `test/ui/kosmo_hunger_ui_test.dart`
  (4 Tests: Ablauf mit 7 Jahren auf 1280×800 und 1920×1200, 10 Jahre mit
  drei Tellern, „Nochmal“ und Zahnweh-Ende, Feier des Brauchwas und
  Schnäppchen-Stern frei – in jeder Phase Touch-Ziele ≥ 48 dp, keine
  Überlappung, kein Overflow, ohne Lesen); die Unit- und UI-Tests von
  Rucksack und Einkaufswagen erwarten seit AP6 einen offenen Brauchwas. Keine
  neuen Abhängigkeiten.

- **AP5 – Einkaufswagen mit begrenztem Geld (Teil 2: Hüpfen als Rückmeldung,
  RepaintBoundary)** (Issue „Sechs neue Welten mit 18 Minispielen“; Rest des
  Pakets nach PR #39): Die Rückmeldungen des Einkaufswagens folgen jetzt
  vollständig dem Entwurf (Abschnitt 5 „Fehler: Wackler“) und dem Konzept
  („zu Teures hüpft mit rotem Puls und Ton“): Wird der Wagen zu teuer, hüpft
  die Summen-Karte (`einkaufswagen_summe`, roter Rand) mit Hinweis-Ton –
  auch bei der Kasse mit dem zu teuren Wagen –, und sie hört auf zu hüpfen,
  sobald das Geld wieder reicht (Umplanen) oder „Nochmal“ einen neuen Einkauf
  anlegt. Kommt das Kind mit fehlenden Zettel-Waren zur Kasse, hüpfen die
  Bilder der fehlenden Waren auf dem Zettel (`einkaufswagen_zettel_<id>`) –
  Kosmo zeigt damit auf die Lücke; jede gelegte Ware hört auf zu hüpfen.
  Zuvor spielte bei einer Zettel-Ware, die den Wagen zu teuer machte, der
  Münz-Ton, obwohl Kosmo „Das Geld reicht nicht!“ sagte – jetzt der
  Hinweis-Ton. Das Spielfeld liegt in einem `RepaintBoundary` (Entwurf
  Abschnitt 6, wie die Minispiele der ersten Welt): Kosmos Schweben in der
  Fußzeile zeichnet das Feld nicht mit neu, die Hüpfer zeichnen nur das Feld.
  Tests: `test/ui/einkaufswagen_ui_test.dart` prüft das Hüpfen in jedem
  Schritt (7 Jahre auf 1280×800 und 1920×1200; 9 Jahre mit der Kasse zu
  teuer – mitten im Hüpfer liegen alle Münzen in der Karte –, „Nochmal“ ohne
  Hüpfen und zweiter Runde; 10 Jahre unverändert); die AP5-Abnahme
  (`test/abnahme/sechs_welten_ap5_einkaufswagen_test.dart`, 5 Tests) bleibt
  grün. Keine neuen Abhängigkeiten.

- **AP5b – Einkaufswagen: Budget-Reihe verkleinert sich statt überzulaufen,
  UI-Test des Screens** (Issue „Sechs neue Welten mit 18 Minispielen“;
  Nachbericht des Tests zu PR #39): Mit 9 Jahren (8 € Budget) lief die
  Budget-Münz-Reihe unter dem Geldsack – acht 1-€-Stücke à 32 dp plus
  Abstände = 284 dp – um 22 dp über ihre Karte hinaus (262 dp), die achte
  Münze ragte in Richtung Summen-Karte („RenderFlex overflowed“). Die
  Reihe (`_budgetReihe` in
  `lib/ui/screens/places/brauchwas/einkaufswagen_screen.dart`) liegt jetzt
  in einem `FittedBox(scaleDown)` wie die `MuenzReihe` der Summen-Karte:
  Acht Stücke verkleinern sich auf rund 29,5 dp, mit roten Münzen daneben
  (Wagen zu teuer) entsprechend weiter; alle Stücke bleiben zählbar und
  liegen vollständig in der Karte, die roten Stücke weiter mit den Schlüsseln
  `einkaufswagen_zu_teuer_<n>`. Neu `test/ui/einkaufswagen_ui_test.dart`
  (Rolle Entwicklung): der ganze Ablauf mit 7 Jahren auf 1280×800 und
  1920×1200 (Intro, „Los!“, Kasse zu früh, Wunsch im Wagen, Zettel-Waren bis
  „zu teuer“, Umplanen, Belohnung mit einem Stern, „Weiter“ zur Kachel mit
  Häkchen; Spielstand, Kosmo-Sätze per Sprach-Fake, ohne Lesen), mit 9 Jahren
  acht Stücke unter dem Geldsack – jede Münze in der Karte und ≥ 28 dp – und
  der „zu teuer“-Fall mit roten Münzen daneben, mit 10 Jahren die Ziffern ab
  Stufe 3 und „Nochmal“; in jeder Phase liegen alle Münzen der Geld-Zeile in
  ihren Karten, alle Touch-Ziele sind ≥ 48 dp, nichts überlappt, kein
  Overflow (`LayoutWaechter`). Die AP5-Abnahme
  (`test/abnahme/sechs_welten_ap5_einkaufswagen_test.dart`, 5 Tests) ist
  damit grün; der Eintrag der neuen Grafiken unter
  `tools/gen_welt3_bilder.dart` steht in der Projektstruktur. Keine neuen
  Abhängigkeiten.

- **AP5a – Einkaufswagen: Teil 1 (Logik, Werte, Bildschirm, Orte)** (Issue
  „Sechs neue Welten mit 18 Minispielen“): Der Ort „Einkaufswagen“ auf dem
  Brauchwas ist jetzt offen (kein Schloss mehr) und öffnet das Spiel
  (`lib/ui/screens/places/brauchwas/einkaufswagen_screen.dart`, Key
  `ort_screen_einkaufswagen`); nur „Kosmo hat Hunger“ bleibt bis AP6
  geschlossen. Die Liste der drei Brauchwas-Orte liegt seitdem in
  `lib/ui/screens/places/brauchwas/brauchwas_orte.dart`
  (`brauchwasOrte`: Rucksack packen und Einkaufswagen spielbar, Kosmo hat
  Hunger als `nochZu`), damit die Registry sie ohne Kreis zwischen den
  Spiel-Dateien importiert. Logik `lib/core/spiele/einkaufswagen_logik.dart`
  (`EinkaufswagenZustand`, ChangeNotifier; Phasen intro, spielen,
  geschafft): Vorrat an acht Lebensmitteln für den Zettel und fünf Wünschen
  (`EinkaufswagenVorrat`); je Runde per injiziertem Random Zettel, Wünsche,
  gemischtes Regal und Preise in ganzen Euro – der Zettel kostet zwischen
  einem Euro je Artikel und einem Euro unter dem Budget, jeder Wunsch so
  viel, dass er mit dem ganzen Zettel das Budget sprengt (nie ein Wunsch
  zusätzlich erschwinglich). Tipp auf eine Regal-Ware legt sie in den Wagen
  (`legen`), ein Wunsch darin zählt als Fehlversuch und bleibt im Wagen;
  Tipp im Wagen legt sie zurück (`zuruecklegen`, das Umplanen); `kasse()`
  beendet den Einkauf (alles vom Zettel drin und Summe ≤ Budget →
  geschafft mit Sternen über `GameState.sterneFuerFehler`, sonst `zuTeuer`
  oder `fehltNoch`, je ein Fehlversuch); `nochmal()` legt einen neuen
  Einkauf auf. Werte in `lib/core/spiele/welt3_schwierigkeit.dart`
  (`EinkaufswagenWerte`, Tabelle 1, Spalten 1–3: 5 / 8 / 12 € Budget,
  4 / 6 / 8 Artikel, davon 3 / 4 / 5 auf dem Zettel). Bildschirm im
  `MinigameRahmen` wie das Rucksack-Packen (Spielfeld 688 × 576 dp): weißer
  Einkaufszettel mit den Bildern der nötigen Waren (Haken, sobald im Wagen),
  Wagen-Karte mit `artikel` Plätzen (Tipp auf eine Ware legt sie zurück),
  Geld-Zeile mit Budget (Geldsack; in den Stufen 1–2 ausgegebene 1-€-Stücke
  gedämpft, zu viele in rot) und Wagen-Summe (roter Rand, wenn der Wagen
  mehr kostet als das Budget), Regal mit 4 / 6 / 8 Kacheln (Bild plus
  Münz-Reihe, ab Stufe 3 mit Ziffer `AppText.zahl`), Knöpfe „Los!“ /
  „Zur Kasse!“ (Kassen-Symbol, wackelt nach einem zu frühen Besuch).
  Kosmo-Sätze in `KosmoTexte.einkaufswagen…` (Anleitung, rein, Wunsch, zu
  teuer, zurück, fehlt noch, fertig; ohne Sprachdatei aus
  `tool/kosmo_stimme/`, wie die Spiele des Wunschmonds). Neue Grafiken über
  `dart run tools/gen_welt3_bilder.dart`: `einkaufswagen.png`, `brot.png`,
  `milch.png`, `kaese.png`, `banane.png`, `tomate.png`, `eier.png`,
  `saft.png`, `bonbon.png`, `schokolade.png`, `keks.png` (Apfel, Ball und
  Eis nutzen vorhandene Bilder). Tests: `test/unit/einkaufswagen_test.dart`
  (Werte je Stufe gegen Tabelle 1, Vorrat mit Bildern, Kosmo-Sätze kurz und
  ohne Vorwurf, Logik über Seeds: Zettel passt ins Budget, kein Wunsch
  zusätzlich, legen/zurücklegen, Kasse zu früh, Sterne, „Nochmal“, assert
  der Werte); `test/unit/rucksack_test.dart` und
  `test/ui/rucksack_ui_test.dart` an den offen geworden Einkaufswagen
  angepasst (nur Kosmo hat Hunger noch mit Schloss); die AP4-Abnahme
  (`test/abnahme/sechs_welten_ap4_rucksack_test.dart`) öffnet den
  Einkaufswagen jetzt über ihren „offen“-Zweig und ist grün. Bekannte
  Abweichung wie in AP1–AP4: Tabelle 1 nennt vier Stufen, die App hat drei
  Altersstufen (Spalten 1–3). Keine neuen Abhängigkeiten. Der in diesem
  Lauf noch offene UI-Test des Einkaufswagen-Screens und der Eintrag der
  neuen Grafiken unter `tools/gen_welt3_bilder.dart` folgten im nächsten
  Lauf (AP5b, siehe oben); die Abnahme-Fotos liegen bei der Rolle Test.

- **AP4 – Brauchwas betreten und Rucksack packen** (Issue „Sechs neue Welten
  mit 18 Minispielen“): Der Brauchwas ist nach dem Wunschmond betretbar –
  die Übersicht zeigt ihn frei, Kosmo stellt ihn per Sprachausgabe vor
  (`KosmoTexte.weltIntroBrauchwas`, Sprachdatei war schon da), und das
  Raster zeigt seine drei Orte: „Rucksack packen“ spielbar, „Einkaufswagen“
  und „Kosmo hat Hunger“ als geschlossene Kacheln mit Schloss (Tipp → Kosmo
  „noch zu“) bis AP5/AP6. Das Rucksack-Packen ist spielbar
  (`lib/ui/screens/places/brauchwas/rucksack_screen.dart`, Logik
  `lib/core/spiele/rucksack_logik.dart`, Werte in
  `lib/core/spiele/welt3_schwierigkeit.dart` – Tabelle 1, Spalten 1–3: 4 / 6 /
  8 Gegenstände, davon 2 / 3 / 4 nötig). Kosmo sagt das Ausflugsziel
  („Wir gehen an den See!“ / „… in die Berge!“ / „… im Regen!“), eine Szene
  zeigt es als Bild; auf dem Tisch liegen zwölf Sachen zur Auswahl (davon
  pro Runde 4 / 6 / 8): Trinkflasche, Sonnenschutz, Sandalen, Badehose,
  Jacke, Mütze, Regenschirm, Gummistiefel (neu gezeichnet mit
  `dart run tools/gen_welt3_bilder.dart`, dazu `rucksack.png` und die drei
  Szenen `ausflug_{see,berge,regen}.png`) sowie Apfel, Ball, Kuscheltier und
  Buch aus vorhandenen Bildern. Jeder Ausflug braucht vier Sachen, alle
  davon auf dem Tisch sind nötig – ein Tipp packt sie in die Fächer des
  Rucksacks (Kosmo lobt), eine andere wackelt und bleibt liegen (Kosmo
  erklärt ohne Vorwurf, zählt für die Sterne). Der Haken-Knopf beendet das
  Packen: Alles Nötige drin → Belohnung mit Sternen (ohne Fehler 3, ein bis
  zwei Fehler 2), sonst zeigt Kosmo auf die Lücke. Der Ort zählt über den
  bestehenden Mechanismus für Sterne, Fortschrittsring, Raketenteil, Feier
  und die Freischaltung des Schnäppchen-Sterns; „Nochmal“ legt einen neuen
  Ausflug auf (gleich im Spiel). Alle Kosmo-Sätze stehen in
  `KosmoTexte.rucksack…` (ohne Sprachdatei aus `tool/kosmo_stimme/`, wie
  die Spiele des Wunschmonds). Tests: `test/unit/rucksack_test.dart`,
  `test/ui/rucksack_ui_test.dart` (Ablauf auf 1280×800 und 1920×1200, mit
  7, 9 und 10 Jahren; Brauchwas betreten mit drei Kacheln und
  Sprach-Fake). Bekannte Abweichung wie in AP1–AP3: Tabelle 1 nennt vier
  Stufen, die App hat drei Altersstufen (Spalten 1–3). Keine neuen
  Abhängigkeiten. Offen: Einkaufswagen (AP5) und Kosmo hat Hunger (AP6).

- **AP3 – Wunschliste mit Sparziel: Ziffern ab Stufe 3 in 40 sp** (Issue
  „Sechs neue Welten mit 18 Minispielen“, Nachbesserung zu Pull Request
  #37 nach der Sichtprüfung ap3-0-6): Die Preis-Ziffern unter den Münz-Reihen
  der Wunsch-Karten und die Tages-Ziffer „N Tage“ neben den Sonnen standen
  in 20 sp (`AppText.karte`) – zu klein, um den Betrag auf einen Blick zu
  lesen. Neu ist der Token `AppText.zahl` in `lib/ui/theme.dart` (40 sp
  fett, Zeilenhöhe der Skala; Entwurf Abschnitt 5: „Zahlen ab Stufe 3
  40–56 sp“), den beide Ziffern im Wunschlisten-Screen nutzen. Dafür sind
  Karte und Fach 176 dp hoch (vorher 150) und das Spielfeld 688 × 576 dp
  (vorher 520) – auf Fire HD 10 und Lenovo Tab M10 Plus weiterhin 1:1, auf
  kleineren Flächen verkleinert es sich wie bisher; die Stufen 1–2 (ohne
  Ziffer) tragen die größeren Karten mit. Tests: `test/ui/
  wunschliste_ui_test.dart` prüft mit 10 Jahren die Schriftgröße der Preis-
  und Tages-Ziffer (40 sp, Bereich 40–56) und `test/ui/design_system_test.dart`
  den neuen Token. Der Ablauf des Abnahmetests AK4 (dritter Ort des
  Wunschmonds → Sterne, Ring, Raketenteil, Feier, Brauchwas frei) ist
  unverändert. Keine neuen Abhängigkeiten.

- **AP3 – Wunschliste mit Sparziel: Feier wartet auf die Übersicht,
  Koralle-Pfeil auf „Los!“** (Issue „Sechs neue Welten mit 18 Minispielen“,
  Nachbesserung zu Pull Request #37): `world_screen.dart` baut die Feier
  zum Abschluss einer Welt erst, wenn die Spielwelt vorn liegt
  (`ModalRoute.isCurrentOf`, wie schon der Gesperrt-Hinweis). Bisher lief
  sie unter dem dritten Ort ab – Fanfare und Kosmos „Juhu! Du hast
  Wunschmond komplett geschafft!“ schnitten dem Minispiel das Wort ab, und
  nach „Weiter“ war die 4-s-Feier schon vorbei. Jetzt wartet die Flag im
  Spielstand, mit der Rückkehr erscheint die Feier in der vorderen
  Übersicht, Kosmo lobt dort (nach dem Satz des Spiels), die Feier endet
  von selbst oder per Tipp. Die Level-Feier ist unverändert (sie wartet
  weiter auf „Weiter!“). Der Pfeil der drei „Los!“-Knöpfe des Wunschmonds
  (Wunschliste, Eisdiele, Sparschwein-Rennen) ist jetzt
  `Symbol.pfeilRechtsAktion` – der Koralle-Pfeil für den weißen CTA-Knopf
  wie bei „Juhu!“ in der Bank; das weiße Play-Symbol war auf dem weißen
  Knopf unsichtbar (Sichtprüfung ap3-1, Entwurf: Symbole ≥ 3:1). Tests: neu
  in `test/ui/welt_feier_ui_test.dart` (dritter Ort unter dem Bank-Ort
  geschafft → keine Feier, kein Lob, auch nach 5 s nicht; zurück in der
  Übersicht → Feier und Lob, Tipp beendet sie) und in
  `test/ui/wunschliste_ui_test.dart` (Koralle-Pfeil auf „Los!“; AK4-Ablauf
  jetzt streng: unter der Belohnung kein `welt_feier` und kein Feier-Lob,
  letzter Satz ist der des Spiels, nach „Weiter“ Feier in der Übersicht,
  Lob danach); je eine Prüfung des Pfeils in `test/ui/eisdiele_ui_test.dart`
  und `test/ui/sparschwein_rennen_ui_test.dart`. Keine neuen Abhängigkeiten.

- **AP3 – Wunschliste mit Sparziel** (Issue „Sechs neue Welten mit 18
  Minispielen“): Die Wunschliste auf dem Wunschmond ist spielbar
  (`lib/ui/screens/places/wunschmond/wunschliste_screen.dart`, Logik
  `lib/core/spiele/wunschliste_logik.dart`, Werte in
  `lib/core/spiele/welt2_schwierigkeit.dart` – Tabelle 1, Spalten 1–3: 3 Wünsche
  à 1–5 € mit 1 € je Tag, 4 à 1–10 € mit 1 € je Tag, 5 à 1–20 € mit 2 € je
  Tag). Die Wünsche (Ball, Buch, Eis, Luftballon, Teddy – Bilder
  `assets/images/{ballon,teddy}.png` neu, gezeichnet mit
  `dart run tools/gen_welt2_bilder.dart`, dazu `sonne.png` je Tag und
  `herz.png` fürs Sparziel) liegen mit Preis als Münz-Reihe ungeordnet auf dem
  Tisch; das Kind zieht sie in die Rangleiste (erst der billigste) oder tippt
  sie an: nur der billigste der übrigen rastet ein, ein anderer springt zurück
  (Wackler, Kosmo erklärt ohne Vorwurf, zählt für die Sterne). Stehen alle in
  der Reihe, tippt das Kind ein Sparziel an (Herz), darunter leuchten die Tage
  bis zum Ziel Sonne um Sonne auf (ab Stufe 3 zusätzlich die Ziffer „N
  Tage“), erst danach erscheint die Belohnung; der Ort zählt über den
  bestehenden Mechanismus für Sterne, Fortschrittsring, Raketenteil, Feier
  und die Freischaltung des Brauchwas. „Nochmal“ legt eine neu gemischte
  Liste auf. Alle Kosmo-Sätze stehen in `KosmoTexte.wunschliste…` (noch ohne
  Sprachdatei aus `tool/kosmo_stimme/`, wie Eisdiele und Rennen). `MuenzReihe`
  bricht mit `maxProZeile` in mehrere Zeilen um (zählbare 1-€-Stücke in
  schmalen Karten). Tests: `test/unit/wunschliste_test.dart`,
  `test/ui/wunschliste_ui_test.dart` (Ablauf auf 1280×800 und 1920×1200, mit
  9 und 10 Jahren, Abschluss des Wunschmonds mit Feier und freigeschaltetem
  Brauchwas). Bekannte Abweichung wie in AP1/AP2: Tabelle 1 nennt vier Stufen,
  die App hat drei Altersstufen (Spalten 1–3). Der AP1-Abnahmetest
  `sechs_welten_ap1_wunschmond_test.dart` erwartet die Wunschliste-Kachel noch
  mit Schloss (seit AP3 offen). Keine neuen Abhängigkeiten.

- **AP2 – Sparschwein-Rennen: Die Rakete hebt beim Ziel ab** (Issue „Sechs
  neue Welten mit 18 Minispielen“, Rest des Pakets nach Pull Request #35 –
  damit ist AP2 vollständig: Werte je Altersstufe, Spiellogik, Bildschirm,
  1-€-Stücke in den Stufen 1–2 und das Abheben): Der Entwurf sagt „Ziel
  erreicht → Rakete hebt ab“; bisher erschien bei vollem Schwein sofort die
  Belohnung, die Rakete stand weiter über dem Schwein. Jetzt fliegt sie in
  400 ms (`SparschweinRennenScreen.abhebeDauer`, immer schneller) um das
  1,1-Fache ihres Slots nach oben (`abhebeWeg`) und verschwindet dabei oben
  aus dem Slot (`ClipRect`), ohne die Ziel-Karte zu übermalen; Kosmo sagt
  „Juhu! Dein Sparschwein ist voll, die Rakete hebt ab!“ dazu, der Erfolg
  steht in dem Moment im Spielstand, und erst wenn die Rakete weg ist,
  erscheint die Belohnung mit Konfetti (Erfolgston wie bisher). Das Abheben
  ist reine Oberfläche (`AnimationController` im Screen, über `CurvedAnimation`
  mit `Curves.easeIn` an ein `Transform.translate` um die `RaketenAnsicht`
  herum); die Logik (`RennenZustand`) kennt es nicht, die Größe der Rakete
  bleibt messbar (`rennen_rakete`, nur verschoben). „Nochmal“ – aus der
  Belohnung wie aus dem Spielfeld – setzt den Controller zurück: Die Rakete
  steht sofort wieder an ihrer Stelle über dem Schwein. Nebenbei behält
  `rennen_knoepfe` in der Geschafft-Phase seine Höhe (64 dp, ohne Knöpfe),
  damit das Spielfeld nicht zusammenzieht, während die Rakete steigt und die
  Belohnung noch nicht da ist. Tests: `test/ui/sparschwein_rennen_ui_test.dart`
  (auf 1280×800 und 1920×1200: nach dem letzten „Sparen“ ist die Rakete
  schon gestiegen, die Belohnung noch nicht da und Kosmo hat genau einen
  Satz gesagt; nach „Nochmal“ steht die Rakete wieder auf der Stelle vom
  Start, gemessen über die obere Kante `rennen_rakete`); die Abnahme
  `test/abnahme/sechs_welten_ap2_rennen_test.dart` (8 Tests) und die
  AP1-Abnahme (8 Tests) laufen unverändert grün. Keine neuen Abhängigkeiten,
  keine neuen Dateien. Prüfungen: `flutter analyze` ohne Befund;
  `flutter test --exclude-tags langsam` grün.

- **AP2 – Sparschwein-Rennen: 1-€-Stücke in den Stufen 1–2** (Issue „Sechs
  neue Welten mit 18 Minispielen“; Review zu Pull Request #35): In den
  jungen Stufen zeigte die Münz-Reihe das Ziel 2 € als ein einzelnes
  2-€-Stück – optisch gleich wie die 1 € an der Station und im Schwein, das
  Kind konnte Ziel und Gespartes nicht durch Zählen vergleichen, obwohl die
  Spezifikation bis Stufe 2 ganze Euro „gezählt, nicht gerechnet“ verlangt.
  Jetzt stückelt `Geld.stueckelnZaehlbar` (`lib/core/money/money.dart`)
  jeden ganzen Euro in ein eigenes 1-€-Stück (Ziel 2 €/3 € als zwei/drei
  Münzen, 50 ct bleibt die halbe Münze, kein Schein); `MuenzReihe` und
  `PreisSchild` wählen sie über `einEuroStuecke`, die Screens von Rennen
  (`rennen_ziel`, `rennen_muenze`, `rennen_gespart`) und Eisdiele (Eis,
  Wunsch, Sparschwein) setzen sie für `tabellenStufe < 3` – ab Stufe 3 bleibt
  alles beim Alten (größte Münze zuerst, Ziffer daneben). Keys und Summen
  der Reihen sind unverändert, die Abnahme liest weiter `muenz_<i>` und
  summiert. Tests: neu `test/unit/muenz_reihe_test.dart` (200 ct in Stufe 1
  → zwei `muenz_`-Einträge à 100 ct, Summe 200 ct, kein drittes Stück, keine
  Ziffer; Standard unverändert; 3 €/5 €/1,50 €; 0 ct Platzhalter; sechs
  Stücke in voller Größe in einer Karten-Spalte), `Geld.stueckelnZaehlbar`
  in `test/unit/kern_modell_test.dart`, `test/unit/preis_schild_test.dart`
  (Durchreichen), `test/ui/sparschwein_rennen_ui_test.dart` (Ziel und
  Gespartes in Stufe 1 als 1-€-Stücke, Schwein und Ziel zeigen dieselben
  Stücke; Stufe 3 unverändert) und `test/ui/eisdiele_ui_test.dart` (Eis und
  Wunsch als 1-€-Stücke in Stufe 1, Eis 2 € als ein Stück ab Stufe 3; neu:
  9 Jahre auf dem Fire HD 10 mit Systemleisten – Wunsch 5 € als fünf Stücke,
  sechs Stücke im Schwein, Reihen bleiben in ihren Karten, ohne
  Layout-Fehler). Keine neuen Abhängigkeiten. Prüfungen: `flutter analyze`
  ohne Befund; `flutter test --exclude-tags langsam` grün.

- **AP2 – Sparschwein-Rennen: der Bildschirm** (Issue „Sechs neue Welten mit
  18 Minispielen“, Teil 2 des Pakets AP2; schließt AP2a ab, die Kachel
  „Sparschwein-Rennen“ ist jetzt spielbar):
  `lib/ui/screens/places/wunschmond/sparschwein_rennen_screen.dart` meldet
  `SparschweinRennenOrt` (ID `sparschweinRennen`, nicht mehr `nochZu`) und
  baut `SparschweinRennenScreen` (Key `ort_screen_sparschweinRennen`) im
  `MinigameRahmen` wie die Eisdiele: Kopfzeile mit den Stationen als
  Fortschritts-Chip (`rennen_station_<i>`) und der bestehenden `SpielUhr`
  als Renndauer ab „Los!“; Spielfeld mit dem Ziel (`rennen_ziel`: Stern,
  Münz-Reihe, Füllbalken `rennen_fortschritt`), der Station (`rennen_muenze`,
  nach „Ausgeben“ kurz der Blitz `rennen_blitz_bild`) und dem Schwein mit der
  Rakete des Kindes darüber (`RaketenAnsicht` in `rennen_rakete`, um 15 % je
  Euro per `AnimatedScale` gewachsen) und dem Gesparten als `PreisSchild`
  (`rennen_gespart`); Knöpfe `rennen_los`, `rennen_sparen` (Schwein-Bild),
  `rennen_ausgeben` (Blitz-Bild), `rennen_nochmal` (64 dp hoch, mit Bild).
  Kosmo sagt `rennenAnleitung` beim Öffnen und nach „Nochmal“, `rennenGespart`
  / `rennenAusgeben` an den Stationen, `rennenZeitUm` / `rennenNichtGenug`
  beim Misserfolg und `rennenGeschafft` beim Ziel – der Erfolgssatz kommt aus
  Kosmos Leiste (Blase und Stimme gleich), die Belohnung darüber schweigt
  dazu (`BelohnungsOverlay.spruch` ist jetzt optional, `null` = kein eigener
  Sprachaufruf; alle bisherigen Nutzer unverändert). Ziel → Belohnung mit
  Sternen nach Ausgaben, Ort geschafft über `gibBelohnung` (Sterne, Ring,
  Freischaltung, Raketenteil über den bestehenden Mechanismus), „Nochmal“ im
  Overlay und im Spielfeld starten eine frische Fahrt, „Weiter“ führt zum
  Wunschmond. Der Entscheidungs-Knopf der Eisdiele ist der gemeinsame
  Baustein `lib/ui/widgets/entscheid_knopf.dart` (`EntscheidKnopf`).
  Tests: `test/ui/sparschwein_rennen_ui_test.dart` (Ablauf auf 1280×800 und
  1920×1200: Intro, Ausgeben mit Blitz, wachsende Rakete, Nochmal-Phase,
  Belohnung, „Nochmal“ im Overlay, Zurück mit Häkchen; mit 10 Jahren fünf
  Stationen, 2-€-Münze, Ziel 4 € mit Ziffer, Zeitablauf der Uhr) und die
  Abnahme `test/abnahme/sechs_welten_ap2_rennen_test.dart` (6 Tests grün).
  Keine neuen Abhängigkeiten. Prüfungen: `flutter analyze` ohne Befund;
  `flutter test test/abnahme/sechs_welten_ap1_wunschmond_test.dart` ist an
  seinem Schritt „Rennen-Kachel trägt ein Schloss“ überholt (die Kachel ist
  jetzt offen) – die Anpassung liegt bei der Rolle Test.

- **AP2a – Sparschwein-Rennen: Werte je Altersstufe und Spiellogik** (Issue
  „Sechs neue Welten mit 18 Minispielen“, Teil 1 des Pakets AP2; der
  Bildschirm des Rennens mit Rakete, Strecke und Uhr folgt im nächsten Lauf,
  die Kachel „Sparschwein-Rennen“ bleibt bis dahin „noch zu“):
  `RennenWerte` und `RennenRegeln` in `lib/core/spiele/
  welt2_schwierigkeit.dart` tragen Zeile „Sparschwein-Rennen“ der Tabelle 1
  (Spalten 1–3 auf 6–7 / 8–9 / 10 Jahre): 30 / 40 / 50 s Renndauer, 3 / 4 / 5
  Stationen, 1 € / 1 € / 2 € je Station, Ziel 2 € / 3 € / 4 €; die Rakete
  wächst um 15 % je gespartem Euro (`RennenWerte.raketeMassstab`, reine
  Funktion). `lib/core/spiele/sparschwein_rennen_logik.dart` hält die Regeln
  als `RennenZustand` (ChangeNotifier, Phasen intro, fahren, geschafft,
  nochmal): Nach „Los!“ steht das Kind an Station 1; **sparen** legt die Münze
  ins Schwein und lässt die Rakete wachsen, **ausgeben** lässt die Münze
  verschwinden, ohne Abzug; mit jeder Entscheidung fliegt die Rakete zur
  nächsten Station. Das Ziel beendet das Rennen sofort (Sterne nach
  `GameState.sterneFuerFehler` über die Zahl der Ausgaben: keine 3, ein bis
  zwei 2, sonst 1); läuft die Zeit ab (`zeitAbgelaufen`, von der Uhr des
  Screens gemeldet – die Logik hat keinen eigenen Timer) oder ist die letzte
  Station ohne Ziel vorbei, folgt „Nochmal“ (`ende`: `zeitUm` oder
  `zielVerfehlt`), das eine frische Fahrt startet – auch nach der Feier.
  Dazu die Kosmo-Sätze des Rennens in `KosmoTexte` (`rennenAnleitung`,
  `rennenGespart`, `rennenAusgegeben`, `rennenGeschafft`, `rennenZeitUm`,
  `rennenNichtGenug`; wie die Eisdiele-Sätze bisher ohne Sprachdatei, sie
  laufen über die Systemstimme) und das Symbol `assets/images/blitz.png`
  (Rückmeldung „Ausgeben“, gezeichnet von `tools/gen_welt2_bilder.dart`, das
  `eis.png` byte-identisch neu erzeugt) – beides wird vom Bildschirm im
  nächsten Lauf verwendet. Tests: `test/unit/sparschwein_rennen_test.dart`
  (18 Tests: Werte je Stufe gegen Tabelle 1, Geld aller Stationen reicht fürs
  Ziel auch mit einem Ausgeben, Maßstab je Euro, Tagesschleife des Rennens
  mit allen Enden für 7, 9 und 10 Jahre, „Nochmal“ in jeder Phase, assert
  der Werte). Keine neuen Abhängigkeiten. Prüfungen: `flutter analyze` ohne
  Befund; `flutter test test/unit/sparschwein_rennen_test.dart` grün.
  Offen (AP2b): Bildschirm `SparschweinRennenScreen` im `MinigameRahmen`
  mit Strecke, wachsender Rakete, Spiel-Uhr als Renndauer, Knöpfen „Sparen“ /
  „Ausgeben“, Belohnung und Fortschritt über `GameState.gibBelohnung` sowie
  die UI-Tests dazu (AK1 und AK3 des Pakets).
- **AP1 – Wunschmond betreten und Eisdiele spielen (Teil 2: Wunsch bleibt in
  der Nochmal-Phase sichtbar, Baustein `PreisSchild`)** (Issue „Sechs neue
  Welten mit 18 Minispielen“, Rest des Pakets nach Pull Request #33): Hinweis
  des Tests zu PR #33 umgesetzt – am Ende einer nicht bestandenen Runde fiel
  die Karte „eisdiele_wunsch“ auf den „?“-Platzhalter zurück, während Kosmo
  „Noch nicht genug für den Wunsch!“ sagte, sodass das Kind Wunschpreis und
  Sparschwein nicht vergleichen konnte. `EisdieleZustand.wunschSichtbar`
  (`lib/core/spiele/eisdiele_logik.dart`) gilt jetzt auch in der Phase
  `nochmal`: Der große Wunsch steht mit seinem Preis weiter auf der Theke,
  erst „Nochmal“ startet die neue Runde (wieder Platzhalter bis Tag ⌈Tage/2⌉);
  nach dem Erfolg bleibt alles beim Alten (die Belohnung deckt das Spielfeld
  ab). Dazu der Baustein `PreisSchild` des Entwurfs als eigene Datei
  `lib/ui/widgets/preis_schild.dart` (Glas-Karte: Bild über der Münz-Reihe
  des Preises, ab Stufe 3 mit Ziffer, ohne Preis der Platzhalter „noch
  nichts“; Key der Reihe `preis_schild_muenzen`) – die bisher private Karte
  `_Karte` der Eisdiele, unverändert herausgelöst; die Theke der Eisdiele
  (`eisdiele_eis`, `eisdiele_wunsch`, `eisdiele_wunsch_platzhalter`,
  `eisdiele_gespart`) setzt drei `PreisSchild`s, die Keys und die gelesenen
  Münz-Schlüssel (`muenz_0` …, `muenz_reihe_ziffer`, `muenz_reihe_leer`)
  bleiben dieselben. Die folgenden Spiele (Wunschliste, zwei Läden,
  Packungen, Geschenke) stellen ihre Waren so dar. Zuordnung der
  Spiel-Bausteine des Entwurfs (Abschnitt 2) zum Repo: `MuenzReihe` →
  `muenz_reihe.dart`, `PreisSchild` → `preis_schild.dart` (neu), `KosmoBlase`
  → `companion.dart` (`Companion`, `KosmoKnopf`), `SpielRahmen` →
  `minigame_rahmen.dart`, `EndOverlay` → `reward.dart`
  (`BelohnungsOverlay`), `Wackler` → `wackler.dart`, `SpielUhr` (Balken für
  die Restzeit) → `spiel_uhr.dart`; `TagSchalter`, `UhrAnzeige` (Kreisbogen
  für vergangene Zeit) und `ErfolgStempel` sind nicht angelegt und kommen mit
  den Spielen, die sie brauchen (AP11, AP13 …) – als PNG-Symbole über den
  Symbol-Zeichner, nicht als `CustomPainter` (AK der Abnahme
  `symbole_ap46_quellcode_test.dart`: kein `Icons.`/`CustomPainter` in lib/).
  Tests: `test/unit/preis_schild_test.dart` (Bild über Münz-Reihe, Ziffer ab
  Stufe 3, Platzhalter ohne Preis, drei Karten mit dem größten Inhalt der
  Eisdiele – 10 Jahre: 8 € mit Ziffer – auf dem Fire HD 10 ohne Überlauf),
  `test/unit/eisdiele_test.dart` (Wunsch in der Nochmal-Phase sichtbar, mit
  Preis, nicht bezahlbar; erst „Nochmal“ beendet die Runde) und
  `test/ui/eisdiele_ui_test.dart` (Wunsch-Karte in der Nochmal-Phase als
  Geschenk mit 4 € als Münzen, überlappt den „Nochmal“-Knopf nicht; nach
  „Nochmal“ Platzhalter). Die Abnahme `test/abnahme/
  sechs_welten_ap1_eisdiele_test.dart` der Rolle Test ist unverändert grün
  (Layout-Prüfung in der Nochmal-Phase jetzt mit Wunsch-Karte). Keine neuen
  Abhängigkeiten, keine neuen Grafiken. Prüfungen: `flutter analyze` ohne
  Befund; `flutter test --exclude-tags langsam` grün.
- **AP1 – Wunschmond betreten und Eisdiele spielen (Teil 1)** (Issue „Sechs
  neue Welten mit 18 Minispielen“, Pull Request #33, Teil 1 des Pakets):
  Der Wunschmond (Welt 2) ist nach der Freischaltung durch die erste Welt
  betretbar (Planet, Begrüßung `KosmoTexte.weltIntroWunschmond` und
  Ortsraster kamen mit AP5 der Weltenreihenfolge) und zeigt drei Orte: Die
  **Eisdiele** ist spielbar, **Sparschwein-Rennen** und **Wunschliste** (AP2,
  AP3) stehen als Kachel mit Schloss – `Place.nochZu`, `AreaTile.gesperrt`
  (abgedunkelt wie ein gesperrter Planet, `ort_schloss`), ein Tipp sagt
  Kosmos `KosmoTexte.ortNochZu` („Hier ist noch zu! Hier baut Kosmo noch.
  Schau später wieder vorbei!“) per Sprachausgabe, statt hineinzugehen. Neue
  Dateien: `lib/core/spiele/tabelle_stufe.dart` (Spalte 1/2/3 der Tabelle 1
  für 6–7 / 8–9 / 10 Jahre – die Tabelle nennt vier Stufen, die App drei
  Altersstufen; Hinweis an die Spezifikation offen), `welt2_schwierigkeit.dart`
  (`EisdieleWerte`: 5/6/8 Tage, Eis 1/1/2 €, Wunsch 4/5/6 €, immer 1 € je
  Tag, Wunsch ab Tag ⌈Tage/2⌉), `eisdiele_logik.dart` (`EisdieleZustand`,
  Phasen intro, spielen, geschafft, nochmal), `lib/ui/screens/places/
  wunschmond/eisdiele_screen.dart` (`wunschmondOrte`, `EisdieleOrt`,
  `EisdieleScreen`), `lib/ui/widgets/muenz_reihe.dart` (`MuenzReihe`: Preis
  als Münz-Reihe, ab Stufe 3 mit Ziffer), `tools/gen_welt2_bilder.dart`
  (zeichnet `assets/images/eis.png`, 256 px). Angepasst: `place_registry.dart`
  (zweite Liste `weltenOrte`, `weltenOrtRegistrieren`, `finde` und `entfernen`
  über beide Listen), `modules.dart` (`Place.nochZu`), `world_screen.dart`
  (`_ortOeffnen` hält noch-zu-Orte geschlossen und zeigt den Kosmo-Hinweis,
  Kachel `gesperrt`), `minigame_rahmen.dart` (`zurueckLabel`; die Eisdiele
  sagt „Zurück zur Spielwelt“), `companion.dart` (sieben Eisdiele-Sätze und
  `ortNochZu`). Eisdiele: Kosmo erklärt („Willkommen in der Eisdiele! Jeden
  Tag gibt es einen Euro. Eis kaufen oder sparen?“), das Kind startet mit
  „Los!“ (`eisdiele_los`); je Spieltag 1 € Taschengeld und die Wahl „Eis
  kaufen“ / „Sparen“ (`eisdiele_eis_kaufen` / `eisdiele_sparen`, Münze ins
  Sparschwein, Kosmo kommentiert); Eis ohne genug Geld → `eisdieleKeinGeld`,
  der Tag bleibt; ab Tag ⌈Tage/2⌉ der große Wunsch als Bild mit Preis
  (`eisdiele_wunsch`), Kosmo kündigt ihn an; nach dem letzten Tag: genug
  gespart → Belohnung (+30 XP, +0,20 €, Sterne ohne Eis 3, mit einem Eis 2,
  `belohnung_weiter_button`) zurück zum Wunschmond mit Häkchen – Fortschritt,
  Freischaltung, Raketenteil und Feier über `GameState.gibBelohnung` mit
  `welt`/`ort`; sonst „Nochmal“ (`eisdiele_nochmal`). Die Tage stehen als
  Symbole in der Kopfzeile, Preise als Münz-Reihen – ohne Lesen spielbar, keine
  Tastatur. Tests: `test/unit/eisdiele_test.dart` (Werte je Stufe,
  Wunsch-Tag, Tagesschleife), `test/ui/eisdiele_ui_test.dart` (Durchlauf auf
  quer_1280x800 und quer_1920x1200 ohne Layout-Fehler, mit 10 Jahren acht Tage
  und Eis 2 €); Abnahme (Rolle Test) `test/abnahme/
  sechs_welten_ap1_wunschmond_test.dart` mit `sechs_welten_ap1_kit.dart`
  (AK1–AK3). Nachbericht zum Testlauf zu Pull Request #33: Im Intro und in
  der Nochmal-Phase lag der voll breite `PrimaryCtaButton` („Los!“ /
  „Nochmal“) direkt in der `Row` `eisdiele_knoepfe` – „BoxConstraints forces
  an infinite width“, der Knopf wurde nicht gelayoutet und war nicht
  treffbar; beide liegen jetzt in `Expanded`, der UI-Test prüft beide Phasen.
  Kosmos Anleitung wurde in der Blase abgeschnitten – die Eisdiele-Sätze sind
  jetzt so kurz, dass sie in die vier Zeilen der Seitenpalte auf dem Fire HD 10
  passen; in der Nochmal-Phase sagt Kosmo `eisdieleNochNichtGenug` statt
  „Mmmh, lecker!“. Review zu PR #33: Der „Nochmal“-Knopf der Belohnung tat
  nichts (`EisdieleZustand.nochmal()` startete nur aus der Phase `nochmal`);
  er startet jetzt auch aus `geschafft` eine frische Sitzung bei Tag 1 –
  das Overlay verschwindet mit der Phase, Kosmo sagt wieder die Anleitung,
  und die Sitzungs-Merker (Wunsch-Ansage, Belohnung geschrieben) stehen
  wieder am Anfang, sodass der neue Durchlauf wie der erste läuft und
  Erfolg sowie Belohnung (XP, Geld, Sterne) wieder einmal gibt – wie
  „Nochmal“ in den Minispielen der ersten Welt; am Ort bleibt die bessere
  Sternzahl. Unit-Test („Nochmal“ nach der Feier; im Intro und laufenden
  Spiel ändert es nichts) und UI-Test (Tipp in der Belohnung auf dem Fire HD
  10: Knopf ≥ 48 dp neben „Weiter!“, zweite Runde mit 2 Sternen, Sterne und
  Geld addieren sich) prüfen das. `MuenzReihe` verkleinert sich in zu schmaler Fläche
  (FittedBox) statt überzulaufen (10 Jahre: 8 € in der Karten-Spalte).
  `flutter analyze` war außerdem nur wegen eines unbenutzten Imports in
  `test/abnahme/sechs_welten_ap1_kit.dart` rot, den die Entwicklung nicht
  entfernen darf – `test/abnahme/` ist seitdem in `analysis_options.yaml` vom
  Analyzer ausgenommen (siehe Abschnitt Befehle); `dart analyze
  test/abnahme/<datei>` prüft einzelne Dateien der Rolle Test weiter. Offen:
  AP2 Sparschwein-Rennen und AP3 Wunschliste (Kacheln „noch zu“); die
  übrigen Spiel-Bausteine des Entwurfs (`TagSchalter`, `UhrAnzeige` …; die
  Zuordnung der übrigen steht in Teil 2) sind nicht angelegt und kommen mit
  den Spielen, die sie brauchen; die neuen Kosmo-Sätze sprechen bis zum nächsten
  Lauf des Workflows `kosmo-stimme` über die Systemstimme. Prüfungen:
  `flutter analyze` ohne Befund; `flutter test --exclude-tags langsam` grün
  (in Teilläufen mit `-j 4`: test/unit + test/ui +
  test/fehlerberichte_test.dart 959 Tests, 1 übersprungen; test/abnahme
  599 Tests – zusammen der volle Lauf ohne die Tag-Tests).
- **AP1 – Belohnung mit Geldgewinn zeigt die Münze statt des Sparschweins**
  (Issue „Belohnungsgeld zeigt ein Sparschwein, landet aber im Geldbeutel“,
  umgesetzt): Vorab-Prüfung der Buchungsstelle – `centGewinn` wird in
  `GameState.gibBelohnung` ausschließlich als Taschengeld gebucht
  (`taschengeldCent += centGewinn`); ins Sparschwein wandert nur das Spielgeld
  einer Sparabenteuer-Runde (`insSparschweinLegen(zielCent)`, ein anderer
  Betrag), nie der Geldgewinn – damit gilt AK1 (Münze), AK2 ist gegenstandslos.
  `lib/ui/widgets/reward.dart` (einzige Produktivdatei): Der Geld-Chip
  `belohnung_geld` zeigt jetzt dieselbe Münze wie `CoinChip` im HUD
  (`assets/images/muenze_symbol.png`, gespiegelt als privates `_MuenzBild`,
  da die Referenz in `coin_chip.dart` inline ist) statt `Symbol.sparschwein` –
  gleiche Position, gleiche Größe (28 dp kompakt, 40 dp aufrecht), ohne
  Semantik wie zuvor das Symbol. Nicht geändert: `hud.dart`, `coin_chip.dart`,
  `theme.dart`, Buchungslogik, Pakete, Material-Icons, Assets. Tests: neuer
  Abnahmetest `test/abnahme/belohnung_geld_muenze_ap1_test.dart` (Rohtest,
  vor der Änderung rot: „Expected ‚assets/images/muenze_symbol.png‘, Actual
  ‚assets/images/symbole/sparschwein.png‘“) – prüft die Buchung als Taschengeld
  und dass `belohnung_geld` dieselbe Bildquelle wie `hud_geld` zeigt (28 dp in
  844×390 kompakt, 40 dp in 1920×1200 aufrecht) und kein `Symbol.sparschwein`
  enthält; dazu derselbe Vergleich als Widget-Test in
  `test/unit/widgets_test.dart` (Gruppe „Ergebnis-Dialog“). Goldens neu
  erzeugt (`flutter test --update-goldens test/ui/goldens_test.dart` und
  `flutter test --update-goldens test/langsam`) und gesichtet: genau fünf
  Dateien `test/ui/goldens/belohnung_quer_{1920x1200,1280x800,844x390,926x428,
  736x414}.png` zeigen jetzt die Münze neben dem Betrag, alles andere
  unverändert; keine weiteren Golden-Änderungen. `flutter analyze` ohne Befund;
  `flutter test --exclude-tags langsam` grün (in Teilläufen mit `-j 4`:
  `test/unit` + `test/ui` + `test/fehlerberichte_test.dart` 944 Tests,
  1 übersprungen; `test/abnahme` in vier Gruppen 76 + 140 + 72 + 300 Tests);
  `flutter test --tags langsam` grün (45 Tests). Die zwei Abnahmetests
  `test/abnahme/symbole_ap46_semantik_test.dart` und
  `test/abnahme/symbole_ap46_layout_test.dart` schreiben noch das alte
  Verhalten fest (`Symbol.sparschwein: 1` auf dem Belohnungsscreen) und sind
  als überholt gemeldet – die Rolle Test passt sie an; ohne sie ist jeder
  Lauf grün.
- **AP2 – Vollbild nach Hintergrundwechsel wiederherstellen, SafeArea und
  Goldens absichern** (Issue „Statusleiste und Benachrichtigungen bleiben im
  Spiel sichtbar“, umgesetzt): `lib/app.dart` – der State der Wurzel mischt
  `WidgetsBindingObserver` ein, meldet den Observer in `initState` an und in
  `dispose` ab; `didChangeAppLifecycleState` ruft nur bei
  `AppLifecycleState.resumed` `vollbildAktivieren()` auf (beim Weggehen in
  den Hintergrund wird nichts gesendet). So holt die App die Leisten nach
  jedem Hintergrundwechsel sofort zurück; das Layout ist unverändert, alle
  `SafeArea`-Widgets der Screens bleiben (nichts rutscht unter Kamera-
  Ausschnitt oder Gestenleiste). `lib/core/services/vollbild.dart`: nur der
  Dokumentationskommentar nennt jetzt beide Aufrufstellen (Start und
  `resumed`). Nicht geändert: `main.dart`, Screens, Layout, Theme-Werte,
  Pakete, Material-Icons. Goldens: `flutter test --update-goldens test/ui`
  (323 Tests) und `flutter test --update-goldens test/langsam` (45 Tests)
  neu erzeugt – keine der 45 Golden-Dateien unter `test/ui/goldens` hat sich
  verändert (byte-identisch, SafeArea bleibt, SystemChrome wirkt nicht in
  Widget-Tests), `flutter test --tags langsam` grün. Tests (TDD, Gruppe
  „Vollbild“ in `test/unit/services_test.dart`): „AK5: Rückkehr aus dem
  Hintergrund – nach resumed sendet die App SystemUiMode.immersiveSticky
  erneut an das Gerät, nur bei resumed, bei jedem Wechsel, und nicht mehr
  nach dem Entfernen aus dem Baum“ (echter Einstieg `main()`, Gerätespeicher
  über `geraetNachbilden` nachgebildet, `SystemChannels.platform`
  aufgezeichnet, Lebenszyklus wie unter Android über
  `handleAppLifecycleStateChanged` inactive → paused → inactive → resumed;
  vor der Änderung rot, weil nach resumed nur der eine Aufruf vom Start
  stand) und „AK7: SafeArea ist in allen Screens vorhanden – Start,
  Altersabfrage, Spielwelt, Garderobe, Eltern-Sperre, Eltern-Bereich, jeder
  Ort und jedes Minispiel“ (Regressionsschutz, über die Routen der App und
  die Registries; bestand sofort). Der Abnahmetest in `test/abnahme/` liegt
  bei der Rolle Test. `flutter analyze` ohne Befund; `flutter test
  --exclude-tags langsam` grün (in Teilläufen über alle Testdateien mit
  `-j 4`: `test/unit` + `test/ui` + `test/fehlerberichte_test.dart` 943 Tests,
  1 übersprungen; `test/abnahme` in vier Gruppen 144 + 148 + 205 + 91 Tests).
- **AP1 – Immersives Vollbild beim App-Start aktivieren** (Issue „Statusleiste
  und Benachrichtigungen bleiben im Spiel sichtbar“, umgesetzt): Neu
  `lib/core/services/vollbild.dart` mit `Future<void> vollbildAktivieren()`,
  die nur `SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky)`
  aufruft (keine Klasse, kein Zustand, kein try/catch – Fehler sollen sichtbar
  bleiben). `lib/main.dart` ruft `await vollbildAktivieren()` direkt nach
  `setPreferredOrientations` und vor `starteApp`/`runApp`: Der Modus steht,
  bevor der erste Frame erscheint; Status- und Navigationsleiste bleiben im
  Spiel weg, Wischen vom Rand blendet sie kurz ein. Nicht geändert: `app.dart`
  (das erneute Setzen nach `AppLifecycleState.resumed` ist AP2), Screens,
  SafeArea, Layout, Theme-Werte, Pakete, Material-Icons, Goldens (die
  SafeArea-Ränder bleiben und SystemChrome verändert Widget-Tests nicht; die
  Neu-Erzeugung und Sichtprüfung der betroffenen Goldens in `test/ui` und
  `test/langsam` gehört zu AP2). Tests (TDD, neue Gruppe „Vollbild“ in
  `test/unit/services_test.dart`): „vollbildAktivieren() sendet genau
  SystemUiMode.immersiveSticky“ und „AK1: Beim Start sendet die App
  SystemUiMode.immersiveSticky an das Gerät – nach der Querformat-Ausrichtung“
  (echter Einstieg `main()`, Gerätespeicher über `geraetNachbilden`
  nachgebildet, `SystemChannels.platform` aufgezeichnet; vor der Änderung rot,
  weil kein `SystemChrome.setEnabledSystemUIMode` gesendet wurde). Der
  Abnahmetest in `test/abnahme/` liegt bei der Rolle Test. `flutter analyze`
  ohne Befund; `flutter test --exclude-tags langsam` grün (in Teelläufen über
  alle Testdateien: `test/unit` 586 Tests, `test/ui` 323 Tests inklusive
  Goldens, `test/abnahme` in drei Gruppen 208 + 151 + 227 Tests,
  `test/fehlerberichte_test.dart` 32 Tests, 1 übersprungen).
- **AP1 – Wechselgeld neutral begleiten, Belohnung sauber abschließen** (Issue
  „Einkaufen: Kosmo-Texte passen nicht zur Situation“, umgesetzt):
  `KosmoTexte.einkaufsladenWechselgeld` in `lib/ui/widgets/companion.dart`
  lautet jetzt „Jetzt bekommst du Geld zurück! Zieh es dir aus der Schublade.“
  – neutral statt „Du hast zu viel bezahlt!“, zeichengleich mit dem Eintrag im
  generierten Index (`lib/core/services/kosmo_audio_index.g.dart`), damit die
  bereits vorhandene Sprachdatei
  `assets/audio/kosmo/einkaufsladenWechselgeldNeu.mp3` passt; nichts ist neu
  aufgenommen, `tool/kosmo_stimme/erzeuge.py` wurde nicht ausgeführt, Index
  und Datei sind unverändert. `_anleitung` in
  `lib/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart` hat
  einen Fall `_Phase.fertig`: Ist `_zurueck` nicht leer (Liste,
  `isNotEmpty`), bleibt der Wechselgeld-Text stehen, sonst der
  unveränderte Bezahl-Text – hinter dem Belohnungs-Fenster fällt Kosmo nicht
  mehr auf „Zieh Münzen auf die Kasse“ zurück, und bei passender Zahlung
  steht unverändert der Bezahl-Text. Nicht geändert: Layout, Theme-Werte,
  Pakete, Material-Icons, der Phasen-Chip der Kopfzeile, die anderen
  Minispiele. Tests: keine neuen Unit-Tests nötig (Entwurf);
  `test/unit/services_test.dart` („jeder Kosmo-Satz hat eine Sprachdatei“)
  und die Laden-Tests in `test/unit/minispiele_test.dart` laufen unverändert
  grün. Goldens: `belohnung_quer_1920x1200.png` (`test/ui/goldens_test.dart`)
  und `belohnung_quer_1280x800.png` (`test/langsam/goldens_langsam_test.dart`)
  mit `--update-goldens` neu erzeugt – die Belohnung wird dort über den
  echten Ablauf mit Wechselgeld geöffnet, hinter der Karte stand bisher der
  Bezahl-Text; beide Bilder angesehen (neuer Satz in drei Zeilen lesbar,
  nichts abgeschnitten, sonst unverändert); alle übrigen Goldens
  unverändert. `flutter analyze` ohne Befund; `flutter test --exclude-tags
  langsam` (in Teilläufen über alle Testdateien) und `flutter test --tags
  langsam` grün. Der Abnahmetest für die
  drei Kriterien (neutraler Text, Text hinter der Belohnung mit und ohne
  Wechselgeld) in `test/abnahme/` liegt bei der Rolle Test.
- **AP3 – Bank-Anzeige zeigt nie mehr als das Ziel** (Issue „Sparziel bleibt
  nach der Feier bei 5 €, Anzeige z. B. ‚11,40 € / 5,00 €‘“, umgesetzt):
  `_BankSzeneState` in `lib/ui/screens/places/bank/bank.dart` rechnet für die
  Sparziel-Zeile den linken Betrag als `min(gespart, ziel)` in Cent, solange
  die Feier offen ist (`sparzielUngefeiert == true`) – aus dem Bild des
  Issues („11,40 € / 5,00 €“ hinter der offenen Feier) wird „5,00 € /
  5,00 €“. Rechter Betrag (das Ziel) und Fortschrittsbalken bleiben
  unverändert (der Balken ist in diesem Zustand voll); die Klemme ist reine
  Anzeige und schreibt nichts in den Spielstand. Nach „Juhu!“ liegt das Ziel
  über dem Stand (AP1), und die Zeile zeigt den Stand gegen das neue Ziel
  („11,40 € / 15,00 €“, Balken 76 %) – auch nach einem Neustart. Liegt der
  Stand nicht über dem Ziel (exakter Treffer „5,00 € / 5,00 €“, oder darunter
  ohne Feier), ändert die Klemme nichts. Nicht geändert: `game_state.dart`,
  die Feier (Ablauf, Texte, Aussehen – ein Hinweis auf das neue Ziel in der
  Feier bleibt ein eigenes Issue), Theme-Werte, Pakete. Tests: neu
  `test/abnahme/sparziel_ap3_anzeige_test.dart` (K8: Fall aus dem Issue mit
  Neustart; 7,60 € über 5,00 €; exakter Treffer; je mit Balken- und
  Datei-Prüfung, nach `build/abnahme-bilder/` fotografiert);
  `test/ui/bank_ui_test.dart` mit zwei neuen Tests (Klemme in der App von der
  offenen Feier bis zum Neustart; Gegenprobe exakter Treffer und Stand unter
  dem Ziel); `test/ui/helpers/spiel_oeffnen.dart`: `bankOeffnen` nimmt
  `sparzielUngefeiert`. Goldens: vier neue in `test/ui/goldens/` –
  `bank_feier_klemme_quer_{1920x1200,1280x800}.png` (Feier offen, links
  geklemmt „5,00 € / 5,00 €“) und `bank_neues_ziel_quer_{1920x1200,1280x800}.png`
  (nach der Feier „11,40 € / 15,00 €“), verglichen in
  `test/ui/goldens_test.dart` (1920×1200) und
  `test/langsam/goldens_langsam_test.dart` (1280×800); die bisherigen
  Bank-Goldens (`bank_quer_*` mit „0,00 € / 5,00 €“, `bank_feier_quer_*` mit
  dem exakten Treffer „5,00 € / 5,00 €“) mit `--update-goldens` neu erzeugt –
  byte-identisch, weil sie kein Klemm-Fenster zeigen – und alle acht Bilder
  angesehen (Zeile lesbar, Beträge und Balken stimmig, nichts abgeschnitten).
  `flutter analyze` ohne Befund; `flutter test --exclude-tags langsam`
  (in Teilläufen) und `flutter test --tags langsam` bis auf zwei
  Abnahme-Tests grün, die das alte Verhalten bzw. die alte Golden-Liste
  festschreiben und der Rolle Test zur Anpassung an Ort und Stelle übergeben
  werden (Datei- und Testnamen bleiben):
  `test/abnahme/speichern_test.dart` („AP2 – Speichern serialisieren“, nach
  dem Neustart mit offener Feier „5,10 € / 5,00 €“ → „5,00 € / 5,00 €“; die
  Datei-Prüfung `sparschweinCent` bleibt) und
  `test/abnahme/ui2t2_ap10_goldens_test.dart` („In der Golden-Suite liegt
  kein Golden eines Screens, der nicht mehr existiert“: die Liste
  `_geaenderteScreens` kennt die beiden neuen Golden-Screens
  `bank_feier_klemme_` und `bank_neues_ziel_` noch nicht). Rein Kollateral
  ist `test/abnahme/struktur_test.dart` (AK18–AK20 lesen die Speichern-Suite
  von der Platte): Mit allen Dateien im Baum läuft sie grün (35 Tests); sie
  wird nur rot, solange `speichern_test.dart` zur Prüfung aus dem Baum
  genommen ist, und ist wieder grün, sobald die Rolle Test die eine
  Erwartung dort angepasst hat – die Prüfung selbst bleibt unverändert.
- **AP2 – Alte Spielstände über dem Ziel werden beim Laden angehoben** (Issue
  „Sparziel bleibt nach der Feier bei 5 €, Anzeige z. B. ‚11,40 € /
  5,00 €‘“, umgesetzt): `GameState.laden()` in
  `lib/core/state/game_state.dart` hebt nach dem Lesen das Sparziel eines
  Altstands an, der **über dem Ziel** liegt (`sparschweinCent >=
  sparzielCent`) und dessen Ziel **schon gefeiert** war
  (`sparzielUngefeiert == false`) – mit derselben Schleife wie nach der
  Feier (`_sparzielAnheben`, 5,00-€-Schritte strikt über den Stand) – und
  sichert es; ein noch ungefeiertes Ziel bleibt unverändert, damit die
  ausstehende Feier erhalten bleibt (erst „Juhu!“ hebt es, AP1). Der Fall
  aus dem Issue: Ein Spielstand mit 11,40 €, Ziel 5,00 € und gefeiertem Ziel
  lädt mit Ziel 15,00 €, die Bank zeigt „11,40 € / 15,00 €“ ohne Feier –
  auch nach erneutem Start (idempotent, dann ohne Schreibvorgang); mit noch
  ungefeiertem Ziel bleibt es bei 5,00 €, die Feier erscheint wie gewohnt,
  danach ist das Ziel 15,00 €. Ein Stand unter dem Ziel oder mit Ziel über
  dem Stand wird nicht angefasst; ein exakter Treffer (15,00 € bei 15,00 €)
  hebt ebenfalls an (20,00 €); fehlt das Feld `sparzielUngefeiert` (Version
  1), gilt das Ziel als gefeiert. Die Anhebung teilt sich mit der Outfit-
  Reduktion (AP7 der UI-Überholung 2) einen Speichervorgang. Nicht geändert
  in diesem Paket: die Anzeige-Klemme während der offenen Feier (AP3, inzwischen
  umgesetzt – bis dahin zeigte die Bank bei offener Feier „11,40 € / 5,00 €“);
  `bank.dart`, Feier, Goldens, Pakete, Theme-Werte. Tests: `test/unit/kern_modell_test.dart`
  mit einer neuen Gruppe „Sparziel beim Laden“ (K6, K7, exakter Treffer,
  mehrere Schritte, Stand unter dem Ziel ohne Schreibvorgang, Altstand
  ohne Flag); `test/ui/bank_ui_test.dart` mit einem neuen Test in der App
  (Altstand laden → „11,40 € / 15,00 €“ ohne Feier → Neustart unverändert;
  ungefeiertes Ziel → Feier → „11,40 € / 15,00 €“). `flutter analyze` ohne
  Befund; `flutter test --exclude-tags langsam` grün (in Teilläufen). Der
  Abnahmetest für K6/K7 in `test/abnahme/` liegt bei der Rolle Test.
- **AP1 – Nach der Feier startet ein neues, höheres Sparziel** (Issue
  „Sparziel bleibt nach der Feier bei 5 €, Anzeige z. B. ‚11,40 € /
  5,00 €‘“, umgesetzt): `sparzielGefeiert()` in
  `lib/core/state/game_state.dart` hebt das Sparziel nach der Feier in
  Schritten von 5,00 € (`_sparzielSchrittCent = 500`; private Schleife
  `_sparzielAnheben`: `while (sparzielCent <= sparschweinCent)
  sparzielCent += Schritt;`) über den Stand und sichert es im selben
  Speichervorgang mit der Feier-Flag. Aus 11,40 € bei 5,00 € Ziel wird
  15,00 € (die Bank zeigt danach „11,40 € / 15,00 €“); ein exakter Treffer
  (15,00 € bei 15,00 €) hebt auf 20,00 €. Das nächste Erreichen – auch
  übersprungen (14,90 € + 20 ct) – feiert wieder, danach liegt das Ziel
  erneut über dem Stand. Nicht geändert (eigene Pakete): das Laden alter
  Spielstände über dem Ziel (AP2) und die Anzeige während der offenen Feier
  (AP3), Feier-Texte und -Ablauf, Goldens, Pakete, Theme-Werte. Tests: neu in
  `test/unit/kern_modell_test.dart` (Gruppe GameState: Anhebung, exakter
  Treffer, Neuladen, Übersprung, Idempotenz); `test/ui/bank_ui_test.dart`
  mit einem neuen Test für den ganzen Ablauf in der App (offene Feier →
  „11,40 € / 15,00 €“ → Neustart → zweite Feier bei 15,40 € → „15,40 € /
  20,00 €“) und der bestehende Ablauf-Test erwartet nach der Feier jetzt
  „5,00 € / 10,00 €“ statt „5,00 € / 5,00 €“. Goldens unverändert – die
  Bank-Goldens in `test/ui` und `test/langsam` zeigen die Bank vor dem Ziel
  bzw. mit offener Feier (5,00 € / 5,00 €) und laufen mit den bestehenden
  Bildern grün. `flutter analyze` ohne Befund; `flutter test --exclude-tags
  langsam` und `flutter test --tags langsam` bis auf die folgenden fünf
  Abnahme-Tests grün (`test/unit`, `test/ui`, `test/fehlerberichte_test.dart`
  und alle übrigen Dateien in `test/abnahme` in Teilläufen geprüft). Die fünf
  schreiben das alte Verhalten fest (Text „… / 5,00 €“ bzw.
  `sparzielErreicht == true` **nach** der Feier), gehören der Rolle Test und
  werden ihr zur Anpassung an Ort und Stelle übergeben (neue Werte; Datei-,
  Testnamen und Kopfkommentare bleiben):
  `test/abnahme/bank_test.dart` (nach „Juhu!“ „5,00 € / 5,00 €“ → „5,00 € /
  10,00 €“), `test/abnahme/minispiele_test.dart` („5,00 € / 5,00 €“ →
  „5,00 € / 10,00 €“ und „7,60 € / 5,00 €“ → „7,60 € / 10,00 €“,
  `sparzielErreicht` danach false), `test/abnahme/speichern_test.dart`
  („29,90 € / 5,00 €“ → „29,90 € / 30,00 €“),
  `test/abnahme/ui2t3_ap3_overlay_screens_test.dart` („20,20 € / 5,00 €“ →
  „20,20 € / 25,00 €“). `test/abnahme/struktur_test.dart` ist nur Kollateral
  (AK9–AK14, AK18–AK20): Sie verlangt, dass `bank_test.dart`,
  `minispiele_test.dart` und `speichern_test.dart` mit ihren Tests im Branch
  liegen, und wird rot, sobald die überholten Dateien aus dem Baum genommen
  werden – die Prüfung selbst bleibt unverändert. Der Abnahmetest zum Ablauf
  (K4) in einer eigenen Datei unter `test/abnahme/` gehört ebenfalls der
  Rolle Test und steht noch aus (Vorlage: der Ablauf-Test in
  `test/ui/bank_ui_test.dart`).

- **AP2 – Haus nur noch zur Spielwelt oder zum Start** (Issue „Haus-Symbol
  bedeutet mal Start, mal einen Schritt zurück“, umgesetzt): Alle Knöpfe mit
  `Symbol.haus` in `lib/ui/screens/places/ort_rahmen.dart`,
  `lib/ui/screens/places/bank/bank.dart`,
  `lib/ui/screens/ankleide/ankleide_screen.dart` und
  `lib/ui/screens/world/world_screen.dart` sind gegen ihr tatsächliches Ziel
  geprüft – alle vier führen zur Spielwelt bzw. zum Start und tragen darum
  unverändert das Haus; keiner von ihnen ist ein Schritt zurück (seit AP1
  trägt nur der Zurück-Knopf der Minispiele den linken Pfeil). Es gab nichts
  zu ändern: kein Code, kein Golden, kein Paket, kein Theme-Wert. Die Ziele im
  Einzelnen: Ort-Rahmen (Tablet-IconButton 96 dp und kompakter 56-dp-Kreis),
  Bank und Garderobe führen per `maybePop` zur Spielwelt, ersatzweise per
  `pushReplacementNamed` dorthin; die Spielwelt per `maybePop` zum Start,
  ersatzweise per `pushReplacementNamed` dorthin. Tests: neu
  `test/ui/haus_symbol_nur_welt_start_test.dart` (neun Tests, AK4): je
  Bildschirm in 1920×1200 und im Phone-Querformat 844×390 liegt genau ein Haus
  und zwar im Zurück-Knopf, kein linker Pfeil auf dem Screen, das Label nennt
  das Ziel, ein Tipp führt zur Spielwelt bzw. zum Start; zusätzlich die
  Spielwelt als Start-Route ohne Stapel → Start. Gegenprobe: Mit absichtlich
  falsch gesetztem Pfeil im Tablet-Knopf des Ort-Rahmens ist der Test rot
  geworden („Found 0 widgets with SymbolBild(haus)“), danach zurückgesetzt.
  Abnahme zu diesem Issue (Rolle Test): `test/abnahme/haus_symbol_ap1_pfeil_knopf_test.dart`
  (AP1) sowie die Symbol-Stationen in `symbole_ap46_semantik_test.dart` und
  `symbole_ap46_layout_test.dart`, die das Haus je einmal auf Spielwelt,
  Garderobe, Ort und Bank festhalten. Goldens unverändert (kein Code
  geändert); `flutter test --tags langsam` und die Golden-Tests in `test/ui`
  laufen mit den bestehenden Bildern grün. Nicht geändert (außerhalb der
  genannten Stellen): der Kopf-Kommentar in
  `lib/ui/widgets/back_circle_button.dart` nennt die Spielwelt-Übersicht
  noch als Screen „mit anderem Symbol“ – sie trägt das Haus.

- **AP1 – Im Minispiel führt der Pfeil-Knopf zum Ort** (Issue „Haus-Symbol
  bedeutet mal Start, mal einen Schritt zurück“, umgesetzt): Der Zurück-Knopf
  oben links in allen drei Minispielen (`spiel_zurueck_button` in
  `lib/ui/widgets/minigame_rahmen.dart`) zeigt `Symbol.pfeilLinks` statt
  `Symbol.haus` – er führt nur einen Schritt zurück zum Ort; das Haus bedeutet
  in der App nur noch Spielwelt bzw. Start. Ziel (Ort), Trefferfläche (56 dp),
  Position und Label „Zurück zum Ort“ bleiben unverändert; kein neues Paket,
  Icon, Zeichnung oder Theme-Wert. Die System-Zurück-Geste von Android führt
  wie der Pfeil-Knopf zum Ort – ohne weitere Änderung, weil der Ort unter dem
  Minispiel im Navigator-Stapel liegt und die Geste wie die Knöpfe `maybePop`
  nimmt. Die übrigen Haus-Knöpfe (Ort-Rahmen, Bank, Ankleide, Spielwelt)
  prüft AP2 (siehe oben). Tests: neu `test/ui/minispiel_zurueck_pfeil_test.dart`
  (sieben Tests: je Minispiel Pfeil statt Haus und Tipp → Ort; je Minispiel
  Zurück-Geste per `handlePopRoute()` → Ort; Geldstadt-Kopf im
  Phone-Querformat 844×390 mit Pfeil) – vor der Änderung rot
  („Actual: Symbol.haus“). Abnahme (Rolle Test):
  `test/abnahme/haus_symbol_ap1_pfeil_knopf_test.dart` (sechs Tests über den
  echten Weg bis ins Minispiel: Pfeil sichtbar, Tipp → Ort, Zurück-Geste →
  Ort). Goldens: die 14 betroffenen Bilder
  unter `test/ui/goldens/` (die drei Minispiele und die Belohnung in 1920×1200
  und 1280×800, „Münzen sortieren“ und Belohnung außerdem im Phone-Querformat
  844×390, 926×428, 736×414) mit `flutter test --update-goldens test/ui`
  bzw. `test/langsam` neu erzeugt und angesehen – nur die Glyphe im
  Zurück-Kreis hat sich geändert, keine Layout-Verschiebung; die übrigen 27
  Goldens sind byte-identisch. Die zwei Abnahmetests, die das alte Verhalten
  festgeschrieben hatten (`test/abnahme/symbole_ap46_semantik_test.dart`,
  Station „Minispiel Einkaufsladen“, und
  `test/abnahme/symbole_ap46_layout_test.dart`, Stationen „Minispiel
  Einkaufsladen“ und „… (Wechselgeld)“), sind von der Rolle Test auf die
  neue Symbol-Tabelle gestellt (`Symbol.pfeilLinks` statt `Symbol.haus`).

- **AP1 – Münze antippen und Hinweis zum Ziehen bekommen** (Issue
  „Münze nur angetippt: keine Hilfe, dass man ziehen muss“, umgesetzt in
  zwei Teilen: PR #22 und der Abschluss mit den Goldens): Tippt ein Kind
  eine ziehbare Münze nur an, zeigt und spricht
  Kosmo „Halte die Münze fest und zieh sie mit dem Finger!“
  (`KosmoTexte.zieheMuenze` in `lib/ui/widgets/companion.dart`, zeichengleich
  mit der vorhandenen Sprachdatei `assets/audio/kosmo/zieheMuenze.mp3`) –
  ohne Fehler, ohne Sound, ohne Betragsänderung; Ziehen funktioniert weiter.
  `GameDragItem` (`lib/ui/widgets/game_drag_item.dart`) hat den optionalen
  Callback `beimAntippen` und legt das ruhende Stück dann in einen
  undurchsichtigen `GestureDetector` (Tipp nur beim Abheben ohne Bewegung, ein
  Zug bleibt ein Zug). `ZiehbaresGeldstueck` (`lib/ui/widgets/coin.dart`)
  reicht den Callback durch und meldet sonst über den Kanal
  `KosmoZusatzHinweis` den Kosmo-Hinweis – damit wirken Bank, Münzen sortieren,
  Einkaufen und Sparabenteuer; die Bank setzt den Callback ausdrücklich und
  zeigt nach einer Einzahlung wieder ihre Anleitung. Nur der Companion des
  obersten Bildschirms übernimmt den Hinweis; ein neuer Hinweis des Screens
  lässt ihn weichen. Tests: `test/abnahme/muenze_antippen_hinweis_test.dart`
  (Bank und drei Minispiele: Tipp zeigt und spricht den Hinweis, Betrag
  bleibt, Ziehen wie bisher) und `test/unit/muenze_antippen_test.dart`
  (Zieh-Objekt, Standard des Geldstücks, Companion). Goldens (Abschluss des
  Pakets): alle 41 unter `test/ui/goldens/` mit
  `flutter test --update-goldens test/ui` und
  `flutter test --update-goldens test/langsam` neu erzeugt – byte-identisch
  zur bisherigen Fassung, weil der Tipp kein ruhendes Bild ändert (der
  `GestureDetector` zeichnet nichts); die Goldens der vier Münz-Spiele (Bank,
  Münzen sortieren, Einkaufen, Sparabenteuer in 1920×1200) angesehen, dazu
  die Fotos des Hinweis-Zustands, die der Abnahmetest nach
  `build/abnahme-bilder/ap1-*-muenze-angetippt.png` schreibt (Bank in
  1920×1200 und im Phone-Querformat 844×390): Hinweis vollständig in Kosmos
  Blase, Münzen und Beträge unverändert. Ein neues
  Golden für den Hinweis-Zustand gibt es bewusst nicht: Die Abnahme-Suite
  (`test/abnahme/ui2t2_ap10_goldens_test.dart`) lässt nur die bekannten
  Screen-Präfixe zu, und kein Test der Entwicklung tippt vor seinem Golden
  eine Münze an. Keine Tests mussten angepasst werden.

- **AP1 – Gewählten Planet deutlich markieren und seinen Namen unter der
  Reihe zeigen** (Issue „Planeten ohne sichtbare Namen, Auswahl kaum
  erkennbar“, umgesetzt): Der im Weltenbildschirm gewählte Planet trägt einen
  72-dp-Fortschrittsring mit 4-dp-Rahmen in `AppColors.primaerHell`
  (`lib/ui/widgets/planeten_karte.dart`; nicht gewählte Planeten bleiben beim
  64-dp-Ring ohne Rahmen, gesperrte sind nie markiert). Die Karte des
  gewählten Planeten ist 80 dp groß (Ring plus Rand), die nicht gewählten
  72 dp; die Leiste ist 88 dp hoch, die nicht gewählten Karten stehen darin
  mittig. Unter der Reihe steht in `lib/ui/screens/world/world_screen.dart`
  genau einmal der Name des gewählten Planeten (`Text` mit Key
  `planet_name`, Stil `AppText.hinweis`, zentriert, eine Zeile, Inhalt
  `WeltKatalog.welt(id).name` – zu Beginn „MünzRakete“) und zieht mit der
  Wahl mit; im Tablet-Layout 4 dp unter der Leiste, im kompakten Phone-Quer
  direkt unter der Reihe. Kompaktes Layout: Reicht die Höhe nicht (844×390
  mit Systemleisten), verkleinert der Screen die Karten über
  `PlanetenKarte.massstab` als Ganzes (Ring, Rahmen, Trefferfläche), mindestens
  bis 48 dp (`AppTouch.min`); auf 891×411 (Pixel 7 Pro) und den Tablets ist
  der Maßstab 1. Neue Werte in `lib/ui/theme.dart` (Annahme 1 der
  Spezifikation): `AppPlanet.ringGroesse` (64), `ringGroesseGewaehlt` (72),
  `rahmenBreiteGewaehlt` (4) sowie `AppKachel.minHoeheKompakt` (Mindesthöhe
  der Ortskachel im kompakten Layout, aus Theme-Werten gerechnet – ohne sie
  läuft das Fortschritts-Abzeichen der Kachel bei 844×390 mit Systemleisten
  über). Keine neuen Pakete, Icons, Zeichnungen oder Animationen. Tests: neu
  `test/unit/planeten_karte_test.dart` (vier Tests: gelegte Ringgröße 72
  bzw. 64 dp, Rahmen nur am gewählten, gesperrt nie markiert, Karte 80/72 dp,
  Maßstab mit Touch-Ziel ≥ 48 dp – der Maßstabs-Test war vor der Korrektur
  rot, weil der Rahmen nicht mitschrumpfte) und die Gruppe „Gewählter Planet
  deutlich markiert, sein Name unter der Reihe“ in
  `test/ui/welt_screen_ui_test.dart` (fünf Tests: Name genau einmal mit
  „MünzRakete“ und Stil `AppText.hinweis` unter der Reihe auf 1280×800 und
  891×411 je mit Systemleisten; Karten, Name, Orte, Kopf-Knöpfe und Blase
  überlappen nicht, jedes Element treffbar ≥ 48 dp, kein Overflow; nach Wahl
  des freien Wunschmonds dessen Name aus dem `WeltKatalog` und die Markierung
  gewechselt). `test/ui/helpers/ui_checks.dart`: `globaleBox` rechnet die
  Ecken einer Karte durch den Render-Baum (die kompakte Reihe wird als Ganzes
  transformiert). Goldens `welt_quer_1280x800` und `welt_quer_1920x1200`
  unter `test/ui/goldens/` neu erzeugt (byte-identisch beim zweiten Lauf)
  und angesehen: gewählter Planet größer mit hellem Rahmen, Name einmal
  unter der Reihe, nichts überlappt. Drei Abnahmetests schrieben das alte
  Verhalten fest und sind der Rolle Test als überholt gemeldet:
  `ap1_start_und_navigation_test.dart` und `fehlerberichte_test.dart`
  (`find.text('MünzRakete') → findsNothing` in der Spielwelt – der Name des
  ersten Planeten heißt jetzt dort sichtbar MünzRakete) sowie
  `orte_test.dart` (30-%-Grafikanteil und 12–24 dp zwischen Planetenkarte
  und Raster – durch die Name-Zeile werden die Kacheln auf 1280×800 mit
  Systemleisten rund 22 dp niedriger, der Abstand zur Karte ist 34 dp).
  Prüfungen: `flutter analyze` ohne Befund; `flutter test --exclude-tags
  langsam` bis auf diese vier Tests grün (Unit 566, UI 301, Abnahme 552
  Tests); ohne die drei Dateien und die Strukturprüfung ist der Lauf grün
  (Abnahme 488 Tests). Die Strukturprüfung `struktur_test.dart` steht als
  Kollateral in der Liste: Sie verlangt per `existsSync()`, dass
  `orte_test.dart` und `fehlerberichte_test.dart` im Baum liegen (AK6–AK8,
  AK21–AK23), und wird ohne sie rot – sie bleibt unverändert gültig, wenn
  die Rolle Test die drei Dateien anpasst. `flutter test --tags langsam`
  (43 Tests) grün.
- **AP1 – Minispiel-Karte ohne Schwierigkeits-Sterne** (Issue „Minispiel-
  Karten: Schwierigkeits-Sterne sehen wie verdiente Sterne aus“, umgesetzt):
  Die Auswahl-Karte eines Minispiels (`lib/ui/widgets/minigame_karte.dart`)
  zeigt die Schwierigkeit nicht mehr als 1–3 Sterne: `_sterne()` samt Aufruf
  und der Abstand davor sind entfallen, die Karte zeigt nur noch Vorschaubild,
  Name und Play-Symbol, bleibt 96 dp hoch (kompakt 56 dp) und der Name steht
  mittig – kein Leerraum an der freigewordenen Stelle. Sterne auf und um eine
  Karte bedeuten damit nur noch erreichte Sterne (3 von 3 am geschafften Ort);
  die Karte widerspricht der Fortschrittsanzeige des Orts nicht mehr. Der
  Semantik-Text der Karte heißt jetzt „Minispiel <Name> starten“ (vorher mit
  dem Zusatz „Schwierigkeit x von 3 Sternen“). Das Modell ist unverändert:
  `Minigame.schwierigkeit` bleibt (Standard 1; Sparabenteuer 1, Münzen
  sortieren 2, Einkaufen 3). Geändert wurde nur diese Stelle – keine neuen
  Pakete, Icons, Zeichnungen oder Werte. Tests: neu
  `test/unit/minigame_karte_test.dart` (neun Tests: keine `SymbolBild`-Sterne
  auf der Karte, regulär und kompakt, für alle drei Minispiele; Höhe und
  mittiger Name; Semantik-Label; `schwierigkeit` aus Registry, Standard und
  eigener Angabe unverändert – vor der Änderung rot, danach grün). Goldens neu
  erzeugt und angesehen: `minispiel_auswahl_quer_{1920x1200,1280x800}`,
  `bank_quer_{1920x1200,1280x800}` und `bank_feier_quer_{1920x1200,1280x800}`
  unter `test/ui/goldens/`. In `test/ui/bank_ui_test.dart` ist nur der
  Kommentar zum Sparziel-Golden angepasst (der „vierte Stern“ der
  Minispiel-Karte existiert nicht mehr). Die Abnahmetests
  `test/abnahme/symbole_ap46_semantik_test.dart` (altes Label, drei Sterne auf
  der Karte) und `test/abnahme/symbole_ap46_layout_test.dart` (drei Sterne auf
  dem Ort Einkaufsladen) schrieben das alte Verhalten fest und sind der Rolle
  Test als überholt gemeldet.
- **AP2 – Töne und Sprachausgabe ausschalten und speichern** (Issue
  „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“,
  umgesetzt; Pull Request #17): In der Eltern-Seite hinter der Sperre
  schalten zwei Flutter-`Switch` „Töne“ (Key `eltern_schalter_toene`) und
  „Sprachausgabe“ (Key `eltern_schalter_sprache`) die Soundeffekte und Kosmos
  Stimme aus; jeder Tipp wirkt sofort und speichert
  (`GameState.setSoundAn`/`setSpracheAn` – Feld setzen, Zuhörer benachrichtigen,
  sichern, wie `levelAufstiegGefeiert`), es gibt keinen Speichern-Knopf. Beim
  Ausschalten der Sprache ruft die Seite `stop()` auf, damit eine laufende
  Ausgabe endet; der Klick nach dem Umschalten ist nur beim Einschalten zu
  hören (der Wrapper liest den Wert je Aufruf). Spielstand
  (`lib/core/state/game_state.dart`): neue Felder `bool soundAn` und
  `bool spracheAn`, Standard `true`, in `toJson`/`fromJson` – gelesen über
  `alsBool(json, 'soundAn', standard: true)` statt wörtlich
  `as bool? ?? true`: für ein fehlendes Feld gleiche Semantik (Altstand lädt
  mit „an“), ein Feld mit falschem Typ reißt das Laden nicht ab (Konvention
  „ausJson wirft nie“). Neu `lib/core/services/schaltbar.dart`:
  `SchaltbarerSoundService(inner, an:)` und `SchaltbarerSpeechService(inner,
  an:)` implementieren die Schnittstelle des umhüllten Dienstes; bei
  `an() == false` tun `play`/`speak` nichts, `stop` wird immer
  weitergeleitet, `verfuegbar` meldet der innere Dienst. Eingehängt in
  `lib/app.dart`: Die App gibt die Dienste nirgends direkt weiter, sondern
  die Wrapper (`an: () => spielstand.soundAn` bzw. `.spracheAn`, ohne
  geladenen Stand „an“) – im ServiceScope, in allen Routen und in der
  Altersabfrage; `didUpdateWidget` umhüllt einen neu injizierten Dienst neu.
  Keine Aufrufstelle im Widget-Baum wurde geändert, der Ton-Schalter gilt
  damit für jeden Effekt der App (auch die Tasten der Sperre); die
  Pflichtabfrage des Alters beim ersten Start ist unverändert. Gestaltung
  (Nachbesserung nach dem Review): Die aktive Bahn der Schalter trägt das
  rote Akzent-Token `AppColors.aktionText` (dieselbe Farbe wie die Zahl des
  gewählten Alters im Picker und die Schrift der Haupt-Buttons), der Daumen
  `AppColors.text` (weiß, Kontrast auf der roten Bahn rund 4,4:1);
  ausgeschaltet Bahn `AppColors.bahn`, Daumen `AppColors.textGedaempft` –
  vorher war die Bahn `AppColors.primaer` (Indigo) und widersprach dem
  Entwurf („Aktivfarbe aus dem Akzent-Token“). Layout: Ab
  `ElternScreen.hoeheKomfortabel` (Tablets) stehen die beiden Schalterzeilen
  untereinander (56 dp); im flachen Phone-Querformat des Owners (Pixel 7 Pro,
  844×390 dp) nebeneinander (48 dp, Abstände 8/12 dp), damit die Karte ohne
  Scrollen im Bild bleibt. Keine neuen Pakete, keine Material-Icons, nichts
  im Code gezeichnet, Werte nur aus `lib/ui/theme.dart`. Goldens neu erzeugt
  und gesichtet: `eltern_quer_{1920x1200,1280x800}`. Tests:
  `test/unit/kern_modell_test.dart` – Gruppen „AP2 –
  soundAn und spracheAn im Spielstand (AK8)“ (Roundtrip true/false, Altstand
  ohne die Felder lädt mit true), „AP2 – SchaltbarerSoundService und
  SchaltbarerSpeechService (AK7)“ (mit den Fakes: bei aus bleibt die Liste
  nach `play`/`speak` leer, `stop` ruft den Fake auf, bei an wird
  weitergeleitet) und „AP2 – Über den Eltern-Bereich geschaltete Töne und
  Sprache wirken in der App“ (Nutzerfluss über Knopf, Sperre und Schalter);
  `test/unit/widgets_test.dart` – Gruppe „Eltern-Seite: Schalter und
  Alters-Picker speichern sofort (AK4, AP2: AK6)“. Abnahme (Rolle Test):
  `test/abnahme/eltern_ap2_test.dart` – AK6–AK8 auf der echten App mit
  Datei-Persistenz und echten Neustarts sowie das Layout im Phone-Querformat
  (4 Tests). `test/ui/welt_screen_ui_test.dart` (Planeten-Leiste, vier
  Tests) liest den Sprach-Fake seitdem über `.inner` des Wrappers statt per
  Cast aus dem ServiceScope. Hinweis zu AK7: Die Sound-Schnittstelle hat kein
  `stop` – für „Töne aus“ ist `play` stumm; für die Sprache bleibt `stop`
  wirksam. Nachtrag aus dem zweiten Lauf („Rest“ des Pakets): Alles lag
  schon mit #17 in main; geprüft mit `eltern_ap{1,2}_test.dart`, den
  AP2-Gruppen in `kern_modell_test.dart`/`widgets_test.dart` und den
  Goldens für Sperre und Eltern-Seite – nur der Kommentar zu `soundAn` wurde
  an die Schnittstelle angeglichen (die Sound-Schnittstelle hat kein `stop`).
  Prüfungen (AK9): `flutter analyze` ohne Befund;
  `flutter test --exclude-tags langsam`: 1430 Tests grün, 1 übersprungen
  (6:27 min); `flutter test --tags langsam`: 43 Tests grün.
- **AP1 – Eltern-Bereich mit Sperre öffnen und Alter ändern** (Issue
  „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“,
  umgesetzt): In der Spielwelt ersetzt der runde Knopf „Für Eltern“ (Key
  `eltern_knopf`, `Symbol.schloss`, 48 dp, Semantik-Label „Für Eltern“) den
  bisherigen Alters-Knopf `kosmo_knopf` – das Alter lässt sich von der
  Spielwelt aus nicht mehr ändern, der frühere Charakterbogen ist aus der App
  nicht mehr erreichbar (die Widgets bleiben unverändert im Repo). Der Knopf
  öffnet die Erwachsenen-Sperre (`lib/ui/screens/eltern/sperre_screen.dart`):
  Rechenaufgabe a × b mit beiden Faktoren zufällig aus 12–19 und verschieden
  (`zieheAufgabe(Random)`, Zufall injizierbar), Ziffernfeld 3×4 mit 1–9,
  „Löschen“, 0, „OK“ als reine Texttasten (`ziffernfeld.dart`); keine
  Sprachausgabe, Tastentipps spielen den Klick-Sound. Eine falsche Lösung
  öffnet nichts (neue Aufgabe, Hinweis „Das stimmt nicht. Noch 2 Versuche.“),
  nach drei Fehlern schließt die Sperre; die richtige Lösung ersetzt sie durch
  die Eltern-Seite (`eltern_screen.dart`, Titel „Für Eltern“) mit dem
  Alters-Picker (6–10 wie die Pflichtabfrage, gespeichertes Alter
  hervorgehoben); jeder Tipp speichert sofort (`alterSetzen`), „Zurück“ kehrt
  zur Spielwelt zurück. Die Schalter „Töne“/„Sprachausgabe“ kommen mit AP2.
  Routen `/elternsperre` und `/elternbereich` in `lib/ui/routes.dart`. Neues
  Theme-Token `AppText.sperreZahl` (72 sp). Keine neuen Pakete, keine
  Material-Icons, nichts im Code gezeichnet. Goldens neu erzeugt und
  gesichtet: `welt_quer_*`, `sperre_quer_{1920x1200,1280x800}`,
  `eltern_quer_{1920x1200,1280x800}`. Tests: Gruppe „Knopf „Für Eltern“ oben
  rechts“ und Gruppe „Sperre/Eltern-Seite“ in `test/unit/widgets_test.dart`
  (Aufgabenziehung über 200 Seeds und 10 000 Ziehungen, Ziffernfeld-Regeln,
  drei Fehler schließen, richtige Lösung öffnet die Eltern-Seite, kein Vorlesen,
  Phone-Querformat 844×390 ohne Overflow), Nutzerfluss über die echte App in
  `test/unit/kern_modell_test.dart` („AP3 – Alter später ändern“). Nachbesserung
  nach dem Testbericht zu #16: Auf 844×390 dp mit Tablet-Systemleisten (32/48
  dp, nur 310 dp Safe Area) überlief das Ziffernfeld um 2 px – die Sperre
  schrumpft nun bei knapper Höhe (`SperreScreen.hoeheKomfortabel`, 312 dp)
  Außenpadding und Abstand zur Kopfzeile von 16 auf 8 dp, und `Ziffernfeld.layout`
  (Zellgröße und Lücke aus einer Rechnung) lässt als letzte Reserve die Lücke
  schrumpfen, sodass das Feld nie überläuft; Goldens unverändert (Tablets und
  Projekt-Phone-Quer bleiben beim Normalmaß). Prüfungen:
  `flutter analyze` ohne Befund; `flutter test --exclude-tags langsam`: 1380
  Tests grün, 35 rot allein in den überholten Abnahmetests früherer Pakete
  (ohne diese Dateien ist der Lauf grün, 1303 Tests); `flutter test --tags
  langsam` (43 Tests) grün. Die roten Abnahmetests schrieben den alten
  Alters-Knopf `kosmo_knopf` bzw. den Weg über den Charakterbogen fest – als
  überholt gemeldet (`abnahme_veraltet`) und in #16 von der Rolle Test
  aufgelöst (angepasst, eine Datei zu dem alten Knopf gelöscht):
  `alters_dialog_ap1_querformat`, `alters_dialog_schliessbar_ap1`,
  `bilder_ap9_anzeigegroesse`, `feier_ap1_querformat`,
  `ui2t2_ap4_level_feier`, `ui_ap5_belohnungen_golden`,
  `welten_ap3_alter_aendern`, `welten_ap4_fortschritt_je_ort` und `orte_test`
  (dort nur die zwei Golden-Ablauf-Tests in `_goldenAblaufPruefen`; die
  Datei bleibt als Orte-Regressionssuite bestehen, umgestellt auf
  `eltern_knopf`), dazu `ui2t2_ap10_goldens_test.dart` (Whitelist
  `_geaenderteScreens` kennt inzwischen die Präfixe `sperre_`/`eltern_`) und
  `struktur_test.dart` (Kollateral über `orte_test.dart`; die Prüfung selbst
  blieb unverändert). Seit #16 laufen alle Abnahmetest-Dateien grün.
- **AP2 – Knopf oben rechts zeigt Alter als Zahl statt Rakete** (Issue
  „Alters-Dialog: ohne Auswahl nicht schließbar“, umgesetzt): Der Knopf oben
  rechts in der Spielwelt-Kopfzeile (`lib/ui/screens/world/world_screen.dart`,
  privater `_AlterKnopf`) behält Key `kosmo_knopf`, Position (12 dp rechts vom
  Garderoben-Knopf, 16 dp zum Rand; 8 dp im kompakten Phone-Querformat) und
  Tipp (öffnet den Charakterbogen), zeigt aber statt Kosmos Gesicht das
  gespeicherte Alter als Zahl – Durchmesser genau `AppTouch.min` (48 dp),
  Kreisfläche und Rand wie der `BackCircleButton` daneben (`AppColors.karte`,
  `AppColors.glassRand`), die Zahl in `AppText.karte` zentriert in einer
  `FittedBox(scaleDown)` („10“ passt unverkürzt, nichts wird beschnitten), für
  Screenreader ein Knopf mit Label „Dein Alter ändern“; ohne gespeichertes
  Alter (Altstand) steht der Strich „–“ wie im Kopf des Bogens. Die Zahl
  folgt dem Spielstand sofort (nach „Los geht's!“ im Bogen steht das neue
  Alter im Knopf, ohne Neustart). `lib/ui/widgets/kosmo_knopf.dart` ist seit
  dem nicht mehr eingebaut (unverändert im Repo, nicht unter den im Issue
  genannten Dateien). Keine neuen Pakete, keine Material-Icons, keine neue
  Grafik, Werte aus `lib/ui/theme.dart`. Goldens neu erzeugt und gesichtet:
  `welt_quer_{1920x1200,1280x800}`, `charakterbogen_quer_{1920x1200,1280x800,
  2576x1189}`, `levelup_feier_quer_{1920x1200,1280x800,2576x1189}` (die
  Spielwelt hinter dem Abdunkler). Tests: Gruppe „Knopf oben rechts zeigt das
  Alter als Zahl“ in `test/unit/widgets_test.dart` (neu: Key, rund, ≥ 48 dp,
  Kreisform, Zahl 6 und 10 in `AppText.karte` vollständig im Kreis, kein Bild
  und kein Symbol mehr im Knopf – auf 1280×800, 1920×1200 und im kompakten
  844×390; Tipp öffnet den Bogen und nach der Änderung steht das neue Alter
  im Knopf; Altstand ohne Alter zeigt „–“); gegen den Stand vorher rot
  („Found 0 widgets with type Text“ im Knopf). Abnahmetests zu diesem Paket
  legt die Rolle Test an.
- **AP1 – Charakterbogen-Dialog schließbar machen, Pflichtabfrage bleibt**
  (Issue „Alters-Dialog: ohne Auswahl nicht schließbar“, umgesetzt):
  `AltersDialog` (`lib/ui/widgets/alters_dialog.dart`) hat den Parameter
  `abbrechbar` (Standard `false`): `PopScope(canPop: abbrechbar)`, und nur
  bei `abbrechbar: true` oben in der Karte ein `BackCircleButton` mit
  `Symbol.pfeilLinks` (Key `alter_schliessen`, Label „Schließen“), der den
  Dialog per `Navigator.pop` ohne Ergebnis beendet. `zeigeCharakterbogen`
  (`lib/ui/widgets/charakterbogen.dart`) öffnet den Bogen mit
  `barrierDismissible: true` und `abbrechbar: true` – Schließen-Knopf,
  Zurück-Geste und Tipp neben die Karte schließen ihn, das Alter bleibt
  unverändert. Die Pflichtabfrage ohne gespeichertes Alter
  (`start_screen.dart`, `alters_abfrage_screen.dart`) ist unverändert: kein
  Schließen-Knopf, kein Wegklicken; ihre Goldens (`alters_dialog_quer_*`)
  sind pixelgleich. Bei knapper Höhe (Phone im Querformat) steht der
  Schließen-Knopf wie der Kopf in der kompakten Reihe neben Kosmo, damit die
  Karte nicht über das Bild läuft; auf den Tablets ist es eine eigene Zeile
  oben links. Keine neuen Pakete, keine Material-Icons, Werte aus
  `lib/ui/theme.dart`. Goldens `charakterbogen_quer_{1920x1200,1280x800,
  2576x1189}.png` neu erzeugt und gesichtet. Tests: Gruppe „Charakterbogen
  schließbar“ in `test/unit/widgets_test.dart` (neu: Schließen per Knopf,
  per `handlePopRoute`, per Rand-Tipp – Alter in Stand und Datei unverändert;
  Pflichtabfrage ohne `alter_schliessen`, Zurück und Rand-Tipp wirkungslos;
  Schließen-Knopf in der Karte, über dem Kopf, ≥ 48 dp, ohne Überlappung);
  die bestehenden Charakterbogen-Layout-Tests prüfen den Knopf mit
  (interaktiv, in der Karte, Überlappung auch in der kompakten Reihe);
  `test/unit/kern_modell_test.dart` erwartet jetzt das Schließen per
  Rand-Tipp. Der Abnahmetest `test/abnahme/welten_ap3_alter_aendern_test.dart`
  schreibt noch das alte Verhalten fest („Antippen neben der Karte schließt
  den Bogen nicht“, „Die Zurück-Taste schließt den Bogen nicht“) und ist
  damit überholt – gemeldet an die Rolle Test. AP2 (Knopf oben rechts zeigt
  das Alter als Zahl statt der Rakete) ist der Eintrag darüber.
- **AP1 – Startbildschirm kompakt: Begrüßung, Rakete und Knopf ohne
  Überlappung** (Issue „Startbildschirm: ‚Los geht's!‘ verdeckt die
  Begrüßung“, umgesetzt): `lib/ui/screens/start_screen.dart` baut die
  Begrüßung mit vorhandenem Spielstand im kompakten Phone-Querformat
  (verfügbare Höhe unter 480 dp, derselbe Breakpoint wie das Gerüst der
  Spiel-Screens) mit kleinerer Rakete (96 statt 180 dp), kleinerer Kopf-Rakete
  (48 statt 74 dp) und 8 statt 24 dp Abstand; die Column aus Rakete und
  Begrüßung sitzt in `FittedBox(fit: BoxFit.scaleDown)` mit
  `MainAxisSize.min`, der Startknopf bleibt außerhalb (seine Trefferfläche
  skaliert nie mit). Auf dem Pixel 7 Pro (891×411 dp, je 24 dp Status- und
  Gestenleiste) lief die Begrüßungs-Column vorher 39 dp über den Knopf
  („RenderFlex overflowed by 39 pixels“, der Satz lag unter „Los geht's!“);
  jetzt steht alles getrennt im Bild. Tablets (1280×800, 1920×1200) bleiben
  pixelgleich: Rakete 180, Abstand 24, Kopf-Rakete 74, die bestehenden
  Goldens (`start_begruessung_*`, `start_erstellung_*`) bestehen ohne
  Neu-Erzeugung. Eine Abweichung vom Issue in einem Punkt: Der Start-Screen
  hängt nicht im `SpielGerüst`, deshalb sieht `SpielGeruest.istKompakt`
  seinen Scope nie – die Kompaktentscheidung kommt aus
  `istSpielGeruestKompaktAuf(context)` (dieselbe Schwelle 480 dp, wie
  `world_screen.dart` und die Level-Feier sie nutzen). Keine neuen Pakete,
  keine Material-Icons, Werte aus `lib/ui/theme.dart` (`AppSpacing.s8` war
  vorhanden). Tests: `test/abnahme/start_screen_kompakt_test.dart` (neu, laut
  Issue von Entwicklung angelegt: 891×411 mit 24/24-dp-Leisten – Rechtecke von
  Begrüßung, großer Rakete und `start_button` paarweise ohne Überlappung und
  im Bild, Rakete ≤ 96 dp, kein Overflow, „Los geht's!“ startet in die
  Spielwelt; gegen den Stand vorher rot – „RenderFlex overflowed by 39
  pixels“ – jetzt grün; dazu die Gegenprobe Tablet 1280×800 mit Rakete
  180 dp). Offen: Der Zweig mit Charaktererstellung hat laut Issue denselben
  Platzmangel im Handy-Querformat, ist aber ausdrücklich außerhalb des
  Umfangs (nur die Kopf-Rakete teilt sich die kompakte Größe).
- **AP3 und AP4 – Neue Charakter-Bilder** (Issue „Neue Bilder übernehmen
  (App-Symbol, Münzen, Charakter)“, umgesetzt): Die 61 Ebenen unter
  `assets/images/charakter/` sind byte-identisch aus den freigegebenen Vorlagen
  übernommen; Dateinamen, Maße (600×840 px) und der Code von `character_view.dart` sind
  unverändert. Der Vorlagenordner ist entfernt, die Prüfsummen stehen im Test.
  Neu: `test/unit/charakter_ebenen_test.dart` (alle Ebenen gültig und
  unverändert; alle 2.592 Kombinationen aus Frisur, Kopfform, Haarfarbe, Anzug
  und Zubehör stapeln vorhandene Ebenen deckungsgleich, das Gesicht über den
  vorderen Haaren). 26 Goldens mit Figur, Münzen oder Scheinen sind neu erzeugt.
- **Level-Aufstieg mit altem Spielstand** (Blocker #106, AP2):
  `test/abnahme/feier_level_alter_spielstand_test.dart` lädt einen Spielstand
  der Version 0.2.0 mit offener Feier, beendet sie per „Weiter!“ oder Tipp,
  startet neu und spielt weiter (Phone und Tablet).
- **Abnahmetests an die Schwierigkeit nach Alter angepasst** (AP7 der sechs
  neuen Welten): Die Tests für Laden, Geldstadt, Bank und Speichern rechnen mit
  den Werten der jeweiligen Altersstufe; wo ein Test alle Waren oder viele
  Geldstücke braucht, spielt ein Kind mit zehn Jahren.

- **Spielgeld-Scheine, Prüfungen und Factory-Arbeit auf GitHubs Runnern**
  (28.12.2026, Vorbereitung auf ein öffentliches Repo): Die Scheine zu 5, 10
  und 20 € sind eigene Fantasie-Entwürfe mit dem Aufdruck „SPIELGELD“ statt
  Nachbildungen echter Euro-Scheine, denn für deren Abbildung gelten Regeln
  der EZB (`docs/design/quellen/geld.py` ersetzt `schein3.py`). Dateinamen,
  Pixelmaße und Werte sind unverändert, die Münzen auch; die acht Entwürfe
  mit Scheinen zeigen das neue Geld. `.github/workflows/ci.yml` prüft jeden
  Pull Request und `main` (Analyse, Release-Bau ohne Schlüssel, alle Tests),
  `.github/workflows/factory-work.yml` führt Entwicklung, Test und Bau der
  Software Factory hier statt auf dem NAS aus (Einrichtung: `SETUP.md` im Repo
  software-factory); beide sind erst aktiv, wenn dieses Repo öffentlich ist.
  Der Workflow `kosmo-stimme` lief auf dem NAS und ist entfernt; das Werkzeug
  `tool/kosmo_stimme/erzeuge.py` startet man bei Bedarf von Hand.
- **AP2 – Signierte APK ausliefern und Updates ohne Datenverlust
  ermöglichen** (Issue „Release-Signing aus Secret: Factory signiert statt
  Debug-Schlüssel des Runners“, umgesetzt – Projektseite ohne Code,
  Auslieferung durch die Factory): Die Signatur der ausgelieferten APK kommt
  ohne Projektcode – das Repo bleibt schlüsselfrei (AP1), `lib/`, Tests,
  Gradle-Dateien, Ressourcen und Abhängigkeiten sind unverändert, es gibt
  keine neuen Tests (AK6–AK8 sind manuell geprüft). Das Projekt liefert die
  unsignierte `build/app/outputs/flutter-apk/app-release.apk`; die Signierung
  mit `SIGNIER_SCHLUESSEL`, `SIGNIER_PASSWORT` und `SIGNIER_ALIAS` aus dem
  Environment `muenzrakete`, der Eintrag des SHA-256-Fingerabdrucks in die
  Registry (sobald der Owner ihn nennt) und der Release-Hinweis zur
  einmaligen Neuinstallation auf dem Tablet (Signaturwechsel, lokale
  Spielstände werden dabei gelöscht; danach Updates über die bestehende App
  ohne Datenverlust) sind Schritte der Auslieferung durch die Factory
  (Registry `deploy.signieren`), nicht des Projekts. Der Abschnitt
  „Deployment“ beschreibt jetzt, wie die Signatur der ausgelieferten APK
  geprüft wird (`apksigner verify --print-certs`, Abgleich des
  SHA-256-Fingerabdrucks).
- **AP2 – Mit festhängendem Spielstand nach dem Update weiterspielen**
  (Blocker „Beim Level-Aufstieg liegt ‚Weiter!‘ außerhalb des Bildes“,
  umgesetzt): Prüfung positiv – am Produktivcode war nichts zu ändern. Das
  Format des ausstehenden Aufstiegs (`levelAufstiegAusstehend`, Spielstand-
  Version 3) ist seit 0.2.0 unverändert; die App liest den Stand ohne
  Migration (`GameState.laden`), startet direkt in der Spielwelt mit der
  Feier und verbraucht den Aufstieg über „Weiter!“ oder den Tipp
  (`levelAufstiegGefeiert`, sofort gespeichert). Damit kommt der Stand, in
  dem das Kind auf dem Pixel 7 Pro festhing, nach dem Update von selbst
  weiter: Feier vollständig, beendbar, nach Neustart nicht wieder da. Neu
  die Fixtur `test/helfer/spielstand_0_2_0.dart`: der Spielstand 0.2.0 als
  JSON-Text, wie die Datei auf dem Gerät lag (Fall aus dem Issue: 830 XP →
  „Level 9!“, Alter 6, alle drei Orte der ersten Welt geschafft, Aufstieg
  ungefeiert), dekodiert wie von `DateiPersistenz` gelesen (`spielstand020()`).
  Tests: Gruppe „AP2 – Spielstand im Format 0.2.0 mit ausstehendem Aufstieg
  (AK5)“ in `test/unit/kern_modell_test.dart` (Lesen ohne Schreibvorgang,
  Aufstieg/Level/XP/Sterne/Geld/Outfit/Fortschritt/Alter kommen an, Start
  direkt in der Spielwelt; Variante Version 2 ohne `weltenUngefeiert`;
  „Weiter!“ speichert `levelAufstiegAusstehend: false`, Neustart lädt ohne
  Feier) und Gruppe „AP2 – Level-Feier mit einem Spielstand im Format 0.2.0“
  in `test/ui/levelup_feier_ui_test.dart` (echte App mit dem Stand 0.2.0 aus
  der Persistenz, 891×411 mit 24/24-dp-Leisten und 1280×800 mit 32/48-dp-
  Leisten: Karte, „Level 9!“, „Du bist größer geworden!“, „Weiter!“ und
  Rakete vollständig in der Safe Area; „Weiter!“ bzw. ein Tipp neben der
  Karte schließen die Feier; Aufstieg gespeichert, Neustart ohne Feier, Ort
  und Minispiel öffnen). Keine neuen Abhängigkeiten. Offen: der
  Abnahmetest zu AK5 (Rolle Test – die Fixtur liegt bereit).
- **AP1 – Level-Aufstieg auf kleinem Bildschirm feiern und weiterspielen**
  (Blocker „Beim Level-Aufstieg liegt ‚Weiter!‘ außerhalb des Bildes“,
  umgesetzt): `lib/ui/widgets/levelup_feier.dart` baut die Feier im kompakten
  Phone-Querformat (verfügbare Höhe unter 480 dp, dieselbe Schwelle wie das
  Gerüst des Screens) wie die Welt-Feier: SafeArea > Center >
  `FittedBox(scaleDown)` > 16 dp Rand > die Karte allein – über der Karte
  bleiben 65 dp (halbe Rakete plus Korridor) frei, das separate Kosmo-Bild
  (`levelup_kosmo`, die „zweite Rakete“ aus dem Issue) entfällt. Bei
  891×411 dp (Pixel 7 Pro, je 24 dp Status- und Gestenleiste) lag „Weiter!“
  vorher bei y 463–511, also 52 dp unter dem Bildrand; jetzt steht die Karte
  skaliert (Faktor 0,85) komplett im Bild. Ein Tipp überall auf der Feier
  schließt sie wie „Weiter!“ (`GestureDetector`, `HitTestBehavior.opaque`;
  `beimWeiter` genau einmal, mit Klick) – auch auf dem Tablet. Nachbessern
  nach dem Merge von `main` (roter Abnahmetest „AK16 Level-Feier ohne
  Overflow, Systemleisten frei“): Das `GestureDetector` liegt jetzt in der
  `SafeArea` – der Abdunkler füllt weiter das ganze Bild, die Trefferfläche
  lässt die Systemleisten frei; die Platzierung des Tablet-Layouts rechnet
  dafür in Safe-Area-Koordinaten (`kopfzeileUnten` minus oberes Inset,
  `untenInset` 0) und ist damit identisch. Das Tablet-Layout
  (`CustomSingleChildLayout` nach `FeierLayout`) und `feier_layout.dart`
  sind sonst unverändert; die Goldens der Feier (1280×800,
  1920×1200, 2576×1189) sind damit pixelgleich, nichts neu erzeugen. Eine
  Abweichung vom Issue in einem Punkt: `SpielGeruest.istKompakt(context)`
  sieht den Scope des Gerüsts nicht, weil die Feier als Overlay oberhalb davon
  hängt – deshalb dieselbe Schwelle über `istSpielGeruestKompaktAuf(context)`
  (wie `world_screen.dart` sie für die Kopfzeile nutzt). Tests:
  `test/abnahme/feier_level_kompakt_test.dart` (neu, laut Issue von
  Entwicklung angelegt: 891×411, 667×375 und 1280×800; Rechtecke im Bild,
  kein Kosmo, genau eine Rakete, Tipp auf „Weiter!“ und neben der Karte, in
  der echten App inklusive Neustart; gegen den Stand vorher rot – „Weiter!“
  bei 463–511 – jetzt grün) und die Gruppe „Level-Feier im kompakten
  Phone-Querformat“ in `test/ui/levelup_feier_ui_test.dart`. Keine neuen
  Abhängigkeiten. AP2 (Spielstand im Format 0.2.0 mit ausstehendem Aufstieg
  nach dem Update) ist umgesetzt – siehe den Eintrag oben.
- **AP8 – Laufzeiten und Entrümpelung dokumentieren** (Issue „Testsuite
  verschlanken“, umgesetzt): Beide Testläufe auf dem Runner gemessen und im
  neuen README-Abschnitt „Laufzeiten der Testsuite“ dokumentiert – am
  17.12.2026 auf dem Stand nach dem Merge von `main` (68 Testdateien, 1131
  Tests bestanden, 1 übersprungen; unter Last, der normale Lauf als Summe von
  fünf Teilläufen mit demselben Tag-Filter): `flutter test --exclude-tags
  langsam` läuft in 22:06 min (Ziel < 30 min) und `flutter test --tags langsam`
  in 03:00 min (41 Tests bestanden, 2 Testdateien unter `test/langsam/`; Ziel
  < 40 min); die frühere Messung vom 12.12.2026 vor dem Merge (12:28 min und
  02:10 min) steht im selben Abschnitt zum Vergleich.
  `test/REGRESSION.md` auf den Endstand aller sechs Bereiche (AP2–AP7)
  abgeglichen: 33 entfernte Abnahmetest-Dateien (268 frühere Tests am Stand
  vor AP2 – 47 Orte + 103 Minispiele + 35 Bank + 25 Garderobe + 22 Speichern +
  36 Fehlerberichte – auf 113 Regressionstests in sechs Suiten verdichtet:
  17 + 34 + 23 + 13 + 12 + 14) sind mit 131 Tabellenzeilen
  vollständig ihren verbleibenden Tests zugeordnet; alle Unit-Test-Dateien
  (`test/unit/` mit sieben Dateien und `test/fehlerberichte_test.dart`) bleiben
  unverändert vollständig und keine Unit-Test-Datei steht in
  `test/REGRESSION.md` als entfernt. Die letzte Übergabe-Vorlage
  `docs/testsuite/fehlerberichte_test.dart.txt` (samt leerem Ordner
  `docs/testsuite/`) ist entfernt; die Rolle Test hat AK24 und AK27 in
  `test/abnahme/struktur_test.dart` ergänzt (jetzt 35 Strukturtests), und
  Spezifikation hat AK28 auf die beiden regulären Prüfschritte
  (`flutter analyze`, `flutter test --exclude-tags langsam`) umgestellt.
  Befehls-Tabelle, Projektstruktur (inkl. `test/abnahme/struktur_test.dart`)
  und AP7-Eintrag in der README stehen auf dem Endstand. Keine Änderung an
  Produktivcode, UI oder Unit-Tests. Nachtrag 17.12.2026 (Merge von `main`
  am 16.12.2026; die Konflikte in dieser README sind aufgelöst, beide Seiten
  bleiben erhalten): Mit den Issues #84–#94 umfasst der normale Lauf 68
  Testdateien und der langsame Lauf 41 Tests; beide Läufe sind auf dem
  gemergten Stand grün und für diesen Stand neu gemessen (siehe Abschnitt
  „Laufzeiten der Testsuite“).
  Nachtrag 26.12.2026 (Merge von `main` mit den Pull Requests #95
  (Build-Reparatur), #71 und #97 (Welten AP5/AP6), #99–#104 (Töne), #118
  (Kosmo-Stimme) und #96 (App-Symbol); der einzige Konflikt war wieder diese
  Änderungsliste, beide Seiten bleiben erhalten, dieser Eintrag oben): `lib/`
  ist gegenüber `main` unverändert, der Unterschied des Branches sind nur
  diese README, `test/REGRESSION.md`, `test/abnahme/struktur_test.dart` und
  die entfernte Vorlage. Auf diesem Stand umfasst der normale Lauf 81
  Testdateien (56 Abnahme-, 15 UI- und 9 Unit-Dateien sowie
  `test/fehlerberichte_test.dart`), der langsame Lauf weiterhin zwei Dateien
  unter `test/langsam/`; eine Messung dieses Stands steht noch aus (siehe
  Abschnitt „Laufzeiten der Testsuite“).
  Nachtrag 28.12.2026 (Merge von `main` mit den Pull Requests #105
  (Release-Build ohne Debug-Signierung) und #120 (App-Symbol); der einzige
  Konflikt war erneut diese Änderungsliste, beide Seiten bleiben erhalten,
  dieser Eintrag oben): Der Branch unterscheidet sich von `main` weiterhin nur
  in dieser README, `test/REGRESSION.md`, `test/abnahme/struktur_test.dart`,
  der Zeitlimit-Erhöhung der Rolle Test in
  `test/abnahme/welten_ap4_fortschritt_je_ort_test.dart` und der entfernten
  Vorlage; `lib/` ist gegenüber `main` unverändert. Der normale Lauf umfasst
  jetzt 85 Testdateien (57 Abnahme-, 16 UI- und 11 Unit-Dateien sowie
  `test/fehlerberichte_test.dart`), der langsame Lauf weiterhin zwei Dateien
  unter `test/langsam/`; eine Messung dieses Stands steht noch aus.
- **AP2 – Neue Euro-Münzen übernehmen** (Issue „Neue Bilder übernehmen
  (App-Symbol, Münzen, Charakter)“, umgesetzt): Die acht Münz-Bilder
  `assets/images/muenze_c1.png` … `muenze_e2.png` (1, 2, 5, 10, 20, 50 Cent,
  1 und 2 €) sind byte-identisch aus den vom Owner freigegebenen Vorlagen des
  Issues übernommen (`cp`, per `cmp` geprüft; SHA-256 im neuen Unit-Test) –
  realistische Euro-Münzen mit Europa- und Landkarte statt der flachen
  Cartoon-Münzen mit Wertzahl; nichts neu gezeichnet, skaliert oder umgefärbt.
  Die Bildmaße sind dieselben wie zuvor (290/329/368/345/384/415/399/438 px,
  8 Bit RGBA), darum ist `lib/ui/widgets/coin.dart` unverändert: Jede Münze
  belegt weiter (mm·5,2+12)/(25,75·5,2+12) der Kantenlänge, und die
  Durchmesser in den Bildern wachsen in der Reihenfolge und annähernd im
  Verhältnis der echten Millimeter (1 ct < 2 ct < 10 ct < 5 ct < 20 ct < 1 €
  < 50 ct < 2 €; gemessen 274–412 px, Abweichung vom Millimeter-Anteil der
  2-€-Münze höchstens 5,4 %). Die Geldschein-Bilder `schein_5/10/20.png` sind
  unverändert (SHA-256 wie im Stand vor dem Auftrag). Kein Code in `lib/`
  geändert. Goldens: Die 17 Vergleichsbilder, die Münzen zeigen (Geldstadt,
  Einkaufsladen, Sparabenteuer je 1920×1200 und 1280×800, Ort Geldstadt, Bank,
  Sparziel-Feier und Belohnung je 1920×1200 und 1280×800, Geldstadt im
  Phone-Querformat 844×390/926×428/736×414), sind mit den neuen Bildern neu
  erzeugt (`flutter test --update-goldens test/ui/goldens_test.dart`,
  `flutter test --update-goldens test/langsam/goldens_langsam_test.dart`); die
  übrigen 20 Goldens sind byte-identisch geblieben (Start-Screens,
  Alters-Dialog, Charakterbogen, Garderobe, Level-Feier, Spielwelt,
  Belohnung im Phone-Querformat – dort deckt der Ergebnis-Dialog die Münzen).
  Neue Dev-Abhängigkeit `crypto` (^3.0.8; war bereits transitiv aufgelöst,
  keine App-Abhängigkeit) für die SHA-256-Prüfsummen im Test. Tests:
  `test/unit/geldstueck_bilder_test.dart` (vier Tests: PNG-Struktur und Maße,
  Prüfsummen der Münzen gegen die Vorlagen, Dekodieren jeder Münze mit
  deckender Mitte, transparentem Rand und Durchmesser-Ordnung und -Anteil,
  Prüfsummen der Scheine). Offen: K8 (Aussehen und Größenverhältnisse im
  Vergleich zu `V_muenzen.png`) prüft der Owner auf dem Tablet; die
  Abnahmetests zu K5–K7 legt die Rolle Test an.
- **AP1 – Release-Build von Debug-Signierung befreien** (Issue „Release-
  Signing aus Secret: Factory signiert statt Debug-Schlüssel des Runners“,
  umgesetzt): Prüfung nach Anforderung 1 **positiv** – `android/app/
  build.gradle.kts` setzte im `release`-Typ `signingConfig =
  signingConfigs.getByName("debug")` (Zeile 34, darüber die beiden
  TODO-Kommentarzeilen der Flutter-Vorlage); die Release-APK war damit mit dem
  Debug-Schlüssel des Runners signiert. Umgebaut: Diese drei Zeilen sind
  entfernt, der `release`-Typ hat keine Signierungskonfiguration mehr (ein
  Kommentar verweist auf die Signierung durch die Factory beim Ausliefern);
  `debug`-Typ und SDK-Debug-Schlüssel sind unverändert. Im Repo lag und liegt
  keine Keystore-Datei (.jks/.keystore/.p12) und keine `key.properties`; keine
  Gradle-Datei lädt Signier-Geheimnisse (einziger Verweis war die entfernte
  Zeile), `android/.gitignore` sperrt `key.properties`, `*.keystore` und
  `*.jks` weiter. Der Release-Build (`flutter build apk --release
  --dart-define=FEHLERBERICHTE_DSN=… --dart-define=FEHLERBERICHTE_UMGEBUNG=…`)
  läuft ohne Signier-Secrets grün (Gradle 857 s auf dem 2-Kern-Runner): AGP
  schreibt `build/app/outputs/apk/release/app-release-unsigned.apk`, das
  Flutter-Gradle-Plugin legt sie als `build/app/outputs/flutter-apk/
  app-release.apk` (61,9 MB) am Registry-Pfad ab – keine Kopier-/Umbenennungs-
  Regel nötig; in der Datei steht kein APK Signing Block (per Dart-Skript
  geprüft, `apksigner` lief nicht). App-Code, Tests, Ressourcen und
  Abhängigkeiten unverändert; keine neuen Pakete, keine neuen Tests (AK2/AK3
  als Abnahmetests gehören der Rolle Test). Offen in AP2: Signatur der
  ausgelieferten APK durch die Factory (Secrets `SIGNIER_SCHLUESSEL`,
  `SIGNIER_PASSWORT`, `SIGNIER_ALIAS` aus dem Environment `muenzrakete`),
  SHA-256-Fingerabdruck in der Registry, Release-Hinweis zur einmaligen
  Neuinstallation auf dem Tablet (Signaturwechsel, danach Updates ohne
  Datenverlust). Nachbessern (Schritt `flutter test test/abnahme`): Alle 504
  Abnahmetests inkl. `signierung_ap1_test.dart` grün, in vier Aufrufen 17:49
  min Testzeit auf dem 2-Kern-Runner (siehe Abschnitt „Laufzeiten“); Code
  unverändert, keine schnellere Einstellung gefunden (`-j 4` langsamer).
  Nachbessern nach dem Merge von `main` (roter Schritt `flutter test
  --exclude-tags langsam`, Abnahmetest „Fortschritt je Ort“ unter Last): Die
  `DateiPersistenz` wartet laufende Schreibvorgänge anderer Instanzen für
  denselben Ordner ab (`_alleinAmOrdner`) – bis dahin teilten zwei Instanzen
  die Zwischendatei mit festem Namen, die eine nahm der anderen das
  Umbenennen (PathNotFoundException, Belohnung stand nicht in der Datei) oder
  benannte deren halb geschriebene Zwischendatei über die Hauptdatei. Der
  Ablauf der eigenen Warteschlange ist unverändert (Snapshot zum
  Ausführungszeitpunkt); in der App gibt es nur eine Instanz, betroffen war
  die Neustart-Simulation der Tests. Neuer Unit-Test in
  `test/unit/services_test.dart` (zwei Instanzen, halbes Schreiben), gegen
  den alten Code rot.
- **AP7 – Schwierigkeit der bisherigen Minispiele nach Alter** (Issue
  „Sechs neue Welten …“, umgesetzt; der Pull Request heißt „Teil 1“, enthält
  seit der Nachbesserung auch den zweiten Teil): Einkaufsladen, Geldstadt und
  Sparabenteuer lesen beim Start das Schwierigkeitsprofil des Kindes
  (`GameState.schwierigkeit`), ein laufendes Spiel behält seine Werte bis zum
  Ende. Zeitdruck: Ab 8 Jahren steht rechts vom Phasen-Chip die Spiel-Uhr
  (`lib/ui/widgets/spiel_uhr.dart`, 40 Sekunden je Zug, mit 10 Jahren 20);
  mit 6–7 Jahren gibt es keine Uhr. In der 64-dp-Fußzeile des kompakten
  Phone-Querformats stapelt sich die Uhr (Zahl über Balken, 64 dp breit
  statt 102 dp), damit Kosmos längster Tipp („Diese Münze ist zu groß! …“)
  auch auf 736×414 dp mit Safe-Area-Rändern vollständig lesbar bleibt.
  Jede richtige Handlung startet die Uhr
  neu; läuft sie ab, sagt Kosmo „Die Uhr ist um! Kein Problem: Sie beginnt
  wieder von vorn.“ (Sprechblase und Sprachausgabe, `KosmoTexte.zeitUm` –
  die Sprachdatei fehlt bis zum nächsten Lauf des Workflows kosmo-stimme, bis
  dahin liest die Gerät-Stimme vor), die Uhr beginnt voll von vorn, und der
  Ablauf zählt wie ein Fehlversuch für die Sterne (es wird nichts
  abgezogen). Nach Spielende steht keine Uhr. Inhalte: Die drei Minispiele
  stellen ihre Runden aus den Regeln in `lib/core/spiele/welt1_schwierigkeit.dart`
  zusammen (Annahme A2) – Einkaufsladen 2/3/4 Waren mit den Preisen der
  Stufe (6–7 Jahre ganze Euro: Apfel 1 € mit Beutel 2 € und 1 €, Ball 5 € mit
  5 €, 2 €, 1 €; ohne Altersangabe gilt die mittlere Stufe mit drei Waren
  1,50/2,20/5,50 €), Geldstadt-Sets mit 3/4/5 Geldstücken (6–7 Jahre: 1 €,
  2 €, 5 €; ältere Stufen mit Cent-Münzen und Scheinen bis 20 €; fünf Kisten
  bzw. Fächer stehen in einer Reihe und werden dafür schmaler,
  `berechneSortierenMasse`), Sparabenteuer-Runde mit Ziel und Spielgeld der
  Stufe (6–7 Jahre: Ziel 3 € aus 2 € und 1 €, Ablenk-Münze 5 €; 8–9 Jahre:
  2,80 €; 10 Jahre: 3,80 € aus fünf Stücken mit 20-€-Schein als Ablenk-Stück
  – unter dem Start-Sparziel von 5 €, damit nicht eine einzige Runde das
  echte Sparziel erreicht und die Sparziel-Feier auslöst). Tests:
  `test/unit/welt1_schwierigkeit_test.dart` (Tabellen je Stufe: Lösbarkeit,
  keine doppelten Stücke), `test/unit/spiel_uhr_test.dart` (Uhr je Zug,
  kompakte Uhr: schmal, Zahl über Balken, Kosmos längster Tipp bleibt bei
  736×414 dp mit Safe-Area-Rändern vollständig), `test/unit/minispiele_test.dart`,
  `test/ui/minispiele_ui_test.dart`, `test/ui/minispiele_kosmo_frei_test.dart`,
  `test/ui/minispiele_zeitdruck_ui_test.dart` (Kind mit 7 bzw. 10 Jahren;
  `minigameOeffnen` nimmt das Alter als Parameter), Abnahmetests
  `test/abnahme/welten_ap7_*.dart` (wertunabhängig). Goldens: Die
  Vergleichsbilder der drei Minispiele und der Belohnung in 1280×800 sowie
  die Phone-Quer-Goldens von „Münzen sortieren“ (844×390, 926×428, 736×414,
  mit Uhr in der Fußzeile) sind mit den A2-Inhalten und der Uhr neu erzeugt
  (`flutter test --tags langsam` grün). Abnahmetests, die mit
  7 Jahren (oder dem Standard-Alter 8) die alten festen Werte spielen
  (Apfel 0,50 €, Malbuch, 10 ct/2 €/5 €, Wechselgeld 50 ct, Sparziel
  0,80 €), sind durch die neuen Werte überholt. Die AP4–AP6-Tests dieses
  Issues hat die Rolle Test bereits auf wertunabhängige Helfer umgestellt
  (`einkaufsladenLoesen()`/`sparabenteuerLoesen()` in
  `test/abnahme/welten_ap7_kit.dart`, `geldstadtSpielen()` in
  `welten_ap5_kit.dart`, `welten_ap6_kit.dart` – sie lesen die Stücke vom
  Bildschirm); sie laufen grün. Ebenfalls auf die A2-Werte umgestellt und
  grün sind `geld_ap11_minuszeichen_test.dart`,
  `symbole_ap46_layout_test.dart`, `symbole_ap46_semantik_test.dart`,
  `ui2_assets_und_schrift_test.dart`, `ui2t2_ap5_belohnung_deckt_ab_test.dart`,
  `ui2t2_ap9_uebrige_screens_test.dart`, `ui2t3_ap1_geldstadt_quer_test.dart`,
  `ui2t3_ap2_ergebnis_dialog_test.dart`, `ui2t3_ap3_overlay_screens_test.dart`,
  `ui2t3_ap4_layout_check_test.dart` und `ui_ap5_belohnungen_test.dart`.
  Noch nicht an die A2-Werte angepasst und deshalb rot (34 Abläufe, Stand
  27.12.) sind die vier älteren Dateien: `bank_test.dart` (6 Kisten-Tests mit
  10 ct/2 €/5 € und vier Kisten in Runde 2), `minispiele_test.dart` (26
  Abläufe mit `geldstueck_10`/`geldstueck_50`, Malbuch, Sparziel 0,80 €),
  `speichern_test.dart` („Speichervorgänge laufen strikt nacheinander“ – der
  Charakter ist dort seit dem 18.12. auf 8 Jahre umgestellt; die dritte
  Einzahlung wird nicht abgelehnt, sondern nach der 20-ct-Einzahlung steht
  Taschengeld 10 ct und Schwein 5,00 € im Baum und die Sparziel-Feier liegt
  über dem Spiel, sie muss mit `sparziel_feier_weiter` geschlossen werden)
  und `grafiken_ap8_ungenutzte_grafiken_test.dart` (1 Ablauf mit alten
  Festwerten). Erwartete Werte lassen sich aus
  `lib/core/spiele/welt1_schwierigkeit.dart` ableiten; der Owner hat am
  26.12. entschieden, dass die Rolle Test diese vier Dateien fertig umstellt.
  Die Strukturprüfung
  `test/abnahme/struktur_test.dart` (Issue „Testsuite verschlanken“) setzt
  die Regressionssuiten `bank_test.dart`, `minispiele_test.dart` und
  `speichern_test.dart` voraus (AK9–AK14, AK18–AK20: Sie prüft per
  `File.existsSync()`, dass die Dateien da sind, und liest ihre
  Kopfkommentare) und läuft mit vollständigem Baum grün; wird eine der drei
  Suiten aus dem Baum ausgeschlossen, wird sie rot. Solange die drei Suiten
  als überholt ausgeschlossen sind, steht die Strukturprüfung deshalb selbst
  in der Liste der ausgeschlossenen Dateien (Kollateral des Ausschlusses,
  kein eigener Fehler) – sie selbst bleibt unverändert gültig.
- **AP1 – App-Symbol mit Weltraum-Hintergrund übernehmen** (Issue „Neue
  Bilder übernehmen (App-Symbol, Münzen, Charakter)“, umgesetzt): Die fünf
  `ic_launcher.png` (mdpi–xxxhdpi, 48–192 px) und der Adaptive-Icon-Vordergrund
  `mipmap-xxxhdpi/ic_launcher_foreground.png` (432×432 px) unter
  `android/app/src/main/res/` sind byte-identisch aus den vom Owner
  freigegebenen Vorlagen des Issues übernommen – Rakete mit Euro-Münze auf
  Weltraum-Hintergrund; nichts neu gezeichnet oder umgefärbt. Die Vorlagen
  enthielten keine Vordergründe für mdpi, hdpi, xhdpi und xxhdpi; auf
  Entscheidung des Owners (B im Issue) rechnet das neue Werkzeug
  `tools/gen_icon_vordergrund.dart` (reines Dart, Lauf `dart run
  tools/gen_icon_vordergrund.dart`) die vier Vordergründe 108/162/216/324 px
  flächengemittelt auf vormultipliziertem Alpha aus der xxxhdpi-Datei
  herunter – die vom Owner freigegebene Ausnahme von „nicht skaliert“ (K13
  gilt für diese vier Dateien nicht). Der Hintergrund des Adaptive Icon
  (`ic_launcher_background` in `android/app/src/main/res/values/colors.xml`)
  ist jetzt `#3B1F8F` statt Himmelblau; `mr_himmel` (Startbildschirm) ist
  unverändert. Der Vordergrund ist randvoll deckend, auf dem Tablet prägt
  daher das Motiv selbst das Aussehen (Vorher/Nachher-Vergleich des Issues,
  K4 prüft der Owner auf dem Tablet). Der frühere Icon-Generator
  `tools/gen_icon.dart` ist im Dateikopf als ersetzt markiert, weil ein Lauf
  die freigegebenen Bilder überschreiben würde; sein Befehl „Icon neu
  erzeugen“ steht nicht mehr in der Befehlstabelle, und seit dem Abschluss
  des Pakets lehnt das Skript jeden Aufruf ohne das Flag
  `--freigegebene-symbole-ueberschreiben` ab (Endecode 1, nichts
  geschrieben) – die freigegebenen Dateien sind so vor einem versehentlichen
  Lauf geschützt (K1, K13). Kein Code in `lib/` geändert, keine neuen
  Abhängigkeiten. Tests:
  `test/unit/gen_icon_vordergrund_test.dart` (Flächenmittel, Alpha-Wichtung,
  Teilflächen, PNG verlustfrei, Vordergründe im Branch = Ausgabe des
  Werkzeugs); `test/unit/gen_icon_test.dart` (Wächter: ohne Flag abgelehnt,
  Meldung nennt Flag und geschützte Dateien); Abnahme
  `test/abnahme/neue_bilder_ap1_appsymbol_test.dart` (K1 mit allen zehn
  Dateien grün, K2).
- **AP5 – Level-Aufstieg mit Pad, Glocken und Glitzer** (Issue „Töne
  überarbeiten: angenehmer, leiser, kürzer“, umgesetzt): `levelup.wav` ist
  keine Sinus-Fanfare mehr, sondern ein Marimba-Arpeggio C5–E5–G5–C6–E6
  (523,25 / 659,25 / 784 / 1046,5 / 1318,5 Hz) mit 75 ms Abstand – zweieinhalb
  Oktaven aufwärts in Dur –, darüber als sechstes und siebtes Glied der Kette
  zwei Glocken G6 (1568 Hz, 375 ms) dann C7 (2093 Hz, 450 ms; FM wie bei der
  Münze, Seitenbänder bei 2,2 / 4,2 / 5,4 / 7,4 fach) mit Glitzer darüber
  (Rauschen über 7 kHz, 23-Hz-Flimmern, Effektivwert 30 dB unter dem Arpeggio)
  und darunter ein C-Dur-Pad (C3, C4, E4, G4 als reine Sinus mit sanftem
  Vibrato, keine Obertöne): Jede Pad-Stimme liegt rund 22 dB unter dem
  frischen ersten Marimba-Ton, schwillt in 160 ms an, trägt die zweite
  Hälfte und klingt ab 1,1 s mit 0,3 s aus. 1,6 s lang (70560 Samples), Spitze
  −8 dBFS (gemessen −8,05 bei 313 ms, dem Einsatz von E6 über den vier
  nachklingenden Tönen), Hall 22 % in der Pegelstufe vor dem Hochpass 90 Hz;
  die 60-ms-Ausblendung bleibt der letzte Schritt (5-ms-Fenster-Peaks fallen
  über die letzten 60 ms von −36,5 auf −105,6 dBFS, letztes Sample 0, kein
  Knacksen; 60–120 ms vor dem Ende klingt noch mit −35 dBFS). Gemessene
  Einsätze C5 0 ms, E5 75, G5 150, C6 225, E6 300 ms (12-, 16- und 24-ms-
  Fenster); vor 375 ms fehlen die Glocken (G6 −38 dB, C7 −50 dB unter ihrem
  Anschlag), der Anteil über 7 kHz ist ab 375 ms 25-fach so groß wie im
  Arpeggio. Alle fünf Effekte bestehen nur aus C-Dur-Tönen: kein Es/As/B
  über −20 dB unter dem lautesten Grundton (Level-Aufstieg gemessen −50 dB).
  Neuer Baustein `pad`; die bisherigen Generator-Funktionen des Level-Aufstiegs
  sind entfernt. Klick, Münze, Hinweis und Erfolg (byte-identisch), Auslösung,
  Dateinamen, WAV-Format und die Kosmo-Sprache bleiben unverändert; keine
  neuen Pakete. Offen: Feinabstimmung von Pad-, Hall- und Glitzer-Anteil nach
  der Hörprobe des Owners (AK5.5). Tests: `test/unit/gen_sounds_test.dart`
  (Pad als reiner Sinus mit Hüllkurve; Level-Aufstieg Dauer, Spitze,
  Arpeggio-Struktur und Einsätze, Pad-Töne und Lage unter dem Arpeggio,
  Glocken-Seitenbänder, Glitzer-Anteil, Ausklang, Hall erst ab 29,7 ms;
  Dur-Prüfung aller fünf Effekte).
- **AP4 – Erfolg als Marimba-Arpeggio mit Glocke und Glitzer** (Issue „Töne
  überarbeiten: angenehmer, leiser, kürzer“, umgesetzt): `erfolg.wav` ist
  keine Sinusmischung mehr, sondern ein Marimba-Arpeggio C5–E5–G5–C6 (523,25 /
  659,25 / 784 / 1046,5 Hz) mit 70 ms Abstand – aufsteigend in Dur –, dazu am
  Ende (280 ms, ein weiteres Glied der Kette) eine Glocke C7 (2093 Hz, FM wie
  bei der Münze, Seitenbänder bei 2,2 / 4,2 / 5,4 / 7,4 fach) und darüber
  Glitzer (Rauschen über 7 kHz, Hochpass vierter Ordnung, 23-Hz-Flimmern,
  Effektivwert 30 dB unter dem Arpeggio, Ausklang 0,25 s). 1,1 s lang, Spitze
  −8 dBFS (gemessen −8,05), Hall 20 % in der Pegelstufe vor dem Hochpass
  90 Hz; die 60-ms-Ausblendung bleibt der letzte Schritt (5-ms-Fenster-Peaks
  fallen über die letzten 60 ms von −32 auf −84 dBFS, letztes Sample 0, kein
  Knacksen; 60–120 ms vor dem Ende klingt die Glocke noch mit −28 dBFS).
  Gemessene Einsätze C5 0 ms, E5 71, G5 140, C6 210 ms; vor 280 ms fehlen
  Glocke und Glitzer (unter −40 dB), der Anteil über 7 kHz ist ab 280 ms
  über 20-fach so groß wie im Arpeggio. Alle vier überarbeiteten Effekte
  (klick, muenze, hinweis, erfolg) bestehen nur aus C-Dur-Tönen: kein
  Es/As/B über −20 dB unter dem lautesten Grundton (gemessen unter −27 dB).
  Neuer Baustein `glitzer` mit Biquad-Hochpass; `addiereAn` nimmt einen
  Faktor. Klick, Münze und Hinweis (byte-identisch), der Level-Aufstieg
  (bisheriger Klang, AP5 folgt), Auslösung, Dateinamen, WAV-Format und die
  Kosmo-Sprache bleiben unverändert; keine neuen Pakete. Tests:
  `test/unit/gen_sounds_test.dart` (Glitzer deterministisch, Energie über
  7 kHz, Flimmern 23 Hz, Hochpass-Frequenzgang; Erfolg Dauer, Spitze,
  Arpeggio-Struktur und Einsätze, Glocken-Seitenbänder, Glitzer-Anteil,
  Ausklang, Hall erst ab 29,7 ms; Dur-Prüfung aller vier Effekte).
- **AP3 – Hinweis als gedämpftes Marimba-Duett** (Issue „Töne überarbeiten:
  angenehmer, leiser, kürzer“, umgesetzt): `hinweis.wav` ist keine
  Sinusmischung mehr (zuvor B4 → E5), sondern zwei gedämpfte Marimba-
  Anschläge G4 (392 Hz) dann C5 (523 Hz – Quarte aufwärts, beide in C-Dur,
  freundlich statt tadelnd) im Abstand von 110 ms, 0,7 s lang, Spitze
  −11 dBFS (gemessen −11,05 bei 111 ms, dem zweiten Anschlag), nie über
  −8 dB. „Gedämpft“ nach Entwurf §5: Anschlag-Rauschen 6 dB leiser, obere
  Teiltöne 3 dB leiser, Grundton klingt mit 0,28 s ab (DFT-Verhältnis
  Teilton/Grundton 0,30 gegen 0,41 bei der offenen Marimba); beide Töne
  klingen bis zum Dateiende weiter, dazu Hall 12 % aus dem Schroeder-Bauteil
  von AP2 in der Pegelstufe vor dem Hochpass 90 Hz. Die 60-ms-Ausblendung
  bleibt der letzte Schritt: 5-ms-Fenster-Peaks fallen über die letzten
  60 ms monoton von −32 auf −102 dBFS, letztes Sample 0, kein Knacksen;
  der C5-Einsatz ist mit 110,0 ms gemessen. Die Auslösung der Effekte
  (`SoundService`, `FakeSoundService`, AK16), Dateinamen, WAV-Format,
  Klick, Münze, Erfolg und Level-Aufstieg (byte-identisch) sowie die
  Kosmo-Sprache bleiben unverändert; keine neuen Pakete. Tests:
  `test/unit/gen_sounds_test.dart` (Hinweis Dauer, Spitze, Struktur als
  gedämpfte G4- und C5-Marimba, Tonhöhen per DFT, Einsatz-Abstand,
  Teilton-Verhältnis gegen offene Marimba, Ausklang, Hall erst ab 29,7 ms).
- **AP2 – Münze als Doppelglocke mit Hall** (Issue „Töne überarbeiten:
  angenehmer, leiser, kürzer“, umgesetzt): `muenze.wav` ist keine
  Sinusmischung mehr, sondern zwei Glockenanschläge E7 (2637 Hz) dann B7
  (3951 Hz, Quinte darüber – Dur) im Abstand von 45 ms, 0,55 s lang, Spitze
  −10 dBFS (gemessen −10,05), nie über −8 dB. Die Glocke ist ein FM-Klang
  (Modulator im Verhältnis 3,2 über dem Träger, Modulationsindex 1,5,
  Ausklang 0,4 s), als Jacobi–Anger-Reihe mit Bessel-Seitenbändern
  gerechnet und auf Komponenten unter der halben Abtastrate begrenzt – die
  direkt ausgewertete Sinusform aliasesete 10,6 × B7 (41,9 kHz) auf 220 Hz.
  Neuer Baustein Hall nach Schroeder (vier Kammfilter 29,7 / 37,1 / 41,1 /
  43,7 ms mit Rückkopplung 0,7, zwei Allpässe 5,0 / 1,7 ms, Trocken-/Hall-
  Mischung mit 12 %), in der Pegelstufe vor dem Hochpass 90 Hz; die 60-ms-
  Ausblendung bleibt der letzte Schritt (Fenster-Peaks fallen über die
  letzten 60 ms monoton von −21 auf −90 dBFS, letztes Sample 0). Die
  Pegelstufe nimmt den Hall-Anteil als Parameter; der Klick bleibt ohne Hall
  und byte-identisch, Erfolg, Hinweis und Level-Aufstieg folgen mit AP3–AP5.
  Keine neuen Pakete, Auslösung und Kosmo-Sprache unverändert. Tests:
  `test/unit/gen_sounds_test.dart` (Bessel-Reihe, Glocke = FM-Schwingung,
  Seitenbänder 2,2/4,2/5,4/7,4 fach, kein Alias bei B7, Kammfilter-Echozug,
  Allpass-Einheitsverstärkung, Hall erst ab 29,7 ms, Münze Dauer/Spitze/
  zwei Anschläge/Ausklang).
- **AP1 – Reproduzierbares Skriptgerüst und Klick-Pop** (Issue „Töne
  überarbeiten: angenehmer, leiser, kürzer“, umgesetzt):
  `tools/gen_sounds.dart` ist als Ein-Datei-Pipeline in reinem Dart neu
  gebaut (Konstanten → `Rng` → Bausteine → Pegelstufe → Effekt-Builder →
  WAV-Schreiber). Alle Zufallsanteile (Anschlag-Rauschen) laufen über einen
  eigenen Xorshift32-Generator mit festem Seed 42 statt `Random` aus
  dart:math: zwei Läufe von `dart run tools/gen_sounds.dart` liefern
  byte-identische Dateien. Die fünf WAVs sind jetzt 44,1 kHz / 16 Bit /
  mono (zuvor 22,05 kHz; die Klangvorgabe geht von 44,1 kHz aus) – die
  Dateinamen und damit die Auslösung über `AssetSoundService` bleiben
  unverändert. Der `klick` ist ein Pop mit exponentiellem Tonhöhen-Gleiten
  1100→520 Hz (Zeitkonstante 12 ms, Ausklang 38 ms) plus leichtem
  Marimba-Anteil in C5 (Grundton mit inharmonischen Teiltönen bei 3,93 und
  9,2 fach, 4 ms Rausch-Anschlag mit Tiefpass 3,5 kHz): 0,08 s, Spitze
  −14 dBFS, Hochpass 90 Hz, Normalisierung mit 0,05 dB Sicherheitsabstand
  (int16-Rundung Richtung Null) und 60 ms kubische Ausblendung als letzter
  Schritt (letztes Sample 0, Peak der letzten 5 ms unter −50 dBFS) – kein
  Knacksen. Die übrigen vier Effekte (muenze, erfolg, hinweis, levelup)
  behalten bis zu ihren Arbeitspaketen (AP2–AP5) den bisherigen Klang und
  Pegel, werden aber bereits deterministisch neu geschrieben. Keine neuen
  Pakete; Kosmo-Sprache unverändert. Tests:
  `test/unit/gen_sounds_test.dart` (Rng, Pegelstufe, WAV-Header, Pop- und
  Marimba-Baustein, Klick-Pegel und Ausklang, Doppel-Lauf byte-identisch).
  Nachtrag (Nachbessern zu Pull Request #99): `Rng.nextDouble()` lieferte
  durch einen Skalierungsfehler nur Werte in [0, 1/256), der Marimba-Anschlag
  war damit ein gleichförmiger Impuls statt Rauschen. Korrigiert auf die
  oberen 24 Bit des Xorshift-Zustands (`(x >>> 8) / 2^24`, gleichverteilt in
  [0, 1)); `klick.wav` neu erzeugt (0,08 s, Spitze −14,05 dBFS, Ausklang
  unverändert), die vier übrigen WAVs ändern sich nicht. Die Rng-Tests prüfen
  jetzt die Verteilung (Mittelwert, beide Ränder, `nextBipolar()` symmetrisch
  um 0) und der Marimba-Test, dass zwei Seeds im 4-ms-Anschlag deutlich
  voneinander abweichen (RMS der Differenz ≥ 0,02) und dahinter identisch
  sind.
- **AP6 – Welt abschließen: Raketenteil und Feier** (Issue „Sechs neue
  Welten …“, umgesetzt): Die Übersicht
  zeigt rechts unten im Ortsraster eine Glas-Karte mit der Fortschritts-Rakete
  (`lib/ui/widgets/raketen_ansicht.dart`): der Rumpf und sieben Teile als
  übereinanderliegende PNG-Ebenen aus `assets/images/rakete/` (erzeugt von
  `tools/gen_rakete.dart`, Lauf `dart run tools/gen_rakete.dart`); ein
  errungenes Teil steht in Farbe, ein fehlendes als gestrichelte
  Umriss-Silhouette. Welches Teil dazugehört, rechnet
  `lib/core/rakete/raketen_regeln.dart` nur aus dem Fortschritt (Teil n für
  Welt n, Reihenfolge `lib/core/rakete/raketenteil.dart`: Flügel, Lackierung,
  Antrieb, Fenster, Antenne, Landebeine, Stern-Anstrich) – nichts wird
  gespeichert, die Teile überleben jeden Neustart. Wird eine Welt mit dem
  letzten Ort vollständig, merkt der Spielstand ihre Feier vor (Feld
  `weltenUngefeiert`, Spielstand-Version 3 mit Migrationsschritt 2 → 3); die
  Spielwelt feiert sie als modales Overlay (`lib/ui/widgets/welt_feier.dart`):
  Sternregen (Konfetti jetzt `lib/ui/widgets/konfetti_regen.dart`, gemeinsam
  mit dem Belohnungs-Overlay; in der Feier über dem Abdunkeln und der Karte,
  damit die Sterne sichtbar fallen – Antippen gehen hindurch), der
  vollständige Planet mit vom ersten Frame an geschlossenem Fortschrittsring
  in seiner Planetenfarbe (`FortschrittsRing` mit `fuellenAnimieren: false`,
  sonst hätte die 600-ms-Füllung den Ring beim Erscheinen leer gezeigt), das
  neue Teil fliegt
  ein und setzt sich an die Rakete, Kosmo lobt per Sprachausgabe
  (`KosmoTexte.weltGefeiert`: „Juhu! Du hast … komplett geschafft! Deine
  Rakete bekommt Flügel!“). Die Feier endet nach 4 s von selbst (bei
  „Animationen aus“ nach 1 s ohne Sternregen) und ist überall antippbar; erst
  danach ist die Übersicht wieder bedienbar. Sie kommt nach der Level-Feier,
  falls beide warten. Im kompakten Phone-Querformat steht die Rakete nicht
  (Zielgeräte sind Tablets). Nur ein Übergang feiert: Ein besseres Ergebnis
  an einer schon vollen Welt und ein vorbelegter Stand mit vollständiger Welt
  ohne das Flag feiern nicht. Tests: `test/unit/raketen_test.dart`,
  `test/ui/welt_feier_ui_test.dart`; Goldens der Spielwelt und der beiden
  Screens mit Spielwelt dahinter (Charakterbogen, Level-Feier) in allen
  Prüfgrößen neu erzeugt. Für Test-Abläufe: Die Feier endet unter
  `pumpAndSettle` von selbst, ein Tipp irgendwo überspringt sie.
- **AP5 – Weltenreihenfolge, Freischaltung und gesperrte Planeten** (Issue
  „Sechs neue Welten …“, umgesetzt):
  Die Planeten-Leiste der Spielwelt zeigt alle sieben Planeten in fester
  Reihenfolge (bisherige Welt, Wunschmond, Brauchwas, Schnäppchen-Stern,
  Fleißstern, Zinsinsel, Herzstern) aus dem neuen Welt-Katalog
  `lib/core/welten/welt_katalog.dart` (Name, „auf“-Form, je drei Orte als ID
  und Name – die Orte der neuen Welten sind Daten; ihre Screens und Minispiele
  kommen mit ihren Paketen und registrieren sich unter diesen IDs). Die
  Freischaltung rechnet `lib/core/fortschritt/freischaltung_regeln.dart` nur
  aus dem Spielstand: Die erste Welt ist immer frei, jede weitere schaltet
  frei, sobald alle drei Orte der Welt davor mindestens einmal geschafft sind
  (nichts wird zusätzlich gespeichert, die Freigabe überlebt den Neustart).
  Gesperrte Planeten bleiben sichtbar, sind auf 55 % abgedunkelt und zeigen
  ein Schloss statt der Rakete (`PlanetenKarte.gesperrt`). Tippt das Kind
  einen an, sagt Kosmo per Sprachausgabe kindgerecht, was noch fehlt
  (`KosmoTexte.weltGesperrt`, z. B. „Wunschmond ist noch geschlossen. Hier
  musst du noch einen Ort schaffen.“; für eine neue Welt „Auf dem Wunschmond
  musst du noch 2 Orte schaffen.“), derselbe Satz steht in der Sprechblase.
  Ein freier Planet wird per Antippen ausgewählt und Kosmo begrüßt zu ihm
  (`KosmoTexte.weltIntro`: Begrüßung der bisherigen Welt, sonst das Intro des
  Planeten); das Ortsraster zeigt in der bisherigen Welt weiter die Registry,
  in einer neuen Welt die dort registrierten Orte (bis zu ihren Paketen
  keine). Die sechs neuen Kosmo-Intros sind als Konstanten angelegt und
  sprechen bis zum nächsten Lauf des Workflows `kosmo-stimme` über die
  Systemstimme. Tests: `test/unit/fortschritt_test.dart` (Katalog und
  Reihenfolge, Freischaltung nach drei Orten inklusive Neustart,
  Gesperrt-Hinweis, PlanetenKarte gesperrt/frei), `test/ui/
  welt_screen_ui_test.dart` (sieben Planeten in Reihenfolge mit Schloss und
  ohne Text, Kosmo-Hinweis beim Antippen, Wunschmond frei nach drei Orten mit
  Intro; alle Planeten ≥ 48 dp in den Prüfgrößen; Golden `welt_quer_1920x1200`
  mit sieben Planeten), Abnahme (Rolle Test) in `test/abnahme/
  welten_ap5_planetenreihenfolge_test.dart`, `welten_ap5_freischaltung_test.dart`
  und `welten_ap5_gesperrte_planeten_test.dart` (mit `welten_ap5_kit.dart`).
  Nachtrag (Nachbessern zu Pull Request #71): `main` mit dem Issue
  „Testsuite verschlanken“ (#73) und den Issues #88–#90 in den Branch
  gemergt. Konflikte aufgelöst: diese Änderungsliste (beide Seiten, dieser
  Eintrag oben) und `lib/ui/screens/world/world_screen.dart` – die Kopfzeile
  steht auf main im `SpielGeruest`-Slot `kopf`, die Planeten-
  Leiste (`_PlanetenLeiste`; Tablet und kompakt bauen dieselbe Karte über
  `_PlanetenLeiste.karte`) darunter mit der AP5-Auswahl; im kompakten
  Phone-Querformat (< 480 dp Höhe) liegt die Leiste mit allen sieben Karten
  als feste Reihe über den Ortskacheln der ausgewählten Welt (72 dp je Karte,
  ohne Scrollable; eine `FittedBox` verkleinert die Reihe nur, wenn sie nicht
  in die Breite passt), Kosmos wechselnder Satz steht dort in der Fußzeile
  (`SpielGeruestFusszeile`, Ereignis-Nummer statt Widget-Schlüssel). Die
  sieben Goldens mit der Spielwelt sind aus dem
  gemergten Stand neu erzeugt (`welt_quer_1280x800`, `welt_quer_1920x1200`,
  `charakterbogen_quer_*` und `levelup_feier_quer_*` – die Spielwelt steht
  abgedunkelt hinter Charakterbogen und Level-Feier); die drei Hochformat-
  Goldens `welt_hoch_*` und `levelup_feier_hoch_800x1280`, die main ohne
  Vergleich gelöscht hat, bleiben entfernt. Kein Abnahmetest ist überholt: Die
  beiden früher gemeldeten (`ui_ap1_spielwelt_golden_test`,
  `ui_ap5_belohnungen_golden_test`) vergleichen seit #73 keine Goldens mehr.
  Prüfungen: `flutter analyze` ohne Befund; `flutter test --exclude-tags
  langsam` grün.
  Nachtrag (Review zu Pull Request #71): Kosmos Sperr-Hinweis veraltete nach
  jedem geschafften Ort (falsche Zahl, nach dem dritten Ort der Sperr-Satz
  neben dem freien Planeten). Die Spielwelt merkt sich den Planeten, auf den
  sich der Satz bezieht (`_hinweisWelt` in `world_screen.dart`), und leitet
  ihn nach jeder Fortschritts-Änderung aus `FreischaltungsRegeln`
  neu ab: andere Zahl der offenen Orte → `KosmoTexte.weltGesperrt` mit der
  neuen Zahl, Planet inzwischen frei → die Begrüßung der ausgewählten Welt
  (`KosmoTexte.weltIntro`); nur ein geänderter Satz ist ein neues Ereignis
  und wird neu vorgelesen, ohne vorherigen Sperr-Hinweis ändert sich nichts.
  Der neue Satz wartet, bis die Spielwelt vorne liegt (nicht unter einem Ort
  oder Minispiel) und die Level-Feier vorbei ist – Kosmo redet so weder dem
  Lob im Minispiel noch der Feier dazwischen; mit der Rückkehr bzw. nach
  „Weiter“ steht er in der Blase und wird vorgelesen. Dazu `ScreenScaffold`
  (`lib/ui/widgets/screen_scaffold.dart`): Der Inhalt blieb bisher nicht
  bestehen, wenn ein Overlay (Level-Feier, Belohnung, Sparziel-Feier) erschien
  oder verschwand – der ganze Inhalt samt Zustand wurde neu aufgebaut und
  Kosmo darunter las seinen Satz noch einmal vor, über dem Lob. Der Inhalt
  steht jetzt fest im Baum, nur der Absorber schaltet um und das Overlay
  kommt und geht (Optik unverändert, hinter dem Overlay weiter unbedienbar).
  Tests: `test/ui/welt_screen_ui_test.dart` (AP5-Gruppe: Hinweis zählt nach
  jedem geschafften Ort neu und weicht dem freien Planeten; Hinweis wartet
  auf die Rückkehr aus dem Ort und auf das Ende der Level-Feier),
  `test/unit/widgets_test.dart` (Gruppe „ScreenScaffold: Overlay kommt und
  geht, der Inhalt bleibt“).
  Nachtrag (zweiter Merge zu Pull Request #71): `main` mit der
  Build-Reparatur (Pull Request #95, `pumpAndSettle()` mit 400-ms-Schritt in
  allen Tests) in den Branch gemergt; der einzige Konflikt war diese
  Änderungsliste (beide Einträge erhalten, dieser oben). Der Branch hat aus
  `main` nur die `pumpAndSettle`-Schritte in Tests und Helfern übernommen,
  `lib/` ist gegenüber dem Stand davor unverändert.

- **Build-Reparatur – Testsuite unter das Zeitlimit des Release-Laufs**
  (Release nach #94, Schritt `flutter test --exclude-tags langsam` brach am
  45-Minuten-Limit): In den Tests und Helfern der Entwicklung (`test/helfer/`,
  `test/ui/`, `test/unit/`, `test/langsam/`, `test/fehlerberichte_test.dart`)
  settlelt jedes `pumpAndSettle()` ohne Schritt jetzt mit 400 ms statt 100 ms
  (415 Stellen); die Rolle Test hat im Testlauf zu diesem Pull Request auch
  alle 41 Abnahme-Dateien ebenso umgestellt (610 Stellen in `test/abnahme/`,
  keine Prüfung geändert). Gleicher Endzustand, aber 7–8 statt 26 Frames je
  Navigationsschritt (Kosmos Sprech-Animation). Messung auf dem 2-Kern-Runner:
  `test/ui` 7:42 → 4:48 min, `test/unit` 4:08 → 2:24 min; Goldens unverändert
  grün. Messung der Rolle Test auf dem belasteten Runner (Load 3,2–4,7 auf zwei
  Kernen, `-j 2`): `test/abnahme` 19:47 → 14:58 min (447 Tests grün), übrige
  Suiten 7:45 min (680 Tests grün) – zusammen rund 23 min plus Kompilieren.
  Nachgemessen im Nachbessern zu #95 auf demselben Runner bei Load ≈ 3,5 in
  fünf Aufrufen: alle 1127 Tests grün in 21:50 min (`test/abnahme` 12:58,
  `test/ui` 6:02, `test/unit` + `test/fehlerberichte_test.dart` 2:50),
  `flutter analyze` ohne Befund; unbelastet nicht gemessen, auf einem etwa
  zweimal langsameren Runner bleibt das 45-Minuten-Limit knapp. Messung der
  Rolle Test im Testlauf zu #95 auf dem Endstand bei Load 5–11 (zwei Aufrufe):
  `test/abnahme` 15:43 min (447 Tests grün), übrige Suiten 14:31 min (rund
  680 Tests grün) – rund 30 min, innerhalb des 45-Minuten-Limits. Keine Änderung
  an der App oder an `dart_test.yaml`.
- **AP1 – Figur als Anzeige, Kleidungs-Knopf als einziger Garderoben-Einstieg**
  (Issue „Garderobe oben rechts: nur ein Knopf führt in die Garderobe“,
  Variante A, umgesetzt): Die eigene Figur oben rechts in der Spielwelt ist
  keine Schaltfläche mehr. Sie liegt als neuer Baustein `CharakterAnzeige`
  (`lib/ui/widgets/charakter_anzeige.dart`, Key `charakter_anzeige`) an
  derselben Stelle und in derselben Größe wie bisher (48-dp-Kreis, Figur
  40 dp, Key `charakter_figur` unverändert) – ohne `InkWell` und
  `GestureDetector`, ohne Ripple, ohne Skalier-Rückmeldung; für Screenreader
  ein Bild mit der Beschriftung „Deine Figur“ (keine Knopf-Rolle, keine
  Tipp-Aktion). Der Kleidungs-Knopf daneben (`charakter_ankleiden_button`,
  48 dp, Label „Charakter ankleiden“) ist der einzige Weg in die Garderobe;
  Garderobe, Kosmo-Knopf und alle übrigen Knöpfe sind unverändert. Tests:
  Gruppe „Figur oben rechts als Anzeige“ in `test/ui/welt_screen_ui_test.dart`
  (Tipp auf die Figur öffnet die Garderobe nicht und spielt keinen Klick,
  Tipp auf den Kleidungs-Knopf öffnet sie, Semantik der Figur, Kosmo-Knopf
  und Garderobe laufen weiter; 1280×800 und 1920×1200). Die Figur wird in
  `test/ui/welt_screen_ui_test.dart` (48×48 dp, 12 dp zum Kleidungs-Knopf,
  keine Überlappung) und `test/ui/overlay_screens_quer_test.dart` (SafeArea,
  frei von Rakete und Hinweis-Leiste) weiter gemessen, aber nicht mehr als
  Bedienelement; `test/unit/widgets_test.dart` und
  `test/unit/kern_modell_test.dart` steigen über den Kleidungs-Knopf in die
  Garderobe ein. Goldens der Spielwelt (`test/ui/goldens/welt_quer_1920x1200.png`
  im normalen Lauf, `welt_quer_1280x800.png` im langsamen Lauf) mit
  `--update-goldens` neu erzeugt – unverändert (bytegleich): Die Figur sieht
  statisch genauso aus wie vorher, Ripple und Skalier-Rückmeldung des alten
  Knopfs waren nur im gedrückten Zustand sichtbar; beide Vergleiche sind grün.
  Abnahme (Rolle Test): `test/abnahme/orte_test.dart`,
  `test/abnahme/symbole_ap46_semantik_test.dart` und
  `test/abnahme/bank_test.dart` sind an die Anzeige angepasst (Garderobe-Einstieg
  nur über den Kleidungs-Knopf `charakter_ankleiden_button`, Messung der Figur
  über `charakter_anzeige`, passive Semantik „Deine Figur“); die
  Abnahmetests zu AK1–AK3 liegen in
  `test/abnahme/figur_oben_rechts_ap1_test.dart` (5 Tests: AK1 und AK2 je auf
  1280×800 und 1920×1200, AK3 als Regression von Garderobe und Kosmo-Knopf).
  Die Datei hieß zuerst `garderobe_oben_rechts_ap1_test.dart` und ist ohne
  inhaltliche Änderung umbenannt, weil `test/abnahme/struktur_test.dart`
  AK15 (Issue „Testsuite verschlanken“) neben `garderobe_test.dart` keine
  weitere Abnahme-Datei mit „garderobe“, „ankleide“ oder „outfit“ im Namen
  erlaubt. Stand: `flutter analyze` ohne Befund,
  `flutter test --exclude-tags langsam` und `flutter test test/abnahme`
  grün. Keine neuen Abhängigkeiten.

- **AP1 – Level-Feier im Querformat beruhigen** (Issue „Level-Aufstieg-Feier
  im Querformat: Rakete verdeckt Kopfzeile“, umgesetzt): Die Rakete der
  Level-Feier ist 110 dp klein (vorher 170), sitzt als Halbbadge auf der
  Kartenoberkante (55 dp über dem Rand, die andere Hälfte auf der Karte,
  17 dp Luft zum ersten Text bei 72 dp Innenabstand oben) und gleitet zu
  Beginn 10 dp zu ihrem Anker (Dauer 2200 ms und easeInCubic unverändert) –
  sie fliegt nicht mehr durchs Bild und überdeckt weder Kopfzeile noch
  Texte. Kosmo sitzt 12 dp über der Rakete (vorher 12 dp über der Karte, wo
  jetzt die Rakete sitzt). Die Karte steht in der Fläche zwischen
  Kopfzeilen-Unterkante und unterem Safe-Area-Rand vertikal mittig
  (`CustomSingleChildLayout` mit der reinen Regel `berechneFeierLayout` in
  `lib/ui/widgets/feier_layout.dart`: Zentrieren, Klemmregel zur Kopfzeile,
  Unten-Luft so weit vereinbar); die Spielwelt reicht die Unterkante ihrer
  Kopfzeile als neuen Parameter `kopfzeileUnten` (Tablet 84 dp: 12 + 64-dp-HUD
  + 8; kompakt 4 + 56). Keys, Texte, Sound-Aufrufe und Ablauf der Feier sind
  unverändert. Tests: Gruppe „Platzierungsregel der Level-Feier“ in
  `test/unit/widgets_test.dart` (Zentrierung, Klemmregel, Mindestabstände auf
  1280×800, 2576×1189, 1920×1200 und im Hochformat, Konstanten; beim
  Nachbessern aus der eigenen Datei `test/unit/feier_layout_test.dart` in die
  Sammeldatei gezogen, Projektregel „Unit-Tests in vier Sammeldateien“), die
  Gruppe „Rakete der Level-Feier“ in `test/unit/services_test.dart` neu
  geschrieben (Halbbadge, Korridor-Sampling 0/25/50/75/100 %, keine
  Text-Überdeckung), `test/ui/levelup_feier_ui_test.dart` neu geschrieben
  (echte Spielwelt in 1280×800, 1920×1200, 2576×1189 sowie Hochformat 800×1280
  und 1200×1920 mit Systemleisten: Kopfzeile und „Weiter!“ im Bild, Rakete
  überdeckt keine Kopfzeilen-Elemente, Texte oder Symbole der Feier, Kosmo
  12 dp über der Rakete, Karte mittig, Screen-Prüfer ohne Befund, Pixel-Probe
  „Karte unterhalb der Rakete still“). Goldens
  `test/ui/goldens/levelup_feier_quer_1280x800.png` und
  `levelup_feier_quer_2576x1189.png` (langsamer Lauf) sowie
  `levelup_feier_quer_1920x1200.png` (normaler Lauf) neu erzeugt und angesehen.
  `flutter analyze` ohne Befund. Keine neuen Abhängigkeiten.
  Abnahme (Rolle Test): `test/abnahme/feier_ap1_querformat_test.dart` neu
  (Goldens in 1280×800 und 2576×1189 pixelgleich, Layout-Grenzen, Hochformat
  800×1280 und 1200×1920) und `test/abnahme/ui2t2_ap4_level_feier_test.dart`
  auf das Halbbadge-Layout angepasst – die früheren Tests auf den Raketen-Flug
  („fliegt hinter der Karte aus dem Bild“) sind damit ersetzt, keine überholte
  Abnahme-Datei mehr.

- **AP1 – Alters-Auswahl im Querformat korrigieren (Alters-Dialog und
  Charakterbogen)** (Issue „Alters-Dialog im Querformat: Zahlen liegen
  außerhalb der Karte“, umgesetzt): Layout von `AltersDialog`
  (`lib/ui/widgets/alters_dialog.dart`), `AltersPicker`
  (`lib/ui/widgets/alters_picker.dart`) und `Charakterbogen`
  (`lib/ui/widgets/charakterbogen.dart`) ohne Änderung an Tipp-Logik oder
  Schriftgrößen (`AppText.fliessFett` 18, `AppText.titel` 28, `AppText.display`
  40) korrigiert: Außenrahmen 16 dp, intrinsische Kartenhöhe bis zur
  verfügbaren Höhe, vertikal und horizontal mittige Karte, Innenabstand 24 dp,
  Abstände Kopf→Kosmo 24 dp, Kosmo→Knöpfe 32 dp, feste Knopflücke 12 dp
  (`MainAxisSize.min`, mittig). Bei knapper Höhe (Phone-Quer mit Safe Area,
  auch nach der Wahl mit „Los geht's!“) schaltet die Karte auf Innenabstand
  16 dp, kompakte Kosmo-Leiste (64 dp, unveränderte Textgröße), Kopf neben
  Kosmo und nachgiebige Lücken (12 dp) um – ohne Scrollen, ohne Overflow.
  Zusätzliche Testschlüssel des Entwurfs an bestehenden Widgets
  (`alters_karte`, `kosmo_text`, `alters_knopf_6` … `alters_knopf_10`; im
  Charakterbogen mit Vorsatz `cb_` sowie `cb_alters_grosse_zahl`), bisherige
  Schlüssel bleiben unverändert. `test/helfer/pruefgroessen.dart` ergänzt
  `phoneQuerGross` (`quer_2576x1189`) in `alleQuerPruefgroessen`,
  `test/helfer/layout_check.dart` prüft `alter_karte` als modalen Dialog.
  Sechs neue Goldens unter `test/ui/goldens/`
  (`alters_dialog_quer_{1920x1200,1280x800,2576x1189}.png`,
  `charakterbogen_quer_{1920x1200,1280x800,2576x1189}.png`): je Screen
  genau einer im normalen Lauf in 1920×1200 (`test/ui/goldens_test.dart`), die
  Prüfgrößen des Akzeptanzkriteriums 1280×800 und 2576×1189 im langsamen Lauf
  (`test/langsam/goldens_langsam_test.dart`, Tag `langsam`). Widget-Tests in
  `test/unit/widgets_test.dart` (Gruppe „Alters-Dialog im Querformat“:
  1280×800, 2576×1189, 800×1280 und 736×414 mit Safe Area – Recte, Zentrierung,
  Schriftgrößen; dazu die drei Phone-Quer-Größen mit „Los geht's!“ als
  Maximalinhalt; Tipp auf Knopf 10 setzt Alter 10 in beiden Ansichten). Eine
  frühere Fassung der Goldens gab es nicht (Alters-Dialog und Charakterbogen
  hatten kein Golden); ein Golden in 800×1280 liegt nicht im Set, weil die App
  fest im Querformat läuft und Hochformat-Goldens seit „AP7 –
  Hochformat-Prüfungen entfernen“ verboten sind – dort prüfen die Rect-Tests.
  Keine neuen Abhängigkeiten. `test/abnahme/ui2t2_ap10_goldens_test.dart` kennt
  die neuen Präfixe `alters_dialog_` und `charakterbogen_` nicht (feste Liste
  der Screens aus „UI-Überholung 2, Teil 2“) und ist als überholt gemeldet.

- **AP4 – Abnahme härten: Check erweitern, Phone-Quer-Größen absichern**
  (Issue „UI-Überholung 2 – Teil 3: Querformat auf echten Phones“,
  umgesetzt): Neuer Helfer `test/helfer/layout_check.dart` mit dem erweiterten
  Layout-Check `pruefeErweiterteLayoutRegeln` / `erwarteErweiterteLayoutRegeln`:
  Er prüft **nicht bedienbare** Elemente (Hinweis-Leiste, Rakete samt
  animierter Grafik, Fortschritts-Chip, HUD-Chips, Sparziel-Anzeige,
  Aufgabentext) gegen alle Kisten/Fächer, alle bedienbaren Elemente und
  ineinander (Vorfahren-Beziehungen im Widget-Baum gelten als gestapelter
  Inhalt, reine Randberührung ≤ 0,5 dp nicht als Überlappung), meldet ein
  Kisten-Raster, das nicht oberhalb der Hinweis-Leiste endet, Elemente
  außerhalb der Safe Area und verdeckte Bedienelemente. Bei offenem Dialog
  (Ergebnis-Dialog „Geschafft!“, Sparziel-Feier, Level-Feier,
  Material-`Dialog`) prüft er den **Dialog-Überlauf** (obere Kante ≥ oberes
  Inset, untere Kante ≤ Screen-Höhe − unteres Inset, seitliche Insets), alle
  Dialog-Inhalte innerhalb von Karte und Dialog, die Lage der Rakete
  (vollständig im Dialog, vollständig in oder außerhalb der Karte – nie halb
  dahinter –, nie in der Statusleiste), Scrollables im Dialog und die Maske
  per Hit-Test (Dialog-Knöpfe treffbar, Hintergrund gesperrt, Tipp neben dem
  Dialog trifft kein Hintergrund-Element). Die Rechteck-Funktionen sind pure
  Funktionen mit Unit-Tests (Gruppe „Layout-Check“ in
  `test/unit/widgets_test.dart`, inkl. Gegenproben zu den drei
  Owner-Screenshots); Gegenproben am Widget-Baum in
  `test/ui/layout_check_test.dart` (Leiste über allen Kisten, Rakete und Chip
  über einer Kiste, Dialog bündig am Home-Balken bzw. über den unteren Rand,
  Rakete halb hinter der Karte und in der Statusleiste, defekte Maske) schlagen
  an, ein sauberes Layout mit Randberührung bleibt still. Der Check läuft in
  allen Golden-Tests der Entwicklung (normaler und langsamer Lauf, Spielwelt)
  ohne Befund. `test/helfer/pruefgroessen.dart` führt die drei Phone-Quer-
  Prüfgrößen `phoneQuerGroessen` (844×390, 926×428, 736×414 dp) mit
  Safe-Area-Insets `phoneQuerSafeAreaInsets` (47/24/47/34 dp) und
  `alleQuerPruefgroessen`; die Tablet-Liste `pruefgroessen` bleibt
  unverändert (1280×800, 1920×1200). Sechs neue Goldens unter
  `test/ui/goldens/` (`minispiel_geldstadt_quer_{844x390,926x428,736x414}.png`
  mit vier Kisten, `belohnung_quer_{844x390,926x428,736x414}.png` – Ergebnis-
  Dialog im kompakten Zweispalter), verglichen im langsamen Lauf
  (`flutter test --tags langsam`) aus `test/langsam/goldens_langsam_test.dart`;
  `test/ui/layout_check_test.dart` spielt „Münzen sortieren“ bis zum
  Ergebnis-Dialog auf den drei Phone-Quer-Größen und Tablet-Quer mit
  Systemleisten durch (normaler Lauf). Keine neuen Abhängigkeiten, keine
  Änderung an der App. Die Abnahme (`test/abnahme/ui2t3_ap4_layout_check_test.dart`)
  prüft den Check über reine Gegenproben, Gegenproben am Widget-Baum, auf der
  echten App auf allen sieben Prüfgrößen und als Gegenprobe am echten Screen.
  Zwei Abnahme-Strukturtests aus früheren Issues, die als Golden-Größen nur die
  Tablet-Liste `pruefgroessen` kannten
  (`test/abnahme/ui2t2_ap10_goldens_test.dart`,
  `test/abnahme/testsuite_ap7_nur_querformat_test.dart`), hat die Rolle Test
  um `alleQuerPruefgroessen` (Tablets + Phone-Quer) und die Pflichtabdeckung
  der sechs Phone-Quer-Goldens ergänzt; die Tablet-Liste `pruefgroessen` selbst
  bleibt unverändert. Zusammen mit `test/abnahme/ui2t3_ap4_layout_check_test.dart`
  prüfen sie Kriterium 11 direkt als Abnahmetests (alle Abnahmetests laufen im
  normalen Lauf `flutter test --exclude-tags langsam` mit). Offen: die manuelle
  Stichprobe auf dem echten Phone des Owners im Querformat (Kriterium 12).
- **AP3 – Overlay-Muster auf übrigen Screens ersetzen** (Issue „UI-Überholung 2
  – Teil 3: Querformat auf echten Phones“, umgesetzt): Codesuche über alle
  Screens unter `lib/ui/screens/` identifiziert die sechs übrigen Screens mit
  Kosmo-Leiste: `EinkaufsladenBezahlenScreen`, `SparAbenteuerScreen` (beide über
  `MinigameRahmen`), `GeldstadtOrt` und `EinkaufsladenOrt` (über `OrtRahmen`),
  `BankOrt` (`BankRahmen`), `WorldScreen` und `AnkleideScreen` (`StartScreen`
  und `AltersAbfrageScreen` nutzen kein Kosmo-Fußzeilen-Muster). Alle sechs
  Screens laufen nun vollständig auf `SpielGeruest` mit gemeinsamer
  64-dp-Fußzeile (`SpielGeruestFusszeile`, bis 3 Zeilen à 16 sp / Zeilenhöhe
  1,15 ohne Abschneiden auch beim längsten 89-Zeichen-Tipp auf 736×414 dp) und
  kompaktem Phone-Quer-Layout (`< 480 dp` Höhe, ohne `Scrollable`, alle
  Bedienelemente ≥ 48×48 dp, Safe-Area-konform): `Einkaufen` (kompakte
  Warenkarten, horizontale Ware + Kasse, Schublade + Ablage nebeneinander),
  `Sparabenteuer` (Münzen + Sparziel links, Sparschwein rechts), `OrtRahmen`
  (Szene links, Startkarte rechts), `Bank` (kompakte 56-dp-`MinigameKarte` in
  der Kopfzeile, Sparziel + Geldsack links mit ≥ 48-dp-Münzen, Sparschwein
  rechts, `SparzielFeier` mit `SafeArea`), `WorldScreen` (kompakte `HudBar`,
  Planeten-Leiste links, Ortskacheln in einer Reihe rechts, `AreaTile`-Badge
  unten links) und `AnkleideScreen` (Vorschau links, 4 Kacheln in einer Reihe
  rechts). Auf allen vier Tablet-Größen (≥ 480 dp Höhe) bleiben Layout,
  Scroll-Tests und alle 24 Tablet-Goldens pixelidentisch unverändert.
  Maßtabellen in `docs/design/entwuerfe/phone_quer_masstabellen.md` ergänzt;
  neue Unit-Tests (`test/unit/widgets_test.dart`) und UI-Tests über alle sieben
  Prüfgrößen (`test/ui/overlay_screens_quer_test.dart`, AK8–AK9) sind grün.
  AP4 (Abnahme härten) ist seit dem nächsten Eintrag umgesetzt.
- **AP2 – Ergebnis-Dialog „Geschafft!“ passt bei Phone-Quer** (Issue
  „UI-Überholung 2 – Teil 3: Querformat auf echten Phones“, umgesetzt):
  `BelohnungsOverlay` (`lib/ui/widgets/reward.dart`) respektiert die `SafeArea`
  mit zusätzlich 8 dp Außenrand, entfernt das bisherige `SingleChildScrollView`
  (kein Scrollzwang mehr) und wählt über die reine Funktion
  `waehleDialogVariante(verfuegbareHoehe)` (Schwelle 520 dp,
  `ErgebnisDialogVariante.aufrecht` / `kompakt`) das passende Layout. Im
  Phone-Querformat (`< 520 dp`, alle drei Größen 844×390, 926×428, 736×414 dp
  mit Safe-Area-Insets 47/24/34 dp) steht der Dialog als zentrierter
  Zweispalter (max. 560 dp breit, Padding 16 dp, ≈ 235 dp hoch) mit der
  statischen Rakete (`dialog-rakete` / `belohnung_kosmo`, 108×144 dp mit
  `FittedBox`) links vollständig auf der deckenden `DialogKarte` und Titel
  (`AppText.dialogTitelKompakt`, 24 sp fett), Sternen (48 dp), XP-/Geld-Chips
  und „Nochmal“/„Weiter!“ (`dialog-nochmal` / `dialog-weiter`, je `Expanded`,
  56 dp hoch) rechts. Auf allen vier Tablet-Größen (≥ 520 dp) bleibt das
  bisherige aufrechte Layout (Kosmo 12 dp über der `DialogKarte`, zusammen in
  `ergebnis-dialog` innerhalb der Safe Area) samt pixelgleicher Tablet-Goldens
  unverändert. Maßtabellen in `docs/design/entwuerfe/phone_quer_masstabellen.md`
  ergänzt (und Tablet-Insets dort sowie in `test/ui/minispiele_ui_test.dart`
  an `test/abnahme/ui_kit.dart` auf 0 / 32 / 48 dp angeglichen). Neue Unit-Tests
  (`gruppeErgebnisDialog` in `test/unit/widgets_test.dart`) und UI-Tests über
  alle sieben Prüfgrößen (`test/ui/belohnungen_ui_test.dart`, AK5–AK7 inkl.
  Screen-Prüfer) sind grün. Offen: AP3 (übrige Screens), AP4 (erweiterte
  Abnahme).
- **AP1 – „Münzen sortieren“ quer ohne Überlappung** (Issue „UI-Überholung 2 –
  Teil 3: Querformat auf echten Phones“, umgesetzt): Neues Layout-Gerüst
  `lib/ui/widgets/spiel_geruest.dart` (`SpielGeruest`: SafeArea →
  `Column[Kopf, Expanded(Inhalt), Fußzeile]`, Breakpoint 480 dp verfügbare Höhe,
  reine Höhen-/Größenfunktionen `istSpielGeruestKompakt`,
  `spielKopfzeilenHoehe`, `spielFusszeilenHoehe` und `berechneSortierenMasse`).
  `MinigameRahmen`, `Companion`, `GameDropZone`, `GameDragItem`,
  `ZiehbaresGeldstueck` und `GeldstadtSortierenScreen` sind darauf umgestellt:
  Im Phone-Querformat (844×390, 926×428, 736×414 dp mit Safe-Area-Insets
  47/24/34 dp) stehen Kopfzeile (`spiel-kopf`, zweizeilig mit Titel 22 sp und
  vollständigem Aufgabentext `aufgabentext` 15 sp ohne „…“), Spielbereich
  (Münzen 48–64 dp, alle vier Kisten `kiste-*` in 104 dp Höhe bzw. Fächer in
  `kisten-raster`) und die feste 64-dp-Fußzeile (`fortschritts-chip` –
  `maskottchen` – `hinweis-leiste`, 16 sp, ohne Abschneiden) strukturell
  untereinander ohne Überlappung und ohne Scrollable. Auf den vier
  Tablet-Größen (≥ 480 dp Höhe) bleibt das bisherige Layout mit 320-dp-
  Seitenpalte unverändert; die beiden Goldens
  `test/ui/goldens/minispiel_geldstadt_quer_{1920x1200,1280x800}.png` sind nach
  Sichtprüfung an die Aufgabentext-Zeile im Header angepasst. Maßtabellen für
  Phone-Quer liegen unter `docs/design/entwuerfe/phone_quer_masstabellen.md`.
  Neue Unit-Tests (`gruppeSpielGeruest` in `test/unit/widgets_test.dart`) und
  UI-Tests über alle sieben Prüfgrößen (`test/ui/minispiele_ui_test.dart`,
  AK1–AK4) sind grün. Offen: AP2 (Ergebnis-Dialog), AP3 (übrige Screens), AP4
  (erweiterte Abnahme).
- **AP7 – Regressionssuite Fehlerberichte** (Issue „Testsuite verschlanken“,
  umgesetzt): Die Abnahmetests zu den Fehlerberichten an Sentry liegen als
  kompakte Suite `test/abnahme/fehlerberichte_test.dart` vor (14 Tests statt 36
  in acht entfernten Dateien): Einbindung von `sentry_flutter` und
  Bau-Variablen ohne Schlüssel/Host im Quellcode (AK1), `fehlerberichteAktiv`
  samt App-Start mit Platzhalter `{fehlerberichte.dsn}` (AK2), echter Start
  ohne Schlüssel über `main()` auf 1280×800 (inkl. Neustart und `meldeFehler`)
  und 1920×1200 ohne Overflow (AK3), Datenschutz-Optionen und Breadcrumb-Filter
  (AK4), Fangstellen unter `lib/` statisch und gespielt bei nicht beschreibbarem
  Speicher sowie ohne Sprachausgabe und Audio (AK6),
  `android.permission.INTERNET` in allen Android-Manifesten und einem
  vorhandenen Release-APK ohne Überspringen (AK7), kein Test initialisiert
  Sentry (AK8), abgeschaltete Sitzungsverfolgung gegen den Paket-Standard mit
  einziger Initialisierungsstelle (`appRunner`) und ohne native
  Android-Aktivierung (Fehlerberichte AP4 AK7), keine Nutzer-, Geräte- oder
  Installations-Kennung im Versand (samt `sendDefaultPii`-Gegenprobe) und im
  Quellcode (AP4 AK8) sowie die widerspruchsfreie README-Beschreibung (AP4
  AK9). Die Rolle Test hat die Suite byte-identisch aus der (in AP8 entfernten)
  Vorlage `docs/testsuite/fehlerberichte_test.dart.txt` übernommen, die acht
  bisherigen Dateien entfernt und die Strukturprüfungen AK21–AK23 in
  `test/abnahme/struktur_test.dart` ergänzt; alle acht entfernten Dateien sind
  in `test/REGRESSION.md` mit 18 Tabellenzeilen zugeordnet:
  `sentry_ap1_einbindung_und_schluessel_test.dart`,
  `sentry_ap1_datenschutz_optionen_test.dart`,
  `sentry_ap1_start_ohne_schluessel_test.dart`,
  `sentry_ap1_startbildschirm_wie_zuvor_test.dart`,
  `sentry_ap2_fangstellen_melden_test.dart`,
  `sentry_ap2_internet_berechtigung_test.dart`,
  `sentry_ap2_kein_test_startet_sentry_test.dart` und
  `sentry_ap4_ohne_sitzungen_und_geraete_id_test.dart`. `sentry_kit.dart`,
  `test/fehlerberichte_test.dart` und `welten_ap2_alter_test.dart` bleiben
  erhalten. Gemessen: Die Suite läuft mit 14 grünen Tests (0 übersprungen) in
  rund 15–16 Sekunden (die acht früheren Dateien: 1 Minute 9 Sekunden).
- **AP6 – Regressionssuite Speichern** (Issue „Testsuite verschlanken“,
  umgesetzt): Die Abnahmetests zum Speichern, Laden, Neustart und zur
  Übernahme alter Spielstände liegen als `test/abnahme/speichern_test.dart`
  vor (12 Tests statt 22 in fünf entfernten Dateien): atomares Speichern mit
  Sicherung (AK1), Start aus der Sicherung bei abgeschnittener oder leerer
  Hauptdatei (AK2), 23 schnelle Änderungen ohne `await` bei hakendem Speicher
  (AK3), strikte Serialisierung ohne parallele Schreibzugriffe (AK4), robustes
  Laden bei falschen Feldtypen und ungültiger JSON-Struktur (AK5), Laden ohne
  oder mit unbekannter Version (AK6), kompletter Rundlauf ohne Lesekenntnisse
  mit Neustart sowie Neustart ohne Minispiel (AP9 AK31–AK32), Übernahme alter
  Spielstände ohne Welt-Struktur und komplett offline (Welten AP1 AK1–AK3).
  Die Rolle Test hat die Suite aus der (inzwischen entfernten) Vorlage
  `docs/testsuite/speichern_test.dart.txt` übernommen, dabei bei identischen
  Testnamen und Kopfkommentar eine `.tmp`-Race-Condition durch nicht
  abgewartete Altersabfrage-Speicherungen behoben sowie abgeschwächte
  Zusicherungen wiederhergestellt (u. a. Hut-Outfit nach Neustart,
  AK3-Bankeinzahlungen, AK4-Speicherblöcke, alle Sprachanleitungen, Abbruch
  mitten im Minispiel), die fünf bisherigen Dateien entfernt und die
  Strukturprüfungen AK18–AK20 in `test/abnahme/struktur_test.dart` ergänzt;
  alle fünf entfernten Dateien sind in `test/REGRESSION.md` zugeordnet.
- **AP5 – Regressionssuite Garderobe** (Issue „Testsuite verschlanken“,
  umgesetzt): Die Abnahmetests der Garderobe liegen in genau einer Suite,
  `test/abnahme/garderobe_test.dart` (13 Tests, nur Querformat in den
  Prüfgrößen 1280×800 und 1920×1200): gemeinsamer Durchspiel-Test über drei
  Geldstadt-Runden (HUD-Anzeige von Anfang an und nach jeder Runde, gesperrte
  Teile freundlich erklärt, Kappe ab 6 Sternen, Level-2-Feier ab 120 XP mit
  Rakete, Fanfare und Kosmo-Lob, Zauberhut anziehen, in der Spielwelt tragen
  und wieder ausziehen), UI-Prüfung mit Overflow und SafeArea (einschließlich
  Scrollen, Kacheln ≥ 64×64 dp und Figur links neben dem Panel), Golden-Ablauf
  ohne Fortschritt sowie alle Prüfungen der Reihe „Kopf“ (ein Kopf-Teil mit
  Wechsel und Neustart, gesperrt bleibt gesperrt mit und ohne angelegtem
  Zauberhut, Altstand mit mehreren Kopf-Teilen in zwei Reihenfolgen, Kopfzeile
  ohne Kleiderbügel-Feld und Abstände ≥ 12 dp ohne Scrollen). Eine weitere
  Garderoben-Funktion liegt bereits in `minispiele_test.dart` (AP3: dasselbe
  gesperrte Teil zweimal angetippt – Kosmo spricht den Hinweis beide Mal) und
  wird nicht wiederholt. Vier frühere Dateien mit 25 Tests sind zur Entfernung
  zugeordnet: `ap8_fortschritt_level_outfit_test.dart`,
  `ui_ap3_charakter_test.dart`, `ui_ap3_charakter_golden_test.dart` und
  `ui2t2_ap7_garderobe_kopf_test.dart`; `test/REGRESSION.md` listet jede mit
  dem verbleibenden Test (14 Tabellenzeilen). Entfallen sind sechs Tests im
  Hochformat, neun doppelte Geldstadt-Runden über fünf Durchläufe, getrennte
  UI-/SafeArea-Läufe je Prüfgröße und die nebenbei gemachten Bildschirmfotos.
  Unter `docs/testsuite/garderobe_test.dart.txt` liegt eine byte-identische
  Vorlage der Suite für die Rolle Test (gleicher Weg wie in AP2–AP4: verwirft
  die Factory Änderungen der Entwicklung im Abnahme-Ordner, kopiert die Rolle
  Test die Suite aus der Vorlage und entfernt die vier alten Dateien). Gemessen
  auf dem Entwicklungs-Rechner: Die Suite braucht rund 29 Sekunden (die vier
  früheren Dateien: 1 Minute 43 Sekunden). Keine Änderung an Produktivcode oder
  Unit-Tests; offen sind die Bereiche Speichern und Fehlerberichte (AP6–AP7)
  und die Runner-Laufzeiten (AP8).
- **AP4 – Regressionssuite Bank** (Issue „Testsuite verschlanken“, umgesetzt):
  Die Abnahmetests der Bank liegen in genau einer Suite,
  `test/abnahme/bank_test.dart` (23 Tests, nur Querformat in den Prüfgrößen
  1280×800 und 1920×1200): UI-Prüfung mit Overflow und SafeArea bis nach der
  Sparziel-Feier, Durchspielen der Bank (Einzahlen, Sparziel-Feier mit drei
  Sternen, Jingle und Kosmos Lob bei blockierter Bank, Sparabenteuer starten
  und zurück), 12-dp-Abstände im Golden-Ablauf vor und nach Einzahlung,
  Sparziel-Feier im Golden-Ablauf, knapper Platz mit Systemleisten und vollem
  Geldsack (7,65 €) sowie die aus `ui2t2_ap8_bank_hud_kisten_test.dart`
  mitgenommenen Prüfungen zum XP-Chip im HUD (erster Start, Level-Feier,
  fortgeschrittener Spielstand, nach einer Runde) und zum Kisten-Raster in
  „Münzen sortieren“ (Runde 1 mit drei und Runde 2 mit vier Kisten/Fächern in
  einem Lauf, nach falschem Zug, knappes Querformat mit Systemleisten) samt
  vier Gegenproben. Vier weitere Bank-Funktionen liegen bereits in
  `orte_test.dart` (AP2: Kosmo mit mehrzeiligem Hinweis in der Bank, großes
  Sparschwein mit Sparziel-Anzeige) und `minispiele_test.dart` (AP3: echtes
  Sparziel feiern, nachgeholte Feier beim Betreten, Einzahlung über
  Ortswechsel, Zwei-Finger-Einzahlung mit Neustart) und werden nicht
  wiederholt. Drei frühere Dateien mit 35 Tests sind zur Entfernung zugeordnet:
  `ui_ap4_bank_test.dart`, `ui_ap4_bank_golden_test.dart` und
  `ui2t2_ap8_bank_hud_kisten_test.dart`; `test/REGRESSION.md` listet jede mit
  dem verbleibenden Test (25 Tabellenzeilen). Entfallen sind sieben Tests im
  Hochformat, die doppelten Golden-/AK5-Bank-Läufe je Prüfgröße, die doppelten
  Runde-1-Kisten-Läufe und die acht nebenbei gemachten Bildschirmfotos. Unter
  `docs/testsuite/bank_test.dart.txt` liegt eine byte-identische Vorlage der
  Suite für die Rolle Test (gleicher Weg wie in AP2/AP3: verwirft die Factory
  Änderungen der Entwicklung im Abnahme-Ordner, kopiert die Rolle Test die
  Suite aus der Vorlage und entfernt die drei alten Dateien). Gemessen auf dem
  Entwicklungs-Rechner: Die Suite braucht rund 35 Sekunden (die drei früheren
  Dateien: rund 64 Sekunden). Keine Änderung an Produktivcode oder Unit-Tests;
  offen sind die Bereiche Garderobe, Speichern und Fehlerberichte (AP5–AP7)
  und die Runner-Laufzeiten (AP8).
- **AP3 – Regressionssuite Minispiele** (Issue „Testsuite verschlanken“,
  umgesetzt): Die Abnahmetests der drei Minispiele („Münzen sortieren“,
  „Einkaufen“, „Sparabenteuer“) liegen in genau einer Suite,
  `test/abnahme/minispiele_test.dart` (34 Tests, nur Querformat): je
  Minispiel das Durchspielen mit Anleitung (Bild-Demo und Vorlesen) und
  Belohnung sofort, der freundliche Fehler – jetzt mit dem zweimal gemachten
  selben Fehler, den Kosmo beide Mal ansagt –, Kosmo mit mehrzeiligem Hinweis
  (gemeinsame Prüfung `pruefeCompanionFrei`) und die UI-Prüfung mit Overflow
  und SafeArea in den Prüfgrößen 1280×800 und 1920×1200, dazu der Stand der
  Vergleichsbilder (Kisten in einer Reihe, Kosmo-Fläche frei, Rest-Betrag
  lesbar), die Auswahl-Karte im Ort und der Zug einer Münze mit zwei Fingern
  (eine Zahlung). Vier Tests gehören zu Bereichen, deren Dateien ihre
  Kriterien trugen: die Sparziel-Feier und die Einzahlung der Bank sowie der
  wiederholte Hinweis in der Garderobe – die Suiten der Bank (AP4) und der
  Garderobe (AP5) dürfen sie nicht wiederholen. Acht frühere Dateien mit 103
  Tests sind entfernt: `ap5_minispiel_geldstadt_test.dart`,
  `ap6_minispiel_einkaufsladen_test.dart`, `ap7_minispiel_sparabenteuer_test.dart`,
  `ui_ap2_minispiele_test.dart`, `ui_ap2_minispiele_golden_test.dart`,
  `kosmo_ap2_minispiele_test.dart`, `ziehen_ap5_ein_finger_test.dart` und
  `kosmo_ap10_wiederholter_tipp_test.dart`; `test/REGRESSION.md` listet jede
  mit dem verbleibenden Test. Entfallen sind 38 Tests im Hochformat, die
  Zählung je Viewport und Phase sowie die nebenbei gemachten Bildschirmfotos.
  Unter `docs/testsuite/minispiele_test.dart.txt` liegt eine byte-identische
  Vorlage der Suite für die Rolle Test (gleicher Weg wie in AP2: fehlt die
  Suite im Branch, kopiert die Rolle Test sie aus der Vorlage und entfernt
  die alten Dateien); die Vorlage der Orte-Suite ist nach ihrer Übernahme
  entfernt. Gemessen auf dem Entwicklungs-Rechner: Die Suite braucht rund
  45 Sekunden (die acht früheren Dateien: rund 4 Minuten 15 Sekunden). Keine
  Änderung an Produktivcode oder Unit-Tests; offen sind die Bereiche Bank,
  Garderobe, Speichern und Fehlerberichte (AP4–AP7) und die Runner-Laufzeiten
  (AP8).
- **AP2 – Regressionssuite Orte** (Issue „Testsuite verschlanken“, umgesetzt,
  Nachbesserung in PR #77): Die Abnahmetests der Orte liegen in genau einer
  Suite, `test/abnahme/orte_test.dart` (17 Tests, nur Querformat, in den
  Prüfgrößen 1280×800 und 1920×1200): Spielwelt-Übersicht (jeder Ort der
  Registry als Kachel, Ortskacheln im Entwurfsaufbau, UI-Prüfung mit Overflow
  und SafeArea, Durchspielen, Zusatz-Ort aus der Registry, Stand des
  Vergleichsbilds) und die Orte selbst (Kosmo mit mehrzeiligem Hinweis
  verdeckt nichts; Startkarte und Haus-Knopf – in der Bank auch das große
  Sparschwein mit Sparziel und die Münze – bleiben antippbar). Fünf frühere
  Dateien mit 47 Tests sind entfernt: `ap3_spielwelt_orte_test.dart`,
  `kosmo_ap1_orte_test.dart`, `ui2t2_ap2_ortskacheln_test.dart`,
  `ui_ap1_spielwelt_test.dart`, `ui_ap1_spielwelt_golden_test.dart`.
  `test/REGRESSION.md` listet jede mit dem verbleibenden Test, der
  Kopfkommentar der Suite jede Funktion mit ihrem Testnamen. Entfallen sind
  Hochformat-Prüfungen (die App läuft fest im Querformat), Doppelte (z. B.
  „Durchspielen im Querformat“) und die nebenbei gemachten Bildschirmfotos
  (das Foto je Screen macht seit AP1 der normale Lauf); die Kosmo-Messung
  läuft über die gemeinsame Prüfung `pruefeCompanionFrei` aus
  `test/helfer/companion_pruefung.dart`. Die byte-identische Vorlage der
  Suite unter `docs/testsuite/orte_test.dart.txt` war der Übergabeweg an die
  Rolle Test (der Commit des ersten Laufs zu PR #77 nahm die Dateien der
  Entwicklung im Abnahme-Ordner nicht auf) und ist nach der Übernahme
  wieder entfernt. Gemessen auf dem
  Entwicklungs-Rechner: Die Suite braucht rund 30 Sekunden (die fünf
  früheren Dateien: rund 70 Sekunden). Keine Änderung an Produktivcode oder
  Unit-Tests; die übrigen Bereiche (AP3–AP7) und die Runner-Laufzeiten (AP8)
  sind noch offen.
- **AP1 – Tag `langsam` und eine Auflösung je Screen** (Issue „Testsuite
  verschlanken“, umgesetzt): `dart_test.yaml` deklariert das Tag `langsam`.
  Der normale Lauf `flutter test --exclude-tags langsam` enthält je Screen
  genau einen Bildschirmfoto-Vergleich, in der Auflösung der Zielgeräte
  (1920×1200, `aufloesungNormal` in `test/helfer/pruefgroessen.dart`): die
  Start-Screens, Garderobe, Ort Geldstadt, die drei Minispiele, Bank mit
  Sparziel-Feier, Belohnung und Level-Feier in `test/ui/goldens_test.dart`
  und die Spielwelt in `test/ui/welt_screen_ui_test.dart` – zusammen mit
  einem Foto je Ort und Minispiel im Viewport `quer_1920x1200`. Alle
  weiteren Auflösungen tragen `@Tags(['langsam'])` und liegen im neuen
  Ordner `test/langsam/` (außerhalb von `test/abnahme`, der Abnahme-Befehl
  bleibt unverändert): `goldens_langsam_test.dart` vergleicht je Screen das
  Golden in 1280×800, `kosmo_fotos_langsam_test.dart` schreibt die Fotos der
  Orte und Minispiele in den drei weiteren Viewports. Sie laufen nur im
  langsamen Lauf `flutter test --tags langsam`. **Neue Vergleichsbilder:**
  `bank_feier_quer_1920x1200.png` und `levelup_feier_quer_1920x1200.png`
  (die Feiern hatten bisher nur ein Golden in 1280×800; erzeugt mit
  `flutter test --update-goldens`, unveränderter App-Code) – unter
  `test/ui/goldens/` liegen damit 24 Dateien, jeder Screen in beiden
  Prüfgrößen genau einmal verglichen. Gemeinsame Weg-Helfer für beide
  Läufe: `startBegruessungOeffnen` und `ortGeldstadtOeffnen` in
  `test/ui/helpers/spiel_oeffnen.dart`; die Minispiel-Liste der Kosmo-Tests
  steht in `test/ui/helpers/minispiel_faelle.dart`. Keine Änderung an
  Produktivcode, Unit-Tests (unverändert, ohne Tag) oder Abnahmetests.
  Gemessen auf dem Entwicklungs-Rechner (2 Kerne, Parallelität 2): Der
  langsame Lauf `flutter test --tags langsam test/langsam` braucht für
  seine 30 Tests rund 2 Minuten Testzeit – so viel kehrt in den normalen
  Lauf nicht mehr ein; die Layout-Regeln der Kosmo-Tests laufen weiter in
  allen vier Viewports. Die Runner-Zeiten beider Befehle sind noch nicht
  gemessen, die Regressionssuites je Bereich (AP3–AP7) und der README-
  Abschnitt „Laufzeiten der Testsuite“ (AP8) noch nicht umgesetzt.
- **AP11 – Negativer Betrag mit Minuszeichen** (Issue „Spielstand sicher
  speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt):
  `Geld.anzeigen` in `lib/core/money/money.dart` – die eine Formatstelle
  für alle Euro-Beträge der App (HUD, Bank, Warenpreise, Kassen- und
  Rest-Zähler der Minispiele, Belohnung) – rechnet das Vorzeichen jetzt vom
  Betrag getrennt: Null und positive Beträge formatieren sich unverändert
  („2,50 €“), negative tragen das Minuszeichen vor dem Betrag („-12,50 €“,
  „-1,00 €“) und behalten es auch unter einem Euro („-0,50 €“). Vorher waren
  negative Beträge falsch: Unter einem Euro fehlte das Minus („0,50 €“
  statt „-0,50 €“), und weil Darts `%` nie negativ wird, stimmte der
  Cent-Teil nicht (`-1` → „0,99 €“, `-123456` → „-1234,44 €“); nur ein
  Betrag mit 50 Cent Rest sah zufällig richtig aus. Im regulären Spiel kommen
  negative Beträge nicht vor (Einzahlen und Wechselgeld lehnen zu große
  Stücke ab, die Rest-Zähler zeigen nur Werte über null, Belohnungen sind
  feste positive Beträge) – betroffen war die Formatfunktion selbst, etwa
  bei einem Stand mit negativem Taschengeld aus der Datei. An Design, Layout,
  Spielablauf, Vergleichsbildern und Abhängigkeiten ändert sich nichts. Tests:
  `test/unit/kern_modell_test.dart`, Gruppe „Geld.anzeigen mit negativen
  Beträgen“ (vier Fälle: Minus vor dem Betrag, Minus auch unter einem Euro,
  kein Minus bei null und positiv, jeder negative Betrag entspricht seinem
  Gegenstück) und `test/unit/hud_test.dart` („HUD zeigt ein negatives
  Taschengeld mit Minuszeichen (AK22)“: Geld-Chip „-0,50 €“, bei 0 €
  „0,00 €“). Ohne die Korrektur sind drei der vier Format-Tests rot
  (`0,50 €`, `0,99 €`, `-1234,44 €`). Offene Punkte aus diesem Issue: keine
  in der README – damit sind alle elf Arbeitspakete des Issues im Repo.
- **AP10 – Kosmo wiederholt denselben Tipp** (Issue „Spielstand sicher
  speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt): Macht
  das Kind denselben Fehler zweimal hintereinander, bleibt der Tipp in
  Kosmos Blase derselbe – bisher verglich `Companion` nur den Text und
  schwieg beim zweiten Mal. Jetzt steuert Kosmo über eine Ereignis-Nummer:
  `Companion` hat den optionalen Parameter `ereignisNr` und liest den
  Hinweis bei jedem neuen Ereignis vor – bei anderem Text oder, bei
  gleichem Text, bei neuer Nummer. Die auslösenden Stellen zählen ihre
  Fehler fortlaufend: Die drei Minispiele geben ihre Zählung der
  Fehlversuche über `MinigameRahmen(kosmoEreignisNr:)` und
  `CompanionFlaeche` weiter (Münzen sortieren, Einkaufen, Sparabenteuer),
  die Garderobe zählt in `_kosmo` (`ankleide_screen.dart`: gesperrtes
  Teil angetippt). Ohne Nummer (Begrüßungen, Anleitungen) gilt weiter der
  Textvergleich; ein Neuaufbau ohne neues Ereignis bleibt stumm; ein neuer
  Text bei gleicher Nummer (der Tipp weicht der Anleitung) wird wie bisher
  vorgelesen. An Design, Layout, Spielablauf, Sternevergabe und
  Vergleichsbildern ändert sich nichts. Die Ansage startet auch bei
  identischem Text neu, weil die Sprachausgabe vor jedem `speak` die
  laufende Ausgabe stoppt (`tts_speech.dart`); hörbar ist das nur auf dem
  Gerät. Keine neue Abhängigkeit. Tests mit dem aufzeichnenden Sprach-Fake
  (`sprache.aufrufe`): `test/unit/widgets_test.dart`, Gruppe
  `gruppeKosmoWiederholung` (fünf Fälle: derselbe Tipp mit steigender
  Nummer zweimal vorgelesen, neuer Text bei gleicher Nummer, Text und
  Nummer zusammen genau einmal, Neuaufbau ohne Ereignis bleibt stumm, ohne
  Nummer weiter Textvergleich) und ein Garderobe-Ablauf in `gruppeAnkleide`
  (gesperrtes Teil zweimal angetippt → Erklärung zweimal);
  `test/unit/minispiele_test.dart`, je Minispiel ein Ablauf in der Gruppe
  „Freundliche Fehler“ (dieselbe falsche Zuordnung, zweimal zu viel
  Wechselgeld, dieselbe zu große Münze → Tipp zweimal, danach richtig
  weiter). Gegenprobe gemacht: Mit dem alten Textvergleich werden der
  Kosmo-Fall und der Garderobe-Fall rot (1 statt 2 Ansagen). Auf diesem
  Stand grün gemessen: `flutter analyze`, alle sieben Dateien unter
  `test/unit`, alle Dateien unter `test/ui` (inklusive aller Goldens),
  `test/fehlerberichte_test.dart` und die Abnahmetests mit
  Kosmo-Sprachausgabe (`kosmo_ap1_orte`, `kosmo_ap2_minispiele`,
  `ap4_begleitfigur_sprache`, `ap5`–`ap7`, `ui_ap2_minispiele`) sowie die
  drei Spielstand-Dateien (`speichern_ap1`, `speichern_ap2`, `laden_ap3`);
  die ganze Suite lief im Factory-Lauf bis auf den bekannten
  lastabhängigen Test `speichern_ap2_serialisiert_test` grün (Abschnitt
  „`flutter test` läuft die Testdateien mit Parallelität 2“). Offen
  (eigenes Paket): negativer Betrag mit Minuszeichen (AP11).
- **AP9 – Große Bilder in Anzeigegröße dekodieren** (Issue „Spielstand
  sicher speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt):
  Neue Datei `lib/ui/widgets/anzeige_bild.dart`: `anzeigeBildQuelle` und
  `anzeigeBild` liefern ein `ResizeImage` über dem `AssetImage` – Zielgröße
  ist die Anzeige-Box in dp × Device-Pixel-Ratio des Geräts
  (`anzeigeGroesse`), gedeckelt auf die Originalgröße der Datei, mit
  erhaltenem Seitenverhältnis (`ResizeImagePolicy.fit`, kein Upscaling).
  Eingesetzt an den beiden großen Stellen: `CharacterView` dekodiert jede
  seiner bis zu neun Ebenen (600×840 px) in der Größe des Figuren-Rahmens
  (`size`), `WeltraumHintergrund` die Grafik `weltraum.jpg` (2400×2400 px)
  als Quadrat über der längeren Screen-Seite (`BoxFit.cover` bleibt). Alle
  übrigen Grafiken (Münzen, Scheine, Waren, Symbole, Kosmo, Orte) sind
  unverändert `Image.asset`. Wirkung, Beispiel 1920 × 1200 px: Der
  Hintergrund dekodiert zu 1920 × 1920 px statt 2400 × 2400 px (rund 14 MB
  statt 22 MB), eine Ebene der Erstellungs-Vorschau (250 dp) bei DPR 1,5 zu
  268 × 375 px statt 600 × 840 px (0,4 MB statt 1,9 MB, je Ebene). Die
  Größe ist je Verwendungsort fest (keine Neudekodierung je Frame);
  dieselbe Grafik in derselben Größe teilt einen Cache-Schlüssel. Steht
  eine Figur einmal größer als ihre Datei, wird sie in Originalgröße
  dekodiert und erst beim Zeichnen skaliert – wie bisher. Keine neue
  Abhängigkeit. **Vergleichsbilder:** Die Dekodierung in Anzeigegröße
  skaliert anders als das bisherige Verkleinern beim Zeichnen, deshalb sind
  alle 22 Goldens unter `test/ui/goldens/` neu erzeugt (im Vergleichsmodus
  grün; Details siehe „Stand der Goldens“). Tests: `test/unit/widgets_test.dart`,
  Gruppe `gruppeAnzeigeBild` – neun Fälle, darunter echt dekodierte Größen
  im Test-Runner (klein wie angezeigt, nie über dem Original) und die
  Originalgrößen der Dateien. Als überholt gemeldet (Rolle Test):
  `test/abnahme/grafiken_ap8_ungenutzte_grafiken_test.dart` – der Test
  erkennt die Charakter-Ebenen nur als `AssetImage` nach Dateinamen; seit
  AP9 sind sie `ResizeImage` (AK18), darum findet er sie nicht mehr. Offen:
  Die Schärfe auf dem Fire HD 10 prüft der Owner auf dem Gerät (Kriterium
  20, manuell; Punkt 5 der Stichprobe). Offen (eigene Pakete): Kosmo
  wiederholt denselben Tipp (AP10), negativer Betrag mit Minuszeichen
  (AP11).
- **AP8 – Ungenutzte Grafiken entfernen** (Issue „Spielstand sicher
  speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt): Die
  Schein-Grafiken für 50, 100 und 200 € (`assets/images/schein_50.png`,
  `schein_100.png`, `schein_200.png`, zusammen 1.245.209 Bytes) sind aus dem
  Projekt entfernt. Das Spiel kennt nur die Scheine 5, 10 und 20 €
  (`Geld.scheinwerte`); `GeldStueckWidget` setzt den Dateinamen aus dem
  Cent-Wert zusammen und hat die drei Dateien nie angefordert – in `lib/`
  und `test/` gab es keine weitere Fundstelle. An `pubspec.yaml` ändert
  sich nichts: Sie bündelt den Ordner `assets/images/` als Ganzes, die
  einzelnen Dateien stehen dort nicht. `assets/images/symbole/` bleibt und
  bleibt eingetragen, weil die 26 Symbole über `SymbolBild` in der ganzen
  App im Einsatz sind (Zurück-Knopf, Stern, Vorlesen …) – der Auftrag nennt
  die Entfernung nur „sofern nirgends verwendet“. An App, Design,
  Spielablauf und Vergleichsbildern ändert sich nichts; keine neue
  Abhängigkeit. Tests in `test/unit/services_test.dart`, Gruppe „Gebündelte
  Grafiken ohne verwaiste Scheine (AP8, AK16)“ (drei Fälle: jedes der elf
  Geldstücke zeigt eine im Projekt liegende Datei, und im Projekt liegen
  genau die Schein-Grafiken, die das Spiel anfordert; die drei ungenutzten
  Scheine fehlen im Projekt und in `pubspec.yaml`, der Ordner ist weiter
  gebündelt; unter `assets/images/symbole/` liegt genau eine Datei je
  Symbol). Gegenprobe gemacht: eine zurückkopierte `schein_50.png` macht
  zwei der drei Tests rot. Hinweis für lokale Läufe: `flutter test` räumt
  eine gelöschte Grafik nicht aus einem schon vorhandenen
  `build/unit_test_assets/` – nach dem Löschen von Assets dieses
  Verzeichnis einmal löschen, sonst testet man gegen die alte Kopie. Nicht
  im Auftrag und daher unverändert: Auch `medaille.png`, `pokal.png` und
  `stern.png` unter `assets/images/` haben keine Fundstelle in `lib/` oder
  `test/` (als Hinweis an die Spezifikation gemeldet). Offen (eigene
  Pakete): Bilder in Anzeigegröße dekodieren (AP9), Kosmo wiederholt
  denselben Tipp (AP10), negativer Betrag mit Minuszeichen (AP11).
- **AP7 – Hochformat-Prüfungen entfernen** (Issue „Spielstand sicher
  speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt): Die App
  läuft fest im Querformat (`main.dart`), darum prüft die Testsuite nicht
  mehr gegen Hochformat-Größen. `test/helfer/pruefgroessen.dart` enthält nur
  noch die beiden Querformat-Prüfgrößen 1280×800 und 1920×1200 (Konstanten
  `querKlein`, `querGross`); alle Nutzer (`zielAufloesungen`, Screen-Prüfer,
  UI- und Unit-Tests) laufen damit nur noch im Querformat, die Querformat-
  Prüfungen sind unverändert erhalten. Die 20 Hochformat-Goldens unter
  `test/ui/goldens/` sind entfernt; die Sparziel-Feier und die Level-Feier
  haben statt ihres 800×1280-Bildes je ein neues Golden in 1280×800. Die
  Hochformat-Zweige in den UI-Tests der Entwicklung (Garderobe,
  Charakter-Erstellung, Bank, Kosmo-Fläche der Minispiele) und die auf
  800×1280 festgelegten Einzeltests sind entfallen bzw. auf 1280×800
  umgestellt. An App, Design und Spielablauf ändert sich nichts; keine
  neue Abhängigkeit. Als überholt gemeldet (Rolle Test):
  `test/abnahme/ui2t2_ap1_screen_pruefer_test.dart` (verlangt vier
  Prüfgrößen samt Hochformat) und `test/abnahme/ui2t2_ap10_goldens_test.dart`
  (verlangt die Feier-Goldens in 800×1280). Nicht Teil des Pakets und
  unverändert: Prüfhelfer `test/helfer/companion_pruefung.dart` samt den
  Kosmo-Tests `minispiele_kosmo_frei_test.dart`/`orte_kosmo_frei_test.dart`
  (eigene Viewports, darunter Hochformat) sowie die Abnahme-Tests mit eigenen
  festen Größen.
- **AP6 – Doppelte Testprüfungen zusammenlegen** (Issue „Spielstand sicher
  speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt): In der
  Suite der Entwicklung wird jeder Screen genau einmal verglichen, und die
  Vergleichsbilder liegen im ganzen Projekt nur unter `test/ui/goldens/`.
  Der Ort Geldstadt (`minispiel_auswahl_*`) stand bisher nur in der
  Abnahme-Suite – dort die ganze Orts-Ansicht, in `test/ui` nur die einzelne
  Auswahl-Karte; seine vier Vergleichsbilder sind byte-identisch nach
  `test/ui/goldens/` übernommen und ersetzen dort die Karten-Aufnahme
  (`test/ui/goldens_test.dart` öffnet den Ort jetzt über den echten Ablauf:
  App starten, Charakter anlegen, Kachel antippen; Vergleich im
  Compare-Modus ohne Neu-Erzeugen grün). Die Spielwelt vergleicht weiter
  `test/ui/welt_screen_ui_test.dart` (`welt_*`), die Garderobe
  `test/ui/goldens_test.dart` (`charakter_*`) – damit sind es 42 Goldens,
  jeder Screen in jeder Prüfgröße einmal. Struktur-Test in
  `test/ui/goldens_test.dart`: kein zweiter Golden-Ordner und keine PNG
  unter `test/` außerhalb von `test/ui/goldens/` (in der Suite der
  Entwicklung), jede Golden-Datei gehört zu genau einem laufenden Vergleich
  der Entwicklung, keine Golden-Referenz ins Leere, und kein Test der
  Entwicklung startet ein Programm mit dem Argument `analyze` (Gegenprobe
  gemacht: eine zusätzliche PNG ohne Vergleich, eine PNG außerhalb von
  `test/ui/goldens` und ein Probe-Test mit `Process.run(… 'analyze' …)`
  wurden jeweils gemeldet; alle drei Proben sind wieder entfernt). Die Rolle
  Test hat im selben Pull Request den Abnahme-Test
  `ui2_analyze_ohne_befunde_test.dart` (er startete `flutter analyze` als
  Prozess) und die 34 Dateien unter `test/abnahme/goldens/` (AK12: 22
  byte-identische Doppelten der UI-Goldens, `spielwelt_*`/`charakter_*`
  zweiter Stand desselben Screens) mitsamt den doppelten Vergleichen in
  sieben Abnahme-Dateien (`ui_ap1_spielwelt_golden_test`,
  `ui_ap2_minispiele_golden_test`, `ui_ap3_charakter_golden_test`,
  `ui_ap4_bank_golden_test`, `ui_ap5_belohnungen_golden_test`,
  `ui2t2_ap10_goldens_test`, `sentry_ap1_startbildschirm_wie_zuvor_test`)
  entfernt – Ablauf, Layout-Messungen und Sentry-Prüfungen bleiben; neu sind
  ihre Struktur-Tests `test/abnahme/testsuite_ap6_kein_analyze_test.dart`
  (AK11) und `test/abnahme/testsuite_ap6_goldens_eine_stelle_test.dart`
  (AK12). Der frühere Zweit-Stand von Spielwelt (andere Frisur) und Garderobe
  („alles gesperrt“) ist seit dem Zusammenlegen nur noch über Widget-Prüfungen
  abgedeckt, nicht mehr pixelweise. An App, Design, Spielablauf und am Stand
  der Vergleichsbilder ändert sich nichts; keine neue Abhängigkeit. Offen
  (eigene Pakete): Hochformat-Prüfungen entfernen (AP7), Aufräumen
  (AP8–AP11).
  Nachtrag (Nachbessern zu Pull Request #68): `main` mit #66 (AP4 „Fortschritt
  je Welt und Ort anzeigen“) in den Branch gemergt. Die Konflikte saßen in
  dieser Änderungsliste (beide Einträge erhalten, dieser oben) und im
  Abnahme-Test `test/abnahme/ui_ap1_spielwelt_golden_test.dart`: Die
  Layout-Messungen der Planeten-Leiste aus #66 stehen jetzt vor dem
  Abschluss des Tests, der Golden-Vergleich bleibt heraus. Die fünf
  Abnahme-Goldens `spielwelt_*` und `levelup_feier_hoch_800x1280`, die #66
  noch neu erzeugt hatte, sind wie die übrigen Abnahme-Goldens entfernt
  (AK12 verlangt das Fehlen des Ordners); der Stand aus #66 liegt weiter in
  `test/ui/goldens/welt_*.png` und `levelup_feier_hoch_800x1280.png`. README
  und Doku-Kopf von `test/ui/goldens_test.dart` beschreiben den Stand nach
  dem Zusammenlegen (keine Abnahme-Goldens, kein Analyzer-Test). Prüfungen
  im Nachtrag: `flutter analyze` ohne Befund; `flutter test` über alle 78
  Testdateien grün (in acht Aufrufen, weil die Zehn-Minuten-Grenze je
  Befehl für einen Lauf nicht reicht; 0 fehlgeschlagen, 2 übersprungen –
  bestehende skip-Markierungen ohne Release-APK).

- **AP4 – Fortschritt je Welt und Ort anzeigen** (Issue „Sechs neue Welten …“,
  umgesetzt):
  In der Spielwelt-Übersicht (`lib/ui/screens/world/world_screen.dart`) steht
  unter der Kopfzeile eine horizontale Planeten-Leiste (`planeten_leiste`,
  `ListView.builder`) mit `PlanetenKarte` (`lib/ui/widgets/planeten_karte.dart`)
  und `FortschrittsRing` (`lib/ui/widgets/fortschritts_ring.dart`): ein
  durchgehender Kreisbogen (`CircularProgressIndicator`, ohne eigenen
  `CustomPainter`), gefüllt nach dem Anteil geschaffter Orte, in
  Planetenfarbe (`AppColors.planetFarbe`, leer `AppColors.ringLeer`,
  Ringbreite 8 dp, 600 ms Animation, `RepaintBoundary`), vollständig ohne
  Lesen erkennbar (0/3 bis 3/3). Die reinen Fortschrittsregeln liegen unter
  `lib/core/fortschritt/fortschritt_regeln.dart` (`geschaffteOrte`,
  `weltAbgeschlossen`, `weltAnteil`, `fuerOrt`). Geschaffte Ortskacheln
  (`AreaTile` in `lib/ui/widgets/area_tile.dart`) zeigen oben rechts ein grünes
  Häkchen (`Symbol.haken`, Key `ort_haken`) und darunter die erreichten Sterne
  (1–3, `Symbol.stern` / `Symbol.sternLeer`, Key `ort_sterne`), ohne Lesen
  erkennbar; der Fortschritt kommt aus dem lokal gespeicherten Spielstand und
  bleibt nach Neustart erhalten. Tests: `test/unit/fortschritt_test.dart`
  (Regeln, FortschrittsRing 0/3–3/3, AreaTile offen/geschafft, Übersicht +
  Neustart), `test/ui/welt_screen_ui_test.dart` (Planeten-Karte ≥ 48 dp,
  Abstände, Goldens `welt_*` aktualisiert), `test/ui/goldens_test.dart`
  (`levelup_feier_hoch_800x1280` aktualisiert). Nachbesserung nach dem
  Testlauf: `flutter analyze` war nur wegen zweier Lints in der neuen
  Abnahmetest-Datei `test/abnahme/welten_ap4_fortschritt_je_ort_test.dart`
  der Rolle Test rot; die Rolle Test hat sie bereinigt, `flutter analyze`
  ist ohne Ausschluss grün (`analysis_options.yaml` enthält weiter nur den
  Lint-Ausschluss `unintended_html_in_doc_comment`).
  Nachtrag (Nachbessern zu Pull Request #66): `main` mit #61 (AP4
  „Fehlerberichte ohne Sitzungen und Geräte-ID“) und #67 (AP5 „Eine Münze nur
  mit einem Finger ziehen“), beide aus dem Issue „Spielstand sicher speichern
  …“, in den Branch gemergt. Die Konflikte saßen beide Male nur in dieser
  Änderungsliste und sind so aufgelöst, dass alle Einträge erhalten bleiben
  (dieser oben, darunter #67 und #61); `lib/fehlerberichte.dart`,
  `lib/ui/widgets/game_drag_item.dart`, das App-Manifest und die Abschnitte
  Einleitung, Projektstruktur und „Konfiguration und Geheimnisse“ dieser
  README haben die Änderungen aus `main` ohne Konflikt übernommen.

- **AP5 – Eine Münze nur mit einem Finger ziehen** (Issue „Spielstand sicher
  speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt,
  unabhängig von den übrigen Paketen): `GameDragItem`
  (`lib/ui/widgets/game_drag_item.dart`) setzt am `Draggable` jetzt
  `maxSimultaneousDrags: 1`. Alle ziehbaren Geldstücke laufen über diesen
  Baustein – die Münzen der drei Minispiele, die Wechselgeld-Schublade und
  der Geldsack der Bank. Vorher startete ein zweiter Finger auf demselben
  Stück einen zweiten Zieh-Avatar; löste das Kind beide über der Kasse,
  zählte die Zahlung doppelt (die 2-€-Münze bezahlte 4 €), und am
  Sparschwein der Bank wanderte dieselbe Taschengeld-Münze zweimal ins
  Schwein. Jetzt entsteht bei zwei Fingern genau ein Avatar und das Ziel
  bekommt genau eine Übergabe – egal, ob der zweite Finger vor dem Ziehen
  oder während des Zugs aufsetzt, zuerst loslässt oder liegen bleibt; er
  löst nichts aus (kein Avatar, keine Meldung). Nach dem Loslassen ist das
  Stück wieder ganz normal ziehbar. An Design, Spielablauf, Layout und
  Goldens ändert sich nichts; keine neue Abhängigkeit. Das SDK (Flutter
  3.50.2, `drag_target.dart`) prüft die Grenze zweimal: beim Aufsetzen des
  Fingers und noch einmal beim Start des Zugs – deshalb ist auch der Fall
  abgedeckt, dass beide Finger aufsetzen, bevor einer zieht. Tests:
  `test/unit/widgets_test.dart`, Gruppe `gruppeZiehObjektEinFinger` (fünf
  Fälle am Baustein mit zwei Zeigern: beide Finger vor dem Ziehen → ein
  Avatar, eine Übergabe; zweiter Finger während des Zugs; erster Finger lässt
  los, das Stück verschwindet, der zweite liegt noch darauf; zweiter Finger
  hebt ohne zu ziehen; nach einem Zwei-Finger-Versuch wieder normal
  ziehbar), und `test/unit/minispiele_test.dart` (Einkaufsladen: 2-€-Münze
  mit zwei Fingern auf die Kasse – Display „2,00 €“, Rest „noch 0,50 €“,
  genau ein Münz-Klang, die Runde lässt sich normal abschließen; Bank:
  2-€-Münze aus dem Geldsack mit zwei Fingern ins Sparschwein – Kontostand
  „2,00 € / 5,00 €“, der Spielstand hat 2,00 € genau einmal verschoben).
  Helfer `zieheMitZweiFingern` (zwei `TestGesture` mit eigenen Zeigern) in
  `test/unit/minispiele_test.dart`. Ohne die Korrektur sind drei der fünf
  Baustein-Tests und alle drei Ablauf-Tests rot (zwei Avatare, doppelte
  Übergabe `[200, 200]`, 4,00 € statt 2,00 €). Offen (eigene Pakete):
  Testsuite zusammenlegen (AP6/AP7), Aufräumen (AP8–AP11).

- **AP4 – Fehlerberichte ohne Sitzungen und Geräte-ID** (Issue „Spielstand
  sicher speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt,
  unabhängig von AP1–AP3): `konfiguriereSentryOptions` in
  `lib/fehlerberichte.dart` schaltet die Sitzungsverfolgung des Pakets ab
  (`enableAutoSessionTracking = false`; der Paket-Standard ist an und
  verschickt bei jedem App-Start eine Sitzungsmeldung – für eine Kinder-App
  soll nur ein Absturz- oder Fehlerbericht den Weg zum Fehlerdienst finden).
  `sendDefaultPii` bleibt aus und die App setzt nirgends einen Nutzer: Es
  wird keine Nutzer-ID und keine Geräte- oder Installations-Kennung
  gesendet. Native Seite: `sentry_flutter` reicht beide Dart-Optionen an
  sein Android-SDK weiter (SDK-Verhalten, Version 10.7.0 unverändert); das
  App-Manifest enthält kein Meta-Data des Fehlerdienstes und die
  Gradle-Dateien kein Sentry-Plugin – dort steht jetzt nur ein Kommentar,
  das auch so zu lassen (kein `io.sentry`-Meta-Data, keine Berechtigung
  außer INTERNET). Absturz- und Fehlerberichte (inklusive nativer Abstürze
  und ANRs) bleiben voll erhalten, nur die Sitzungsmeldungen entfallen.
  README: Abschnitte Einleitung, Projektstruktur und „Konfiguration und
  Geheimnisse“ beschreiben jetzt ausdrücklich nur Absturz- und
  Fehlerberichte, keine Sitzungsverfolgung, keine Nutzer-/Geräte-/
  Installations-Kennung, keine persönlichen Daten. Tests in
  `test/fehlerberichte_test.dart`, Gruppe „Fehlerberichte ohne Sitzungen und
  Geräte-ID (AP4, AK7, AK8)“ (5 Fälle: Option ist false gegenüber dem
  Paket-Standard true; `starteApp` reicht die Optionen an genau einer
  Initialisierungsstelle; `sendDefaultPii` false plus Quelltext-Scan über
  `lib/` ohne `setUser`/`SentryUser`/`configureScope`/`bindToScope`; Datei-
  Scan über alle Manifest- und Gradle-Dateien unter `android/` ohne
  Sentry-Meta-Data, -Provider, -Plugin, -Block oder -Eigenschaft;
  README-Scan auf die drei Aussagen). Abnahmetest der Rolle Test:
  `test/abnahme/sentry_ap4_ohne_sitzungen_und_geraete_id_test.dart`.
  Keine neue Abhängigkeit, keine Änderung an der Oberfläche oder am
  Spielablauf. Offen (eigene Pakete): Testsuite zusammenlegen (AP6/AP7),
  Aufräumen (AP8–AP11).
  Nachtrag (Nachbessern zu Pull Request #61): `main` mit #62, #64 und #65
  (Altersabfrage, Spielstand-Version 2, Kosmo-Knopf) in den Branch gemergt;
  die Konflikte in `lib/fehlerberichte.dart` (Dateikopf: Datenschutz-Absatz
  jetzt mit Sitzungsverfolgung/keiner Nutzer-Kennung **und** Alter-Filter
  R9) und in dieser README (Projektstruktur-Zeile zu `fehlerberichte.dart`,
  Änderungenliste) sind so aufgelöst, dass beide Seiten erhalten bleiben.
  Die Abnahmetests unter `test/abnahme/` sind auf `main` bereits an die
  Altersabfrage angepasst (`alterBeantworten`/`alterSetzen`) und laufen mit
  diesem Branch grün; `lib/fehlerberichte.dart` setzt `beforeSend`-
  Alter-Filter und die AP4-Optionen (`enableAutoSessionTracking = false`,
  `sendDefaultPii = false`) an derselben Stelle.

- **AP3 – Alter später ändern** (Issue „Sechs neue Welten …“, umgesetzt):
  Rechts oben in der Spielwelt öffnet der neue Kosmo-Knopf (48 dp, Key
  `kosmo_knopf`, `lib/ui/widgets/kosmo_knopf.dart`) den Charakterbogen
  (`lib/ui/widgets/charakterbogen.dart`): derselbe `AltersDialog` im
  Änder-Modus – Kopf aus der eigenen Figur und dem Alter als großer Zahl
  (Key `charakterbogen_alter`), Kosmo sagt „Tippe dein neues Alter an.“
  (`KosmoTexte.alterAendern`, Text und Sprachausgabe), das bisherige Alter ist
  hervorgehoben, fünf Zahlenknöpfe 6–10 ohne Tastatur, nicht wegklickbar. Der
  Tipp auf eine Zahl speichert `GameState.alterSetzen` sofort (lokal,
  überlebt den Neustart), Kosmo bestätigt, „Los geht's!“ schließt den Bogen.
  Neu ist `GameState.schwierigkeit`: die Schwierigkeitswerte (A2) immer aus
  dem aktuellen Alter abgeleitet, nie gespeichert – ein Minispiel liest sie
  beim Start, nach einer Änderung gelten sofort die neuen Werte (ein laufendes
  Spiel behält seine bis zum Ende). Die drei bestehenden Minispiele lesen
  diesen Wert erst mit AP7; AP3 liefert die Quelle und prüft, dass jeder
  Minispiel-Screen nach der Änderung die neuen Werte aus demselben Spielstand
  bekommt. Tests: `test/unit/kern_modell_test.dart` (Gruppe „AP3 – Alter
  später ändern“: Werte nach `alterSetzen`, Neustart, Ablauf über den
  Kosmo-Knopf, alle drei Minispiel-Screens), `test/unit/widgets_test.dart`
  (Gruppe „Charakterbogen“: Layout in allen vier Prüfgrößen, kein
  Fehlerstil), `test/ui/welt_screen_ui_test.dart` (Kosmo-Knopf ≥ 48 dp,
  12 dp zum Garderoben-Knopf, Goldens `welt_*` neu erzeugt),
  `test/ui/goldens_test.dart` (Golden `levelup_feier_hoch_800x1280` neu
  erzeugt: Die Feier zeigt die Spielwelt darunter, jetzt mit Kosmo-Knopf);
  Helfer
  `test/helfer/alters_abfrage.dart` (`alterAendern`). Keine neuen
  Abhängigkeiten. Offen: Sprachdatei für `KosmoTexte.alterAendern` (Workflow
  `kosmo-stimme`, bis dahin Systemstimme); die drei bestehenden Minispiele
  lesen `GameState.schwierigkeit` erst mit AP7 (Paketplan). Prüfungen in
  diesem Lauf: `flutter analyze` ohne Befund; `flutter test test/unit test/ui
  test/fehlerberichte_test.dart` (Tests der Entwicklung) grün; die
  Abnahmetests dieses Issues (`welten_ap2_alter_test`) und alle Abnahmetests
  ohne Start-Ablauf grün. Der volle `flutter test` ist rot allein wegen 36
  Abnahmetest-Dateien unter `test/abnahme/` (Liste im Issue unter
  `abnahme_veraltet`, Lauf vom 8.12.; 17 der 53 Abnahmetest-Dateien laufen
  grün, alle Tests unter `test/unit`, `test/ui` und `test/fehlerberichte_test`
  grün): 34 Dateien tippen „Los geht's!“ bzw. legen einen Spielstand ohne Alter
  an und erwarten direkt die Spielwelt – seit AP2 fragt die App dort einmalig
  das Alter (R6) –; das betrifft auch die AP1-Abnahmetests dieses Issues
  (`welten_ap1_alten_spielstand_test`). `ui_ap1_spielwelt_golden_test` und
  `ui_ap5_belohnungen_golden_test` vergleichen zudem die Spielwelt bzw. die
  Level-Feier ohne den Kosmo-Knopf aus AP3; und `ui2t2_ap10_goldens_test` prüft
  in `AK17 Strenge`, dass jede PNG unter `test/abnahme/goldens/` einem
  vorhandenen Golden-Test gehört, und scheitert deshalb, solange jene vier
  überholten Golden-Tests (`ui_ap1`, `ui_ap2`, `ui_ap3`, `ui_ap5`) ausgeklammert
  sind. Die Dateien sind seit PR #64 unverändert; die Rolle Test passt sie an
  (Helfer `alterBeantworten`/`alterAendern` oder ein Alter im Spielstand), und
  die Spielwelt-Goldens `spielwelt_*` sowie `levelup_feier_*` unter
  `test/abnahme/goldens` müssen danach neu erzeugt werden.

- **AP2 – Alter erfassen und lokal speichern** (Issue „Sechs neue Welten …“,
  Einbindung der Bausteine aus AP2a in die Abläufe): Bei der
  Charaktererstellung fragt „Fertig – los geht's!“ zuerst Kosmo nach dem Alter
  (`zeigeAltersDialog`, 6–10 per Antippen, ohne Tastatur, nicht wegklickbar);
  die Wahl speichert `GameState.alterSetzen` sofort, dann legt die App den
  Spielstand an und fliegt in die Spielwelt. Ein vorhandener Spielstand ohne
  Alter (Altstand von vor dem Issue) startet in `AltersAbfrageScreen`
  (`/altersabfrage`, `lib/ui/screens/alters_abfrage/alters_abfrage_screen.dart`,
  Start-Route über `MuenzRaketeApp.startRouteFuer`): gleiche Karte, Kosmo liest
  die Frage per Sprachausgabe vor, „Los geht's!“ fliegt in die Spielwelt –
  beim nächsten Start ist das Alter gesetzt und die App startet direkt dort
  (genau einmal). Das Alter steht nur im lokalen Spielstand; der
  Fehlerbericht-Filter (AP2a) entfernt Alter-Schlüssel aus jedem Bericht.
  Tests: `test/unit/kern_modell_test.dart` (Gruppe „Altersabfrage im Start der
  App“), Helfer `test/helfer/alters_abfrage.dart` (`alterBeantworten`) für
  Ablauf-Tests. Die bestehenden Ablauf-Tests unter `test/unit` und `test/ui`
  beantworten die Abfrage bzw. setzen das Alter beim Anlegen des Spielstands.
  Abnahmetests früherer Pakete, die den alten Ablauf ohne Altersabfrage
  prüfen, sind überholt (siehe `abnahme_veraltet`). Sprachdateien für die
  neuen Kosmo-Sätze (`alterFragen`, `alterBestaetigt`) fehlen noch: Sie erzeugt
  der Workflow `kosmo-stimme`; bis dahin spricht die Systemstimme.

- **AP2a – Alter speichern, Alterspicker, Alters-Dialog und
  Fehlerbericht-Filter** (Issue „Sechs neue Welten …“, Teil des Pakets AP2 –
  Alter erfassen und lokal speichern; lauffähiger Teil, die Einbindung in den
  Start-Ablauf folgt mit AP2b): `GameState.alterSetzen` (nur 6–10, sofort
  gespeichert und benachrichtigt; ungültige Werte und Wiederholungen
  ignoriert) – das Feld `alter` war seit AP1 schon Teil des Spielstands
  (Datei, Rundgang beim Laden). `lib/core/state/alter_stufe.dart` teilt das
  Alter in Altersstufen (6–7, 8–9, 10) und liefert das
  `SchwierigkeitsProfil` nach Annahme A2 (Beträge 1–5 / 1–10 / 1–20 €, 2 / 3 /
  4 Auswahlmöglichkeiten, 3–4 / 4–5 / 5–6 Runden, kein / leichter / spürbarer
  Zeitdruck) – die Minispiele lesen es ab AP7. Der `AltersPicker` zeigt fünf
  Zahlenknöpfe 6–10 in einer Reihe (je ≥ 72 dp, nur Antippen, kein Textfeld);
  der `AltersDialog` (`zeigeAltersDialog`) fragt mit Kosmo und Sprachausgabe
  („Wie alt bist du? Tippe auf deine Zahl.“), lässt sich ohne Wahl nicht
  wegklicken (kein Schließen neben der Karte, Zurück-Taste geblockt, kein
  Weiter-Knopf vor der Wahl), bestätigt die Wahl („Du bist 7. Ich passe die
  Spiele für dich an.“) und liefert das Alter. Beide sind gebaut und getestet,
  aber noch in keinen Ablauf eingehängt: Bei Charaktererstellung und beim
  einmaligen Nachfragen alter Spielstände erscheint der Dialog erst mit AP2b
  (er würde sonst alle bestehenden Start- und Abnahmetests ändern). Der
  Fehlerbericht-Filter (`filterFehlerbericht`, als `beforeSend` gesetzt)
  entfernt vor dem Senden Tags, Kontexte, Extras und Nutzerdaten-Felder mit
  den Schlüsseln alter/altersgruppe/age/agegroup (Groß-/Kleinschreibung und
  Trennzeichen egal) – das Alter verlässt das Gerät nie. Tests:
  `test/unit/kern_modell_test.dart` (Gruppe „GameState.alterSetzen“ und
  „Altersstufe und Schwierigkeitsprofil“), `test/fehlerberichte_test.dart`
  (Gruppen „istAlterSchluessel“, „filterFehlerbericht“,
  „konfiguriereSentryOptions mit Alter-Filter“), `test/unit/widgets_test.dart`
  (Gruppen „Alterspicker“ und „Alters-Dialog“). Keine neuen Abhängigkeiten.
  Offen: Für die zwei neuen Kosmo-Sätze (`KosmoTexte.alterFragen`,
  `alterBestaetigt`)
  gibt es noch keine vorgerenderte Sprachdatei (Workflow `kosmo-stimme`
  ausstehen; ohne Datei liest die Systemstimme vor). Nachtrag nach rotem
  Werks-Lauf (`flutter test` überschritt 25 min bei Test ~970 von ~1210):
  Die Ursache ist die Gesamtdauer der Suite (vor AP2a schon 26–31 min auf dem
  2-Kern-Runner, gemessen von Test und Entwicklung), nicht ein fehlschlagender
  Test. Die drei neuen Testdateien sind deshalb nach Projektregel in die
  Sammeldateien gezogen (`kern_modell_test`, `widgets_test`,
  `fehlerberichte_test`) – AP2a kostet damit keine zusätzliche Kompilierzeit;
  Testnamen und -inhalt sind unverändert. Ein eigener voller Lauf danach:
  19:51 min, 1209 bestanden, 2 übersprungen, 1 fehlgeschlagen – genau der
  bekannte lastabhängige Abnahmetest `test/abnahme/speichern_ap2_serialisiert_test.dart`
  (Rolle Test, früheres Paket: „Die Warteschlange wurde nicht abgearbeitet
  (1 von 24 fertig)“; allein grün, unter Volllast scheitert sein festes
  Warte-Budget – von Test selbst so untersucht). Die verbleibende
  Überschreitung liegt in den langen Abnahmedateien der Rolle Test und braucht
  ihre Entscheidung (Zeitgrenze der Factory erhöhen oder die langen Dateien
  schlanker machen).

- **AP1 – Nachbessern zu Pull Request #62** (kein neues Paket): Der rote
  Test des Factory-Laufs ist gefunden und belastet belegt – es ist ein
  Abnahmetest der Rolle Test, nicht die Anwendung:
  `test/abnahme/speichern_ap2_serialisiert_test.dart`, Test „AP2 – Schnelle
  Änderungen … 23 Speichervorgänge ohne await, der Speicher hakt“. Allein
  läuft die Datei grün (36 s); mit einer zweiten Testdatei parallel auf dem
  2-Kern-Runner scheitert er an seinem festen Budget (`warteBis`: 1500 ×
  Pump 40 ms + 10 ms echte Zeit): Nach `fortsetzen()` braucht jeder der 23
  Speichervorgänge dort rund 100 Durchläufe (je Vorgang drei Schreibzugriffe
  mit je 30 ms und fünf echte Dateizugriffe, deren Zustellung im 10-ms-Fenster
  unter Last 100–200 ms dauert), das Budget reicht für etwa 15. Die Anwendung
  ist unverändert; der Hinweis an die Rolle Test steht im Issue (Budget
  erhöhen oder zeitbasiert warten). Dazu die UI-Testdateien der Entwicklung
  zusammengelegt, damit `flutter test` weniger Kompilier- und Startvorgänge
  hat: `test/ui/goldens_test.dart` (alle 41 Goldens, Gruppen je früherer
  Datei) und `test/ui/design_system_test.dart` (Design-Tokens,
  `buildAppTheme`, Theme-Zentralität Kriterium 18); die sieben bisherigen
  Dateien (`bank_golden_test`, `belohnungen_golden_test`,
  `charakter_golden_test`, `minispiele_golden_test`,
  `start_screens_golden_test`, `theme_test`, `theme_zentralitaet_test`)
  sind entfernt, gleiche Tests, gleiche Goldens. Gemessen auf dem
  2-Kern-Runner: `flutter test` 26:44 min für 1188 Tests (1186 bestanden,
  2 übersprungen) – weiterhin über der Zeitgrenze der Factory; die Zeit
  liegt in den Abnahmedateien der Rolle Test (viele Screen-Abläufe mit
  10–30 s je Test und echte Datei-Ein-/Ausgabe mit Warteschleifen), die
  Entwicklung dort nicht kürzen kann.

- **AP2 – Alter erfassen und lokal speichern** (Issue „Sechs neue Welten …“,
  umgesetzt): Altersabfrage bei der Charaktererstellung und einmalig beim
  Start eines Spielstands ohne Alter (AltersAbfrageScreen), Speicherung über
  `GameState.alterSetzen`, Fehlerbericht-Filter ohne Alter. Noch offen: die
  Sprachdateien der neuen Kosmo-Sätze (Workflow `kosmo-stimme`).
- **AP1 – Alten Spielstand übernehmen** (Issue „Sechs neue Welten,
  Fortschritt je Welt, Raketenteile und Schwierigkeit nach Alter“,
  umgesetzt – Fortschrittsanzeige, Freischaltung, Rakete und Alter folgen
  mit AP2–AP6): Spielstand-Version 2 mit Welt-Struktur: `fortschritt` je
  Welt (`WeltId`, sieben Welten in fester Reihenfolge, `lib/core/welten/`)
  und Ort (`OrtFortschritt`: geschafft, 0–3 Sterne) sowie das Feld `alter`
  (noch ohne Eingabe, AP2). Migration 1 → 2 (`GameState.uebernimmAltenStand`):
  Ein Stand ohne Welt-Struktur – auch ganz ohne `version` (gilt jetzt als
  älteste Version 1) – bekommt die bisherige Welt als Welt 1; hat das Kind
  gespielt (XP oder Sterne > 0), zählen alle drei Orte als geschafft
  (1 Stern als Platzhalter – der alte Stand hat nicht aufgezeichnet, welches
  Minispiel gespielt wurde; Umsetzungsentscheidung, nichts wird dem Kind
  genommen), sonst bleibt alles offen. Alles andere bleibt unverändert. Die
  Übernahme passiert beim Laden im Speicher und ist wiederholbar (idempotent):
  Der Start schreibt nichts, die neue Form steht ab dem nächsten Speichern
  (jede Änderung) in der Datei. Die drei Minispiele melden ihren Ort über
  `gibBelohnung(welt:, ort:)` (Geldstadt, Einkaufsladen, Bank; IDs aus
  `Welt1Orte`) in demselben Speichervorgang wie die Belohnung, das beste
  Ergebnis je Ort bleibt. Tests: `test/unit/kern_modell_test.dart` (Gruppe
  „AP1 – …“: WeltId/Orte, OrtFortschritt, Übernahme Version 1 / ohne
  version / ungespielt / Version 2 / neuere Version, Widget-Tests App-Start
  mit Altstand inkl. Bank und Neustart ohne HTTP-Client, gespieltes
  Minispiel schreibt den Fortschritt); bestehende Versions-Tests auf
  Version 2 umgestellt. Keine neuen Abhängigkeiten. Abnahmetests der Rolle
  Test stehen noch aus.

- **AP3 – Laden robust machen und Version auswerten** (Issue „Spielstand
  sicher speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt,
  baut auf AP1 auf): `GameState.ausJson` und `Character.ausJson` werfen bei
  unerwarteten Feldtypen nicht mehr (bisher harte Casts wie
  `json['taschengeldCent'] as int?` – riss das Laden ab und die App blieb
  für immer auf dem Ladebildschirm). Neu `lib/core/safe_json.dart` mit
  typsicheren Feldhelfern (`alsInt`, `alsBool`, `alsString`, `alsEnum`,
  `alsMap`, `alsStringListe`): Fehlt ein Feld oder hat es einen anderen Typ,
  kommt der Standardwert des Felds – Zahlen 0, Flags false, Listen leer,
  Taschengeld 2,00 € und Sparziel 5,00 € (die Startwerte, wie bisher bei
  fehlenden Feldern), Charakter der Standard-Astronaut (nur bei kaputtem
  Feld; fehlt das Feld oder ist es `null`, beginnt wie bisher die
  Charaktererstellung). Defekte Felder werden vor dem Defaulten protokolliert
  (nur Feldname und Typ, nie den Wert). Das Feld `version` wird beim Laden
  ausgewertet: `GameState.aktuelleSpielstandVersion` (1, wird von `toJson`
  geschrieben), `versionAusJson` (fehlt das Feld oder ist es keine Zahl →
  aktuelle Version) und `migriereSpielstand` (kleinere Version durchläuft die
  Migrationstabelle `GameState.migrationen` – derzeit leer, Haken für
  künftige Formänderungen; fehlende Schritte werden übersprungen; größere
  Version bleibt unverändert und wird mit den dieser App bekannten Feldern
  geladen, unbekannte Felder fallen weg). Fehlt `version` oder hat es einen
  unbekannten Wert, lädt der Stand trotzdem, fehlende Felder werden ergänzt.
  `GameState.laden` liefert immer einen Stand: unlesbare Hauptdatei →
  Sicherung (DateiPersistenz, AP1), fehlerhafte Felder → Standardwerte, und
  wirft trotzdem etwas (z. B. die Persistenz selbst oder ein
  Migrationsschritt), fängt die neue Fangstelle in `laden` den Fehler
  (melden via `meldeFehler`, Standard-Spielstand = regulärer Erststart) –
  der Ladebildschirm wird in jedem Fall verlassen. Fangstellen damit 12 unter
  `lib/` (`game_state.dart` jetzt 2): Doc-Kommentar in
  `lib/fehlerberichte.dart` und Soll-Wert in `test/fehlerberichte_test.dart`
  angepasst. Tests: `test/unit/kern_modell_test.dart`, Gruppe „AP3“ (17
  Fälle: jedes Feld mit falschem Typ → Standardwert, gesunde Felder bleiben,
  Listen, Charakter-Fälle, Protokoll ohne Wert, `toJson`-Version,
  `versionAusJson`, leere Migrationstabelle, Migrationsschritte in
  Reihenfolge, neuere Version lädt, ohne `version` über Neustart; `laden` mit
  werfender Persistenz → Standard-Spielstand; drei Widget-Tests: App
  verlässt den Ladebildschirm bei defekten Feldern → Spielwelt mit 2,00 €,
  ohne `version` → Spielwelt, werfende Persistenz → Startbildschirm) und
  `test/unit/services_test.dart`, Gruppe „Robust laden mit echten Dateien
  (AP3, AK5, AK6)“ (Hauptdatei mit defekten Feldern lädt mit
  Standardwerten, ohne `version` lädt und die nächste Änderung schreibt
  Version 1, Widget-Test mit Dateisystem im Speicher → Spielwelt). Keine
  neue Abhängigkeit, keine Änderung an der Oberfläche, am Spielablauf oder am
  Dateiformat (Version 1 bleibt). Offen (eigene Pakete): Sentry ohne
  Sitzungen/Geräte-ID (AP4), Eine-Münze-ein-Finger (AP5), Testsuite
  zusammenlegen (AP6/AP7), Aufräumen (AP8–AP11).
- **AP2 – Speichern serialisieren** (Issue „Spielstand sicher speichern,
  Fehlerberichte schlanker, Tests schneller“, umgesetzt, baut auf AP1 auf):
  Alle Schreibvorgänge der Datei-Persistenz laufen über eine Warteschlange
  (`_warteschlange` in `DateiPersistenz`, eine Future-Kette) strikt
  nacheinander – auch wenn die Oberfläche Speicherungen ohne `await` direkt
  hintereinander startet (Sparabenteuer: Einzahlen und Belohnung; Bank:
  schnelles Einzahlen), schreiben nie zwei Vorgänge zugleich an Zwischen-,
  Sicherungs- und Hauptdatei. Neu in der Schnittstelle:
  `speichern(Map<String, Object?> Function() zustand)` – der Stand wird erst
  gelesen, wenn der Vorgang an der Reihe ist; `GameState._speichern` ruft
  jetzt `p.speichern(() => toJson())` (statt `save(toJson())`), `save(data)`
  bleibt als serialisierter Snapshot (`save(d) = speichern(() => d)`) für
  Tests und andere Aufrufer, `clear` reiht sich ebenfalls ein (kein
  ausstehender Vorgang legt die Dateien danach wieder an). Ein gescheitertes
  Glied reißt die Kette nicht: Sein Fehler geht über das zurückgegebene
  Future an den Aufrufer (`GameState._speichern` fängt und meldet wie bisher),
  die folgenden Vorgänge laufen weiter. Der `InMemoryPersistence`-Fake
  wertet den Callback sofort aus (keine Warteschlange, Verhalten wie `save`).
  Fangstellen unverändert (4 in `persistence.dart`, 11 unter `lib/`): Der
  `rethrow` liegt jetzt in `_schreibenAtomar`, dem Schreibvorgang hinter
  `save`/`speichern` – Doc-Kommentar in `lib/fehlerberichte.dart` und Text in
  `test/fehlerberichte_test.dart` angepasst. Tests in
  `test/unit/services_test.dart`, Gruppe „Speichern serialisieren (AP2, AK3,
  AK4)“: 21 schnelle Änderungen ohne await über `GameState` → Hauptdatei
  gültiges JSON mit dem neuesten Stand, nach `GameState.laden` komplett da;
  21 Speicherungen ohne await mit protokollierendem Decorator um
  `IoDateisystem` → nie zwei Schreibvorgänge gleichzeitig (Maximum 1);
  `speichern` liest den Stand erst zum Ausführungszeitpunkt (gesperrtes
  Schreiben, danach geänderter Stand landet in der Datei); gescheitertes
  Glied → Fehler beim Aufrufer, folgender Vorgang schreibt weiter;
  `clear` hinter ausstehenden Schreibvorgängen; Widget-Test mit Dateisystem
  im Speicher: nach 21 schnellen Änderungen und simuliertem Neustart zeigt
  die App den neuesten Stand (4,10 €, 21 Sterne). Keine neue Abhängigkeit,
  keine Änderung an der Oberfläche. Der statische Abnahmetest
  `test/abnahme/sentry_ap2_fangstellen_melden_test.dart` sucht nach
  `.save(`-Aufrufern unter `lib/` und findet keinen mehr, weil `GameState`
  jetzt `speichern` ruft (dem Entwurf folgend) – als überholt gemeldet, die
  Prüfung muss `speichern` einschließen. Offen (eigene Pakete): robustes
  Laden mit Feldstandardwerten und Version (AP3).
- **AP1 – Spielstand atomar speichern mit Sicherung** (Issue „Spielstand
  sicher speichern, Fehlerberichte schlanker, Tests schneller“, umgesetzt):
  `DateiPersistenz.save` schreibt den Stand nicht mehr direkt in die
  Hauptdatei, sondern in drei Schritten: Zwischendatei
  `muenzrakete_spielstand.json.tmp` vollständig schreiben und spülen →
  bisherige Hauptdatei als gültiges JSON prüfen und nur dann nach
  `muenzrakete_spielstand.sicherung.json` kopieren → Zwischendatei über die
  Hauptdatei umbenennen (atomar, gleiche Partition). Bricht die App beim
  Speichern ab, bleibt die Hauptdatei entweder der alte oder der neue Stand;
  die Sicherung hält den Stand vor dem letzten Speichern (ab dem zweiten
  Speichern, eine Generation). `load` liest die Hauptdatei und bei leerer,
  abgeschnittener, ungültiger oder fehlender Hauptdatei die Sicherung; erst
  wenn auch die unlesbar ist, startet die App regulär mit der
  Charaktererstellung. Eine kaputte Hauptdatei wird nie zur Sicherung
  kopiert (sonst würde nach dem Laden aus der Sicherung der nächste
  Speichervorgang den letzten guten Stand vernichten). `clear` entfernt
  Haupt-, Zwischen- und Sicherungsdatei. Neu `lib/core/services/
  dateisystem.dart`: `DateisystemPort` (`schreiben`, `lesen`, `kopieren`,
  `umbenennen`, `existiert`, `loeschen`) mit `IoDateisystem`; `DateiPersistenz`
  nimmt den Port als Konstruktor-Argument (produktiv `IoDateisystem`), Tests
  können einen protokollierenden Decorator zwischenschalten (Grundlage für
  das Prüfkriterium „nie zwei Schreibvorgänge gleichzeitig“ des Folgepakets
  AP2). Der Dateiname der Hauptdatei bleibt `muenzrakete_spielstand.json`,
  damit vorhandene Fortschritte weiter gefunden werden (die Spezifikation
  nennt `spielstand.json` als Annahme). Fangstellen: `persistence.dart` hat
  jetzt vier statt drei (`_leseSpielstand` meldet Lesefehler und liefert
  `null`, damit die nächste Stufe versucht wird) – Liste in
  `lib/fehlerberichte.dart` und Soll-Wert in `test/fehlerberichte_test.dart`
  angepasst, insgesamt 11 Fangstellen unter `lib/`. Tests in
  `test/unit/services_test.dart` (Gruppen „atomar speichern mit Sicherung“
  und „Fallback auf die Sicherung“): Zwischendatei weg, Hauptdatei gültig,
  Sicherung = vorheriger Stand nach zwei und drei Speicherungen; leere,
  abgeschnittene, ungültige und fehlende Hauptdatei → Sicherung; beide kaputt
  → `null`; hinterlassene Zwischendatei wird ignoriert und überschrieben;
  abgebrochenes Schreiben lässt Haupt- und Sicherungsdatei unberührt; `clear`
  entfernt alle drei; Widget-Test mit einem Dateisystem im Speicher: App
  startet mit der Sicherung in der Spielwelt (4,70 € im HUD) statt in der
  Charaktererstellung. Keine neue Abhängigkeit, keine Änderung an der
  Oberfläche. Offen (eigene Pakete): robustes Laden mit Feldstandardwerten
  und Version (AP3).
- **Eigene Symbole statt Material-Icons und keine Zeichnungen im Code**
  (umgesetzt, baut auf PR #45 auf): Alle `Icons.*` unter `lib/` sind durch
  das neue zentrale Widget `SymbolBild(Symbol.x, groesse: n)` ersetzt
  (`lib/ui/widgets/symbol_bild.dart`; Enum `Symbol` mit den 26 Dateien aus
  `assets/images/symbole/`, mehrteilige Namen lowerCamelCase: `sternLeer`,
  `pfeilRechts`, `pfeilRechtsAktion`). Das Widget gibt keine Farbe und keinen
  Tint vor; bisher mit Alpha 0,35 gedämpfte Platzhalter (Bezahl-Feld leer,
  Rückgeld-Feld leer, leeres Fach, nicht erreichte Schwierigkeitssterne)
  liegen in einer `Opacity` von 0,35. Umgestellt sind `BackCircleButton`,
  `PrimaryCtaButton`, HUD, Minispiel-Karte, Level-Feier, Belohnung, Kosmo
  „Vorlesen“, Start-Button, Welt, Ort-Rahmen, Bank, Ankleide,
  Charakter-Erstellung (Chip-Gruppen und Paletten nehmen `Symbol` statt
  `IconData`), Einkaufsladen, Geldstadt und Sparabenteuer; der CTA-Knopf der
  Sparziel-Feier nutzt `pfeilRechtsAktion`. `git grep "Icons\.\|CustomPainter"
  -- lib` findet nichts (ein Unit-Test in `test/unit/symbol_bild_test.dart`
  hält das fest). Tests: `test/ui` und `test/unit` suchen Sterne & Co. jetzt
  über `test/helfer/symbol_finder.dart` (`symbol(Symbol.stern)`,
  `bildOhneSymbol()`); `test/helfer/screen_pruefer.dart` behandelt Symbole
  wie früher Icons (Überlappungsprüfung ja, kein Block für die Abstandsprüfung
  – „Symbol in Knopf“ ist kein Befund). In `test/unit` liegen die
  Finder-Änderungen nach dem Merge von `main` in dessen vier Sammeldateien
  (die früheren Einzeldateien gibt es seit der Build-Reparatur nicht mehr):
  `gruppeAnkleide` und `gruppeCompanionFlaeche` in `widgets_test.dart`,
  `gruppeCompanion` in `services_test.dart`, `gruppeEinkaufsladenBezahlen`,
  `gruppeGeldstadtSortieren` und `gruppeSparabenteuer` in
  `minispiele_test.dart`; die Kosmo-Figur finden sie über `bildOhneSymbol()`
  (in der Leiste liegt seitdem auch das Lautsprecher-Symbol als Bild). Die 42
  Goldens in `test/ui/goldens/` sind neu erzeugt und zeigen die Symbole. Wie
  im Issue verlangt lädt
  `test/abnahme/ui_kit.dart` (`loeseBilderAuf`) jetzt auch Dekorationsbilder
  (`BoxDecoration.image`: Weltraum-Hintergrund, Podest, Konfetti) vor – analog
  zu `test/ui/helpers/ui_checks.dart`; außerdem reicht der `LayoutWaechter`
  dort jede Meldung an den bisherigen Handler weiter (vorher verschluckte er
  eine fehlgeschlagene `expect` und der Test lief in die Binding-Assertion
  bzw. das 10-Minuten-Timeout statt rot zu werden). Die Rolle Test hat die
  15 Abnahmetests auf `symbol(…)`/`bildOhneSymbol()` umgestellt, die 34
  Abnahme-Goldens neu erzeugt und zwei eigene Abnahmetests ergänzt
  (`test/abnahme/symbole_ap46_quellcode_test.dart`: kein `Icons.`/`CustomPainter`
  in `lib/`; `symbole_ap46_assets_test.dart`: 26 Symbole als 256×256-PNG im
  Bündel, `SymbolBild` zeigt genau dieses Asset ohne Tint). Nach dem Merge
  von `main` (AP2 des Kosmo-Issues: Kosmo in den Minispielen in der
  reservierten Fläche) sind alle Goldens beider Suiten auf dem gemergten Stand
  neu erzeugt: 32 Dateien ändern sich (je 16 `minispiel_*`- und
  `belohnung_*.png` unter `test/ui/goldens/` und `test/abnahme/goldens/`),
  die übrigen sind pixelgleich; die Goldens zeigen Hintergrund und Symbole.
  Dabei angeglichen: Die Kosmo-Figur ist in der Leiste das einzige Bild ohne
  Symbol – `pruefeKosmoFlaecheMitDemo` (`test/ui/helpers/ui_checks.dart`),
  `gruppeCompanionFlaeche` in `test/unit/widgets_test.dart` und der
  Abnahmetest `kosmo_ap2_minispiele_test.dart` finden sie deshalb über
  `bildOhneSymbol()`;
  `test/abnahme/ui_ap6_rotnachweis_test.dart` holt die vom `LayoutWaechter`
  weitergereichte Overflow-Meldung mit `tester.takeException()` ab. Der im
  ersten Nachbesserungslauf eingefügte Ignore für die Diagnose
  `unnecessary_import` in `analysis_options.yaml` ist wieder entfernt – die
  Rolle Test hat den überflüssigen Import in
  `symbole_ap46_assets_test.dart` gelöscht; `analysis_options.yaml` enthält
  nur noch den Lint-Ausschluss `unintended_html_in_doc_comment`. Zweiter
  Review-Mangel behoben (AK3 „Semantik bleibt erhalten“): `SymbolBild` setzt
  im `Image.asset` `excludeFromSemantics: true` – die Symbole sind
  dekorativ, und der Vorleser kündigt die Knöpfe damit nicht mehr zusätzlich
  als „Bild“ an (vorher setzte jedes `Image` ein `image`-Flag auf den
  Knopf-Knoten; Labels, Tooltip und Tipp-Aktion sind unverändert). Ein
  Unit-Test in `test/unit/symbol_bild_test.dart` hält das fest: Ein
  `IconButton` mit `SymbolBild` trägt kein `isImage`-Flag und keinen zweiten
  Knoten; ohne den Ausschluss schlägt er fehl. Die Konflikte aus dem Merge
  von `main` (Build-Reparatur: Unit-Tests in vier Sammeldateien) sind so
  gelöst, dass die Finder-Änderungen dieses Pakets in den Sammeldateien
  liegen und beide README-Einträge erhalten sind. Stand der
  Prüfungen (Nachbessern): `flutter analyze` ohne Befund; `flutter test`
  grün über alle drei Verzeichnisse – `test/unit` (219 Tests) am Stück,
  `test/ui` plus `test/fehlerberichte_test.dart` (349 Tests, 1 übersprungen)
  und alle 43 Testdateien in `test/abnahme` (535 Tests, 1 übersprungen) in
  drei Blöcken, weil die Werksumgebung dieses Laufs eine 10-Minuten-Grenze
  je Befehl hat und die ganze Suite dort länger braucht.
  Keine neue Abhängigkeit.
- **Build-Reparatur – Unit-Tests in vier Dateien gebündelt** (Issue „Kosmo-
  Texte überlappen …“, nach fehlgeschlagenem Release-Build): Der Werks-Lauf
  brach `flutter test` auf dem langsamen 2-Kern-Runner wieder an der
  Zeitgrenze von rund 25 Minuten ab, obwohl kein Test fehlschlug. Ursache
  laut Messung: `flutter test` kompiliert jede Testdatei einzeln und
  nacheinander (rund 10 s je Datei, 86 Dateien), das überdeckt die
  Parallelität nicht. Die 30 Unit-Dateien der Entwicklung liegen deshalb
  jetzt in vier Sammeldateien (`kern_modell_test.dart`, `services_test.dart`,
  `minispiele_test.dart`, `widgets_test.dart`; `hud_test.dart` bleibt als
  dokumentiertes Beispiel) – jede ursprüngliche Datei ist eine Funktion
  `gruppe*`, Testnamen, -inhalt und -zahl sind unverändert (213 Unit-Tests
  grün in 3:00 Minuten, `dart analyze test/unit` ohne Befund). Die
  Abnahme-Dateien der Rolle Test (`test/abnahme/`, 41 Dateien) und die
  UI-Dateien (`test/ui/`, 18 Dateien) sind unverändert. `dart_test.yaml`
  (Parallelität 2) bleibt.
- **AP2 – Minispiel starten und Spiel-Buttons trotz Kosmo-Hinweis antippen**
  (Issue „Kosmo-Texte überlappen interaktive Elemente und blockieren
  Minispiele“): `MinigameRahmen` legt Kosmo in eine reservierte Fläche mit
  fester Größe – Hochformat Fußzeile unter dem Spielfeld (Bild-Demo links,
  Kosmo + Blase rechts bis zum Rand), Querformat 320-dp-Seitenpalte links
  (Demo über Kosmo, Blase darunter); das Spielfeld (`spiel_feld`) bekommt den
  Rest und bleibt bei mehrzeiligem Hinweis unverdeckt. Neu
  `test/ui/minispiele_kosmo_frei_test.dart` (jedes Minispiel × vier Viewports,
  echte Runde, Drehen des Tablets). Alle 42 UI-Goldens unter
  `test/ui/goldens/` sind neu erzeugt (Hintergrund-Geometrie, siehe Abschnitt
  Goldens) und zeigen die reservierte Kosmo-Fläche; die Abnahme-Goldens unter
  `test/abnahme/goldens/` hat die Rolle Test in PR #50 neu erzeugt, sie laufen
  im Vergleichsmodus grün. `flutter test` vollständig grün (1093 bestanden,
  2 übersprungen; 32:28 Minuten auf dem 2-Kern-Runner). Neu `dart_test.yaml`
  im Projektwurzel (Parallelität 2, Abschnitt Befehle): Der Werks-Lauf der
  Factory brach `flutter test` auf dem 2-Kern-Runner nach rund 25 Minuten ab,
  obwohl kein Test fehlschlug – ohne die Datei läuft die Suite dort mit nur
  einem Prozess (rund 37 Minuten). Das Kriterium auf dem echten Tablet prüft
  der Owner nach der Auslieferung.

- **AP2 – Bewusst abgefangene Fehler werden gemeldet und dürfen das Gerät
  verlassen** (Fehlerberichte, umgesetzt): Alle zehn `catch`-Stellen unter
  `lib/` sind erfasst und im Doc-Kommentar zu `meldeFehler` in
  `lib/fehlerberichte.dart` dokumentiert – `core/services/asset_sound.dart`
  (1: `play`, stumm weiter), `core/services/persistence.dart` (3: `load`
  liefert `null`, `clear` läuft weiter; `save` protokolliert nur und reicht
  den Fehler mit `rethrow` weiter, damit er nicht doppelt erscheint – der
  Aufrufer meldet), `core/services/tts_speech.dart` (5: `_initialisieren`,
  `speak` zweimal, `stop`, `_kosmoStoppen`, alle stumm weiter),
  `core/state/game_state.dart` (1: `_speichern`, Spiel läuft weiter). Neun
  der zehn rufen jetzt `unawaited(meldeFehler(e, stapel: st))` – ohne
  `await`, damit das Spiel nie auf den Versand wartet; ohne Bauschlüssel
  (Tests, lokale Bauten) ist der Aufruf wirkungslos. Neu in
  `android/app/src/main/AndroidManifest.xml`: `android.permission.INTERNET`
  als einziger Eintrag – das ist die einzige Geräte-Berechtigung der App.
  Release-Bau mit dem Bau-Befehl der Factory geprüft (61,9 MB): Die gemergte
  Manifest (`build/app/intermediates/merged_manifests/release/`) enthält
  genau zwei `uses-permission`-Einträge: `android.permission.INTERNET` und
  die selbst definierte Signatur-Berechtigung
  `de.muenzrakete.prototype.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` – diese
  legt die AndroidX-Bibliothek (androidx.core) an, die das Flutter-Gerüst
  selbst einbindet; sie steht in jedem Flutter-Release-Bau unabhängig vom
  Fehlerdienst-Paket, ist keine Geräte-Berechtigung und für Nutzer
  unsichtbar. Tests:
  `test/fehlerberichte_test.dart` um sieben Fälle ergänzt (Scan: jede
  Fangstelle unter `lib/` meldet oder reicht weiter; Soll-Liste Datei →
  Anzahl; Muster `unawaited(meldeFehler(e, stapel: st))` mit Stacktrace;
  `fehlerberichte.dart` bleibt einzige Datei mit Sentry-Import; Fangstellen
  laufen weiter und lassen Sentry aus; App-Manifest nur INTERNET; gemergtes
  Release-Manifest, falls ein Bau vorliegt, sonst übersprungen). `flutter
  analyze` ohne Befund, `flutter test` komplett grün (1019 Tests, rund 25
  Minuten auf dem Zwei-Kern-Runner). Keine
  neue Abhängigkeit, keine Änderung an der Oberfläche. Offen bleibt nur das
  manuelle Kriterium (Absturz auf einem Gerät mit Schlüssel-Bau erscheint
  im Fehlerdienst). Nachbesserung nach dem Testlauf: In
  `analysis_options.yaml` ist der Lint `unintended_html_in_doc_comment`
  abgeschaltet (alle anderen Regeln von `flutter_lints` bleiben an) – er
  meldete spitze Klammern in einem Dokumentationskommentar der
  Abnahmetest-Datei `test/abnahme/sentry_ap2_internet_berechtigung_test.dart`
  fälschlich, obwohl sie in einem Backtick-Span stehen, der über zwei
  Zeilen läuft; die Datei gehört der Rolle Test und darf die Entwicklung
  nicht ändern. Danach `flutter analyze` ohne Befund und `flutter test`
  komplett grün (1028 Tests, 2 übersprungen, rund 23 Minuten).

- **AP1 – App startet je nach Bauschlüssel mit oder ohne Sentry**
  (Fehlerberichte, umgesetzt): `sentry_flutter` (10.7.0, pub.dev) ist
  eingebunden; Schlüssel und Umgebung liest nur `lib/main.dart` aus den
  Bau-Variablen `FEHLERBERICHTE_DSN` bzw. `FEHLERBERICHTE_UMGEBUNG`
  (Standard `test`). Neu `lib/fehlerberichte.dart` als einzige Datei mit dem
  Sentry-Import: `fehlerberichteAktiv` (nur ein mit HTTPS beginnender
  Schlüssel ist „an“; leer und Platzhalter sind „aus“), `starteApp` (ohne
  Schlüssel exakt der bisherige Start, mit Schlüssel `runApp` über den
  `appRunner` von `SentryFlutter.init`, Sentry also vor dem ersten Frame),
  `konfiguriereSentryOptions` (Umgebung, `sendDefaultPii`/`attachScreenshot`/
  `attachViewHierarchy` falsch, `tracesSampleRate` 0, Widget-Interaktions-
  Breadcrumbs aus; Session Replay und Nutzerfeedback bleiben auf Paket-
  Standard), `filterBreadcrumb` (lässt nur Navigation sowie error/fatal
  durch, wirft Klick-, Konsolen- und Netzwerk-Breadcrumbs mit Texten aus der
  Oberfläche weg) und `meldeFehler` als dünner Wrapper um
  `Sentry.captureException` (No-op ohne Initialisierung) für die Fangstellen
  (AP2). Tests `test/fehlerberichte_test.dart` (15 Fälle; kein
  Test initialisiert Sentry) und die Abnahmetests der Rolle Test
  `test/abnahme/sentry_ap1_*_test.dart` (14 Fälle zu AK1–AK4). Der in Teil 1
  offene vollständige Prüflauf ist erledigt: `flutter analyze` ohne Befund,
  `flutter test` komplett grün (1007 Tests, rund 31 Minuten auf dem
  Zwei-Kern-Runner). Folgepaket AP2 (Fangstellen melden, eigener
  INTERNET-Eintrag im App-Manifest) ist umgesetzt (Eintrag oben). Hinweis: Das
  Release-APK enthält die Berechtigung INTERNET schon über die Android-Bibliothek
  von `sentry_flutter` (`io.sentry:sentry-android-core`, gemergtes Manifest
  des Release-Baus) – ein Factory-Bau mit echtem Schlüssel sendet also
  bereits, ohne Internet läuft die App unverändert weiter. Keine Änderung an
  der Oberfläche.

- **AP1 – Ort betreten und Aktionen trotz Kosmo-Hinweis antippen** (Issue
  „Kosmo-Texte überlappen interaktive Elemente und blockieren Minispiele“,
  umgesetzt): Kosmo liegt in den Orten am `OrtRahmen` (Geldstadt,
  Einkaufsladen) nicht mehr als Overlay über der Szene, sondern in einer
  reservierten Fläche mit fester Größe – neu `CompanionFlaeche`
  (`lib/ui/widgets/companion_flaeche.dart`): im Hochformat eine Fußzeile
  unter dem Inhalt (Kosmo links, Blase rechts), im Querformat ab 900 dp
  Breite eine 320-dp-Seitenpalte links (Kosmo oben, Blase darunter); bei
  wenig Höhe kompakt (64 dp, zwei Zeilen) oder minimal (48 dp, eine Zeile).
  Die Blase hat eine feste, nur aus dem Textstil berechnete Höhe
  (`blasenHoeheFuer`), höchstens 3 Zeilen (Palte 4) mit Auslassung und
  schneidet hart als Sicherheitsnetz – sie verlässt die Fläche nie. Die
  Vorlesefunktion und die Semantik nutzen weiter den vollständigen Text.
  Der `OrtRahmen` ist jetzt Kopfzeile (Haus-Knopf 96 dp, links bündig) /
  Inhaltsbereich (`ort_inhalt`: Szene und Aktions-Widgets, unverändert) /
  Kosmo-Fläche (`companion_flaeche`), verbunden über einen `Flex` mit festen
  Keys; zwischen den Blöcken liegen 12 dp (Screen-Prüfung, Kriterium 5).
  `Companion` (`companion.dart`) bekommt die optionalen Parameter `maxLines`,
  `blasenHoehe`, `abstand` und `richtung` – ohne sie verhält sich die Leiste
  wie bisher (Spielwelt, Garderobe, Bank unverändert). Test-Hook
  `CompanionTextOverride` (`companion_text_override.dart`): überschreibt nur
  den angezeigten Text, `text: null` ist inaktiv. Prüfhelfer neu unter
  `test/helfer/companion_pruefung.dart` (Viewports 800×1280 px @1,0 und
  1920×1200 px @1,5 je hoch/quer, 300-Zeichen-Text, `pruefeCompanionFrei`:
  Blase in der Fläche, keine Überlappung, Hit-Test in der Mitte jedes
  interaktiven Elements ohne Kosmo im Trefferpfad, ≥ 48 dp, kein Overflow).
  Neue Tests: `test/ui/orte_kosmo_frei_test.dart` (jeder Ort × vier
  Viewports mit mehrzeiligem Text; außerdem echter Tipp auf Startkarte und
  Haus-Knopf; Fotos der Orte nach `build/abnahme-bilder/ap1-ort-*.png`,
  Regression, kein Kriterium) und
  `test/unit/companion_flaeche_test.dart` (Layoutwahl, Blasenhöhe,
  Rechteck-Helfer, Hook, begrenzte Blase, Bild-Demo-Slot). `flutter analyze`
  ohne Befund, `flutter test` grün (978 Tests; auf einem Runner mit zwei
  Kernen läuft die Suite nacheinander und braucht rund 37 Minuten). Die zwei
  Abnahme-Tests, die noch den Overlay-Stand erwarteten, hat die Rolle Test in
  PR #47 angepasst: `ui2t2_ap3_kosmo_blase_test.dart` misst den Ort Geldstadt
  im Querformat jetzt als Seitenpalte, `ui_ap2_minispiele_golden_test.dart`
  vergleicht die vier neu erzeugten Ort-Goldens `minispiel_auswahl_*.png`;
  dazu kommt ihr Abnahme-Test `test/abnahme/kosmo_ap1_orte_test.dart` (drei
  Orte × vier Viewports mit mehrzeiligem Hinweis, echter Tipp auf Startkarte
  und Haus-Knopf, Fotos nach `build/abnahme-bilder/kosmo-ap1-ort-*.png`).
  Die Bank hat ihren eigenen `BankRahmen` (Kosmo im Fluss) und besteht die
  Kosmo-Prüfung unverändert. AP2 (MinigameRahmen mit reservierter Fläche und
  Bild-Demo) folgte im nächsten Schritt.
- **AP2 – Minispiel starten und Spiel-Buttons trotz Kosmo-Hinweis antippen**
  (Issue „Kosmo-Texte überlappen interaktive Elemente und blockieren
  Minispiele“, umgesetzt): Der `MinigameRahmen` ist jetzt Kopfzeile
  (unverändert) / Spielfeld (`spiel_feld`, zentriert, höchstens 720 dp breit,
  füllt den Rest) / Kosmo-Fläche (`companion_flaeche` über
  `CompanionFlaeche`), verbunden über einen `Flex` mit festen Keys – beim
  Drehen des Tablets wechselt nur die Richtung, der Spielzustand bleibt
  (Test: geworfene Münze überlebt Fußzeile ↔ Seitenpalte). Hochformat:
  Fußzeile unter dem Spielfeld, Bild-Demo links in einem festen Slot
  (`companionDemoBreite` = zweifache Innenhöhe, `BoxFit.contain`, links
  bündig), Kosmo + Blase rechts daneben bis zum Rand; Querformat ab 900 dp
  Breite: 320-dp-Seitenpalte links neben dem Spielfeld, Demo über Kosmo,
  Blase darunter (vier Zeilen). Abweichung vom Entwurf: Der Demo-Slot ist
  2 : 1 statt quadratisch – die Demos der Minispiele sind flache Zeilen
  (150–222 × 62–80 dp), in einem Quadrat von 94 dp müssten sie auf 40 %
  schrumpfen; zwischen Demo und Blase liegen 12 dp statt 8 (12-dp-Regel des
  Screen-Prüfers). Die Vorlesefunktion bekommt weiter den vollständigen Text
  der Phase (Test prüft den Vorlesetext nach dem Tipp auf die Blase). Prüfhelfer
  `test/helfer/companion_pruefung.dart` ergänzt um
  `minigameMitKosmoTextOeffnen`; `test/ui/helpers/ui_checks.dart` um
  `pruefeKosmoFlaecheMitDemo` (feste Maße der Fläche, Demo/Kosmo/Blase in der
  Fläche, Blase füllt ihre Breite, Umbruch nur an Wortgrenzen). Neue Tests:
  `test/ui/minispiele_kosmo_frei_test.dart` (jedes Minispiel der Registry ×
  vier Viewports mit 300-Zeichen-Text: `pruefeCompanionFrei` mit Spielfeld,
  feste Größe und Lage der Fläche, 12 dp zum Spielfeld; außerdem eine echte
  Runde je Minispiel – Ziehen, Tippen, Phasenwechsel –, Tipp auf die Blase
  liest den Quelltext vor, Zurück-Kreis; Drehen des Tablets; Fotos nach
  `build/abnahme-bilder/ap2-minispiel-*.png`, Regression, kein Kriterium);
  `test/ui/minispiele_ui_test.dart` misst die Blase jetzt in der reservierten
  Fläche statt „zwischen Kosmo und Demo“; `test/unit/companion_flaeche_test.dart`
  prüft den Demo-Slot (flache Demo → Slot-Breite, hohe Demo → Slot-Höhe,
  Kosmo bleibt am Platz). `flutter analyze` ohne Befund. Goldens: Damals
  nicht neu erzeugt, weil auch unveränderte Screens (92–97 % Pixel-Differenz)
  nicht passten – die Ursache (Basisbilder mit gestrecktem Hintergrund statt
  `BoxFit.cover`) ist im Nachtrag oben und im Abschnitt Goldens beschrieben;
  alle 42 UI-Goldens sind seit dem Nachtrag neu erzeugt.
- **Build-Reparatur c – Umsortieren der APK zurückgebaut, Standardbau wieder
  hergestellt** (umgesetzt): Die Umsortier-Aufgabe `ApkOrdnungTask`
  (`android/buildSrc/`, Verdrahtung in `android/app/build.gradle.kts`, Einträge
  in `android/.gitignore`) ist entfernt – `flutter build apk --release` baut
  wieder im Standard-Gradle-Bau von Flutter (Manifest, `resources.arsc`, `res/`
  liegen wieder am Ende des Pakets, wie AGP 9 sie schreibt; Icon `res/BW.xml`
  bei Position 226 von 233). Begründung: Die Werks-Prüfung `apk/icon` meldete
  auch mit dem Icon an Position 4 „Icon-Datei res/BW.xml fehlt im Paket“, die
  Position als Ursache ist damit widerlegt; das Umsortieren und Neu-Signieren
  brächte nur Risiko in den Release-Bau. Die PNG-Hypothese der Spezifikation
  (Adaptive Icon erst seit dem Weltraum-Design) ist durch dieses Repo widerlegt:
  das Icon ist seit AP1 ein Adaptive Icon (XML), und `apk/icon` war nach dem
  aapt2-Fix mit dem echten Werkskript grün. Am gebauten Artefakt geprüft (Bau
  grün, 54,0 MB, 233 Einträge; ZIP-Zentralverzeichnis per Dart-Skript
  ausgelesen): `AndroidManifest.xml` an Position 224, `res/BW.xml` (448 Bytes,
  gültiges Adaptive-Icon-XML) an Position 226 von 233, `resources.arsc` an 233,
  APK Signing Block vorhanden – derselbe Aufbau wie in der Diagnose
  „Build-Reparatur a", wo `aapt2 dump badging` dafür `application:
  icon='res/BW.xml'` und minSdk 28 meldete. `aapt2`, `unzip` und `apksigner`
  liefen in diesem Lauf nicht (Programmbeschränkung auf `flutter`/`dart`).
  `flutter analyze` ohne Befund, `flutter test` grün (894 Tests). Keine
  Änderung an `lib/`, Tests, Android-Ressourcen, `tools/` oder Abnahmetests. Ist
  `apk/icon` damit weiter rot, ist die Sache aus Projektsicht erledigt (Bau
  grün, minSdk grün, Icon nachweislich in der APK); die Anwesenheitsprüfung in
  `pruefungen/lib.sh` der Factory muss angepasst werden – keine weiteren Runden
  am APK.

- **Build-Reparatur b – Release-APK geordnet: Icon steht vorne** (zurückgenommen
  durch Build-Reparatur c): Die Werks-Prüfung `apk/icon` meldete „Icon-Datei
  res/BW.xml fehlt im Paket“, obwohl die Datei in der APK lag – AGP 9 schreibt
  `AndroidManifest.xml`,
  `res/` und `resources.arsc` ans Ende des Pakets (Position 224–233 von 233,
  hinter rund 170 Flutter-Assets). Neu: `android/buildSrc/src/main/kotlin/
  ApkOrdnungTask.kt` ordnet die Release-APK als Transformation des APK-
  Artefakts um (`toTransformMany`: Manifest, Ressourcentabelle und `res/` nach
  vorn, sonst unverändert), richtet sie mit `zipalign` aus (16-KB-Seiten für
  `.so`, 4 Byte sonst – wie AGP) und signiert sie mit `apksigner` unter der
  Signatur der Variante neu (Debug-Key, nur v2 – wie AGP bei minSdk 28);
  Signatur, Ausrichtung, Inhalt und Reihenfolge prüft die Aufgabe selbst und
  bricht den Bau bei Abweichung ab. `android/app/build.gradle.kts` registriert
  sie für die Release-Variante und richtet die Kopie des Flutter-Plugins nach
  `flutter-apk/` auf das endgültige Artefakt (AGP bindet den Artefakt an den
  Stand im Moment der Anfrage). Am gebauten Artefakt geprüft: alle 233
  Einträge CRC-gleich, `res/BW.xml` an Position 4 statt 226, `aapt2 dump
  badging` unverändert (`application: icon='res/BW.xml'`, minSdk 28),
  `apksigner verify` grün (v2, gleiches Zertifikat wie zuvor), `zipalign -c`
  grün, 54,0 MB. `flutter analyze` ohne Befund, `flutter test` grün (894
  Tests). Keine Änderung an `lib/`, Tests, Ressourcen, Abhängigkeiten oder
  Abnahmetests; `android/.gitignore` ignoriert die Ausgaben von buildSrc. Der
  Deploy-Lauf mit diesem Stand meldete `apk/icon` weiter rot (Icon an Position
  4 von 233) – die Position war nicht die Ursache, siehe Build-Reparatur c.

- **Build-Reparatur a – Icon-Prüfung: Ursache eingegrenzt (nur Diagnose und
  Doku)** (umgesetzt, unvollständig): `flutter build apk --release` baut
  (54,0 MB), die Icon-Prüfung `apk/icon` der Factory ist weiter rot („Icon-Datei
  res/BW.xml fehlt im Paket“). Neu gemessen: die genannte Pipeline
  `unzip -l | grep -q` unter `pipefail` ist mit dem gebauten APK deterministisch
  grün (40/40), UnZip 6.00 stirbt nicht an SIGPIPE; das Icon liegt im letzten
  Schreibblock des Listings (Position 229 von 233 Einträgen). Die Vermutung
  „SIGPIPE unter pipefail“ ist damit widerlegt, die eigentliche Ursache in der
  Werks-Prüfung ist noch nicht gefunden (siehe „Deployment“). Keine Änderung an
  `lib/`, Tests, Android-Ressourcen, Abhängigkeiten oder Abnahmetests;
  `flutter analyze` und `flutter test` wurden in diesem Lauf nicht ausgeführt
  (kein Code geändert). Der Fix steht in Build-Reparatur b (oben).

- **AP10 – Goldens und Release-Build** (UI-Überholung 2, Teil 2, umgesetzt):
  Abschluss der Teil-2-Überholung: Alle Goldens zeigen den Stand der Pakete
  AP1–AP9, Analyze, Testsuite und Release-Build sind geprüft. Neu in
  `test/ui/start_screens_golden_test.dart`: acht Goldens der beiden
  Start-Screen-Zustände, die in Teil 2 umgebaut worden waren und bisher in
  keiner Suite ein Golden hatten –
  `test/ui/goldens/start_erstellung_{hoch_800x1280,hoch_1200x1920,quer_1280x800,quer_1920x1200}.png`
  (Charakter-Erstellung beim ersten Start mit den Auswahl-Chips, AP6) und
  `start_begruessung_*.png` (Start-Screen mit Spielstand: Rakete, 24 dp
  Abstand, Begrüßung und „Los geht's!“, AP9). Wie alle UI-Goldens entstehen
  sie nach Ende aller Animationen (`pumpeFuerGolden`) unter dem
  `LayoutWaechter`; die Dateinamen folgen den Screen-Fällen `start_erstellung`
  und `start_begruessung` des Screen-Prüfers. Alle 34 bestehenden UI-Goldens
  sind mit `flutter test --update-goldens test/ui` neu erzeugt worden – ohne
  eine Änderung, die committeten Bilder entsprechen Pixel für Pixel dem
  Stand von `main`; die 34 Abnahme-Goldens sind unverändert aktuell (zuletzt
  von der Rolle Test in PR #41 nachgezogen). Außer der Nachbesserung unten
  keine Änderung an `lib/`, an funktionalen Tests oder an Abnahmetests; die
  README-Sätze, die vier Abnahme-Goldens `minispiel_sparabenteuer_*.png`
  seien überholt, sind gestrichen. Prüfungen: `flutter analyze` ohne Befund,
  `flutter test` grün (874 Tests), `flutter build apk --release` baut
  (`build/app/outputs/flutter-apk/app-release.apk`, 54,0 MB; die zwei
  `--dart-define`-Platzhalter des Bau-Befehls der Factory werden mitgegeben
  und haben in diesem Stand keine Wirkung, weil die App keinen Fehlerdienst
  einbindet). Version bleibt 0.2.0+2. Keine neuen Abhängigkeiten.
  **Nachbesserung nach dem Review (Garderobe hoch):** Die Fläche über der
  Kosmo-Leiste ist im Hochformat jetzt 2 : 3 geteilt (Vorschau-Karte :
  Auswahl-Karte, `AppGarderobe.vorschauFlex`/`listeFlex`; Entwurf
  `10_ankleide_hoch`, Abschnitt 4 „Flex 2:3“) – zuvor bekam die Vorschau
  alles bis auf den Inhalt der Reihe (rund 3,7 : 1, kleine Kacheln). Beide
  Karten füllen die Höhe mit 12 dp dazwischen; der Kopf-Ausschnitt der
  Kacheln wächst mit der Kachelbreite (`AppGarderobe.kopfVorschauMax`), der
  Figuren-Maßstab dazu im festen Verhältnis
  (`AppGarderobe.kopfMassstabFuer`, Key `outfit_vorschau_<id>`); das
  Querformat ist unverändert. Die zwei UI-Goldens
  `test/ui/goldens/charakter_hoch_*.png` sind neu erzeugt; neu in
  `test/ui/charakter_ui_test.dart`: Teilung 2 : 3, gefüllte Höhe, gewachsene
  Kacheln und Figuren-Maßstab in allen vier Prüfgrößen, Querformat
  unverändert. Die zwei Abnahme-Goldens
  `test/abnahme/goldens/charakter_hoch_*.png` zeigen noch den Stand davor
  (Rolle Test zieht nach, siehe „Stand der Golden-Suiten“). Prüfungen zur
  Nachbesserung: `flutter analyze` ohne Befund; `flutter test` 888 Tests
  grün, rot nur die zwei Golden-Vergleiche „AK11 Golden Garderobe —
  hoch_800x1280/hoch_1200x1920“ in
  `test/abnahme/ui_ap3_charakter_golden_test.dart` (die überholten
  Abnahme-Goldens). Der Release-Build ist für die Nachbesserung nicht
  erneut ausgeführt (reine Dart-Layout-Änderung ohne nativen Anteil); ihn
  baut der Lauf der Factory.

- **AP9 – Übrige Screens gegenprüfen** (UI-Überholung 2, Teil 2, umgesetzt):
  Der Screen-Prüfer läuft jetzt über 24 Screen-Fälle statt 12: zusätzlich die
  Zwischenstände Spielwelt mit Level 13 · 95/100 XP, 456 Sternen und
  123,45 € (`welt_fortschritt`), Garderobe mit freigeschalteten Teilen und
  mit angezogenem Zauberhut (`garderobe_freigeschaltet`,
  `garderobe_angezogen`), Bank mit leerem Geldsack und mit viel Geld
  (`ort_bank_leer`, `ort_bank_viel_geld`), Sparziel-Feier als modaler Dialog
  (`sparziel_feier`), Geldstadt mit Regal-Fächern und mit Kosmos Tipp nach
  falscher Kiste (`spiel_geldstadt_fach`, `spiel_geldstadt_tipp`),
  Einkaufsladen mit gewählter Ware und in der Wechselgeld-Phase
  (`spiel_einkaufsladen_gewaehlt`, `spiel_einkaufsladen_wechselgeld`) sowie
  Sparabenteuer mit Fortschritt und mit Tipp nach abgelehnter Münze
  (`spiel_sparabenteuer_fortschritt`, `spiel_sparabenteuer_tipp`); die
  Abläufe stehen als `…Oeffnen` in `test/ui/helpers/spiel_oeffnen.dart`.
  Neue Prüfung in `test/helfer/screen_pruefer.dart`:
  Ein Text, dessen sichtbares Rechteck kleiner ist als er selbst (ein
  ausschneidender Vorfahre oder der Bildschirmrand verdeckt ein Stück), ist
  „abgeschnitten“; der Rohnachweis in `test/ui/screen_pruefer_test.dart`
  zeigt ihn an einem ClipRect-Beispiel. Ergebnis: Alle 24 Fälle × vier
  Prüfgrößen ohne Befund – `bekannteBefunde` in
  `test/helfer/bekannte_befunde.dart` ist leer. Letzter offener Eintrag
  behoben: Start-Screen mit Spielstand (`lib/ui/screens/start_screen.dart`)
  – die geneigte Rakete ragt mit ihrem gedrehten Bildrand rund 13 dp über
  ihren 180-dp-Kasten hinaus und schnitt bei 10 dp den Begrüßungstext an;
  jetzt 24 dp. Sparabenteuer (`sparabenteuer_werfen.dart`): Der Rest-Betrag
  „noch … €“ der Sparziel-Karte steht in Weiß wie der Kartenname – in der
  Primärfarbe war er auf dem dunklen Glas kaum lesbar und wirkte auf den
  Goldens abgeschnitten; Balken und Text liegen unverändert 8 dp auseinander,
  der Balken überdeckt nichts. Die Sparziel-Karte der Bank ist unverändert:
  Balken und Betrag „0,00 € / 5,00 €“ haben links und rechts je 16 dp Rand
  (Kartenpolster), nichts wird abgeschnitten. Goldens: die vier
  `test/ui/goldens/minispiel_sparabenteuer_*.png` neu erzeugt; die vier
  Abnahme-Goldens `test/abnahme/goldens/minispiel_sparabenteuer_*.png` hat
  die Rolle Test in PR #41 nachgezogen. Keine neuen Abhängigkeiten.

- **AP8 – Bank, HUD und Kisten: 12-dp-Abstände, lesbarer Fortschritts-Chip,
  Kisten-Raster** (UI-Überholung 2, Teil 2, umgesetzt): HUD
  (`lib/ui/widgets/hud.dart`): Der Fortschritts-Chip ist wie im Entwurf
  `02_welt_*` aufgebaut – Level-Kreis mit der Level-Zahl (Key
  `hud_level_kreis`), rechts daneben die Textzeile „Level N · X/100 XP“
  (`hud_level_zahl`, `hud_xp_text`, Trenner `hud_xp_trenner`) und darunter
  der Balken (`hud_xp_balken`) über die Breite der Zeile; der eigene
  Raketen-Level-Chip ist entfallen. Alle HUD-Texte tragen
  `AppText.fliessFett` (18 dp) – vorher XP-Text 16 dp, Betrag 20 dp. Spielwelt
  (`world_screen.dart`): 12 dp zwischen Charakter-Mini und Garderoben-Knopf
  (vorher 8). Bank (`bank.dart`): 12 dp zwischen Startkarte des Minispiels
  und Kosmo-Leiste (vorher 4, Issue-Punkt „Bank hoch“) sowie zwischen
  Kopfzeile und Szene (vorher 8) und Szene und Fußzeile (vorher 4); das
  Sparschwein passt seine Größe weiter der Höhe an. „Münzen sortieren“
  (`geldstadt_sortieren.dart`): Zieh-Objekte oben, Kisten in beiden Formaten
  darunter in einer Reihe (Entwurf `05_spiel_zuordnen_quer`; vorher im
  Querformat 2 + 1 in zwei Spalten seitlich), alle Kisten gleich groß
  (144 × 128 dp, `GeldstadtSortieren.kistenJeReihe` = 4), die Regal-Fächer
  ebenfalls in einer Reihe mit 12 dp. Die drei Einträge für Spielwelt,
  Level-Feier und Bank sind aus `test/helfer/bekannte_befunde.dart` entfernt
  (Liste schrumpft): Der Screen-Prüfer meldet dort nur noch die zwei
  globalen Ausnahmen. Tests: `test/unit/hud_test.dart` (Aufbau des
  Fortschritts-Chips, einheitliche Schrift, breiteste Werte ohne Umbruch,
  Abschneiden oder Verkleinerung), `test/ui/screen_pruefer_test.dart` (12 dp
  auf allen Screens × vier Prüfgrößen) und auf den echten Screens in allen
  vier Prüfgrößen `test/ui/welt_screen_ui_test.dart` (Fortschritts-Chip nach
  Start, Belohnung und Level-Feier; 12 dp zwischen Kopfzeile, Kacheln und
  Kosmo-Leiste), `test/ui/bank_ui_test.dart` (12 dp zwischen Kopfzeile,
  Sparziel-Karte, Geldsack, Sparschwein-Karte, Startkarte und Kosmo-Leiste,
  auch mit Systemleisten und vollem Geldsack) und
  `test/ui/minispiele_ui_test.dart` (Kisten und Fächer gleich groß in einer
  Reihe, auch die vier der zweiten Runde; 12 dp auf dem Spielfeld). Die
  Messhelfer `pruefeMindestAbstand`/`abstandBefunde` und
  `pruefeRaster`/`rasterBefunde` liegen in `test/ui/helpers/ui_checks.dart`;
  Gegenproben zeigen an alten Layouts (8 dp, 4 dp über der Kosmo-Blase,
  2 + 1, 2 + 2, Inhaltsgrößen), dass die Messungen melden. Goldens unter
  `test/ui/goldens/` neu erzeugt (siehe „Stand der Golden-Suiten“); die 14
  Abnahme-Goldens hat die Rolle Test in PR #39 nachgezogen. Keine neuen
  Abhängigkeiten, keine neuen Tokens.
  *Nachtrag PR #40 (Review):* Die drei HUD-Chips (`hud_sterne`, `hud_xp`,
  `hud_geld`) sind getrennte Blöcke mit fest 12 dp Zwischenraum (vorher 8 dp –
  mit „Level 13 · 95/100 XP“, 456 Sternen und 123,45 € stand der
  Fortschritts-Chip ohne Abstand am Geld-Chip). Das HUD skaliert nicht mehr
  über eine `FittedBox` (die hätte Zwischenraum und Schrift zusammen
  verkleinert): Es begrenzt sich auf den Platz der Kopfzeile und bricht bei
  Knappheit in eine zweite Zeile um (`Wrap`, auch dort 12 dp); die 18-dp-
  Schrift bleibt. Tests: `test/unit/hud_test.dart` (12 dp mit breiten
  Werten, Umbruch bei zu schmaler Zeile ohne Overflow, Gegenprobe 0 dp),
  `test/ui/welt_screen_ui_test.dart` (Chips als eigene Blöcke in der
  12-dp-Messung, zusätzlich mit dem fortgeschrittenen Spielstand in allen
  vier Prüfgrößen; Gegenprobe 0 dp und 8 dp). Die fünf UI-Goldens mit HUD
  (`welt_*.png`, `levelup_feier_hoch_800x1280.png`) sind neu erzeugt; die
  fünf Abnahme-Goldens mit HUD (`spielwelt_*.png`,
  `levelup_feier_hoch_800x1280.png`) hat die Rolle Test in PR #40 nachgezogen.

- **AP7 – Garderobe: ein Kopf-Teil, Kopfzeile, Abstände** (UI-Überholung 2,
  Teil 2, umgesetzt): In der Reihe „Kopf“ ist genau eine Auswahl aktiv –
  „Ohne“, „Zauberhut“, „Kappe“, „Sternbrille“ (Entwurf `10_ankleide_*`).
  Modell (`lib/core/state/outfit.dart`, `game_state.dart`): Jedes Teil trägt
  seine Kategorie (`OutfitKategorie.kopf`; der Hut heißt wie im Entwurf
  „Zauberhut“). `outfitAnlegen` zieht ein vorheriges Teil derselben Kategorie
  aus, `outfitKategorieAblegen` ist „Ohne“, `outfitDerKategorie` liefert das
  eine getragene Teil. Jeder Spielstand führt höchstens ein Teil je
  Kategorie (`einTeilJeKategorie`); `GameState.laden` reduziert einen alten
  Stand mit mehreren Kopf-Teilen auf das zuletzt angezogene (letztes der
  Liste) und sichert das dauerhaft. Gesperrte Teile bleiben gesperrt und
  ändern das getragene Teil nicht. Screen
  (`lib/ui/screens/ankleide/ankleide_screen.dart`): Die drei Outfit-Karten
  sind durch eine Auswahl-Karte (`ankleide_auswahl_karte`) mit der
  Beschriftung „KOPF“ und vier Kacheln ersetzt – Kopf-Vorschau des eigenen
  Charakters mit dem Teil (Ausschnitt auf den Kopf, gesperrt gedimmt), Name
  in einer Zeile (`AutoScaleText`), Statuszeile (Häkchen „angezogen“ bzw.
  „ausgewählt“, „zum Anziehen antippen“ oder Schloss mit Bedingung). Vier
  Kacheln in einer Reihe, auf schmaler Karte (Querformat 1280 dp) in zwei
  Spalten. Die Keys `outfit_karte_<id>`, `outfit_angelegt_<id>`,
  `outfit_gesperrt_<id>` und `outfit_bedingung_<id>` bleiben (jetzt auch mit
  `ohne`); ein zweiter Tipp auf das aktive Teil zieht es weiter aus. Das
  Kleiderbügel-Feld der Kopfzeile ist entfernt (Entwurfsentscheidung).
  Hochformat: Seit der Review-Nachbesserung zu AP10 teilen sich Figur-Karte
  und Auswahl-Karte die Fläche über der Kosmo-Leiste im Verhältnis 2 : 3
  (Entwurf `10_ankleide_hoch`, „Flex 2:3“; Tokens
  `AppGarderobe.vorschauFlex`/`listeFlex`), die Kopf-Reihe steht direkt
  darunter – der Leerraum zwischen Vorschau und Liste ist geschlossen; die
  Figur wächst mit der Karte, und der Kopf-Ausschnitt der Kacheln wächst mit
  der Kachelbreite (`AppGarderobe.kopfVorschauMax`, Figuren-Maßstab
  `kopfMassstabFuer`). Querformat: Figur links, Auswahl-Karte
  rechts, beide in voller Höhe, Kopf-Ausschnitt im festen Maß (unverändert).
  Zwischen Kopfzeile, Karten und
  Kosmo-Leiste liegen 12 dp – die drei Garderobe-Einträge sind aus
  `test/helfer/bekannte_befunde.dart` entfernt (Liste schrumpft), der
  Screen-Prüfer meldet auf `garderobe` nichts mehr. Abweichung vom Entwurf
  (begründet): kein „Anziehen“-Knopf, die Kacheln wirken direkt (wie bisher;
  die Abnahmetests erwarten den sofortigen Tausch). Tests:
  `test/unit/game_state_test.dart` (ersetzen, „Ohne“, gesperrt bleibt
  gesperrt, Migration beim Laden mit Sicherung, Reihenfolge der Liste,
  unbekannte IDs, keine unnötige Speicherung), `test/unit/outfit_test.dart`
  (Kategorie, Namen), `test/unit/ankleide_test.dart` (durch die App: genau
  eine Auswahl aktiv, Tausch, „Ohne“, zweiter Tipp, gesperrtes Teil, alter
  Spielstand wird beim Laden reduziert, kein Kleiderbügel),
  `test/ui/charakter_ui_test.dart` (alle vier Prüfgrößen: Aufbau der Reihe,
  12 dp zwischen den Blöcken, Kacheln gleich breit und ≥ 64 dp,
  Bedienbarkeit, SafeArea; Tausch und „Ohne“ auch bei 800×1280). Goldens
  `test/ui/goldens/charakter_*.png` sind neu erzeugt; die vier
  Abnahme-Goldens `test/abnahme/goldens/charakter_*.png` hat die Rolle Test
  in PR #38 nachgezogen. Keine neuen Abhängigkeiten.

- **AP6 – Charakter-Erstellung: Auswahl lesbar** (UI-Überholung 2, Teil 2,
  umgesetzt): Die Frisur- und Gesicht-Auswahl im ersten Start
  (`lib/ui/screens/character_creation/character_creation.dart`) steht als
  Auswahl-Chips da (Entwurf `01_charakter_*`): „Kurz“, „Lang“, „Locken“,
  „Zöpfe“ und „Rund“, „Oval“, „Eckig“ – je Option ein Chip (Key
  `frisur_chip_<option>` bzw. `gesicht_chip_<option>`, Pille ≥ 48 dp,
  neuer Token `AppRadius.pille`), der aktive gefüllt (`AppColors.aktion`,
  Schrift `AppColors.primaer`), die übrigen Glas-Flächen mit Rand. Die
  Pfeil-Karussells mit ihrem fest 250 dp breiten Anzeige-Feld („Gesicht:
  Rundes G…“) sind weg (Anforderung 9): Die Keys `frisur_vor`,
  `frisur_zurueck`, `gesicht_vor`, `gesicht_zurueck` gibt es nicht mehr.
  Chips, Farbpaletten und der Titel „Erstelle deinen Charakter“ liegen in
  einer Auswahl-Karte (`charakter_auswahl_karte`); im Querformat steht sie
  gleich hoch rechts neben der Vorschau-Karte, im Hochformat gleich breit
  darunter (24 dp Abstand). Das Schatten-Podest der Vorschau ist der
  Malgrund des Figuren-Rahmens (`CustomPaint`), kein eigenes Feld mehr. Neu
  im Modell: `Frisur.kurzLabel`/`Gesichtsform.kurzLabel` (sichtbarer
  Chip-Text); `label` bleibt der ausführliche Name für Semantics
  (`Text.semanticsLabel`). Der Screen-Prüfer meldet auf `start_erstellung`
  nichts mehr – die 19 Einträge („Gesicht: Rundes Gesicht“ abgeschnitten,
  vier Pfeil-Abstände, zehn Farbpunkt-Abstände, vier Podest-Überlappungen)
  sind aus `test/helfer/bekannte_befunde.dart` entfernt (Liste schrumpft).
  Tests: `test/ui/charakter_erstellung_ui_test.dart` (echter erster Start ×
  vier Prüfgrößen: jeder Chip in einer Zeile, ohne Ellipse, vollständig im
  Chip, ≥ 48 dp, treffbar, keine Überlappung, kein Overflow, Aufbau quer/
  hoch, Screen-Prüfer leer vor und nach einer Auswahl; aktiver Chip und
  Vorschau folgen jedem Tipp; Semantics), `test/unit/character_test.dart`
  (Kurzlabels), `test/unit/character_creation_flow_test.dart` und
  `test/unit/ap9_rundlauf_test.dart` tippen statt der Pfeile die Chips.
  Keine neuen Abhängigkeiten. Kein Golden zeigte den Start-Screen – die
  Goldens der Charakter-Erstellung folgen in AP10. Abnahmetests: Die Rolle
  Test hat 15 Dateien auf die Chips
  umgestellt (Tipps `frisur_vor` → `frisur_chip_lang` usw.) und den
  Abnahmetest `test/abnahme/ui2t2_ap6_auswahl_lesbar_test.dart` ergänzt und
  die vier zuletzt noch offenen Dateien (`ap2_charakter_und_spielstand_test.dart`,
  `ui2_assets_und_schrift_test.dart`, `ui2t2_ap1_fehlerstil_test.dart`,
  `ui2t2_ap1_screen_pruefer_test.dart`) auf die Chips umgebaut; `flutter test`
  ist komplett grün.

- **AP5 – Belohnungs-Dialog deckt ab** (UI-Überholung 2, Teil 2, umgesetzt):
  Die Belohnungs-Karte nach dem Einkaufen (`lib/ui/widgets/reward.dart`,
  `BelohnungsOverlay`, Key `belohnung_karte`) ist jetzt eine `DialogKarte`
  wie die Feier-Karte der Level-Feier: eine voll deckende Unterlage in
  `AppColors.hintergrund` unter dem bisherigen Glas-Verlauf. Vorher trug
  eine einzige `BoxDecoration` Farbe *und* Verlauf – Flutter malt dann nur
  den Verlauf (55 % Lila am Anfang), und „Schublade“, die Münze und
  „noch … €“ aus dem Minispiel schienen hinter „Geschafft!“, den Sternen und
  dem XP-Chip durch (Issue-Punkt 4). Ecken, Rand, Schatten und Verlauf sind
  unverändert, kein `BackdropFilter` (Spezifikation), der Abdunkler bleibt.
  Kosmo sitzt jetzt mit 12 dp Abstand mittig über der Karte (wie in der
  Level-Feier) statt über ihrer linken oberen Ecke; Titel, Sterne, Zähler,
  Konfetti (hinter der Karte), Knöpfe, Keys, Sounds und Ablauf sind
  unverändert. Der AP5-Eintrag „Kosmo schwebt über der Ecke der
  Belohnungs-Karte“ ist aus `test/helfer/bekannte_befunde.dart` entfernt
  (Liste schrumpft). Tests: `test/unit/belohnung_deckung_test.dart` (das
  echte Overlay im echten `ScreenScaffold` über grünem und rotem Screen in
  allen vier Prüfgrößen: in der Karte pixelgleich, außerhalb verschieden,
  Abdunkler bleibt; Gegenprobe im alten Aufbau durchscheinend – 5618 von
  13 390 Pixeln der Karte ändern sich dort mit dem Hintergrund),
  `test/ui/belohnung_deckung_ui_test.dart` (echter Einkauf bis zur Belohnung
  × vier Prüfgrößen: Karte ist eine `DialogKarte`, Kosmo 12 dp über der
  Karte, alles im Bild, Screen-Prüfer ohne Befund, „Nochmal“/„Weiter!“ ≥ 56 dp
  bedienbar). Goldens `test/ui/goldens/belohnung_*.png` (vier Dateien) sind
  neu erzeugt. Keine neuen Abhängigkeiten, keine neuen Tokens. Die vier
  Abnahme-Goldens `test/abnahme/goldens/belohnung_*.png` (Stand vor AP5) hat
  die Rolle Test in PR #36 neu erzeugt.

- **AP4 – Level-Feier: Rakete fliegt raus, Karte deckt ab** (UI-Überholung 2,
  Teil 2, umgesetzt): Die Rakete der Level-Feier endet nach dem Flug
  vollständig außerhalb des Bilds – die Endposition rechnet
  `raketenEndAlignment` aus der Fläche des Overlays (Unterkante 16 dp über
  dem oberen Rand; die Entwurfsformel allein hätte die Rakete noch zur Hälfte
  im Bild gelassen, weil der Ausrichtungsbereich von `Align` um die
  Raketenhöhe kürzer ist). Vorher stand sie halb über der Kopfzeile und
  verdeckte die XP-Anzeige („20/100 X“). Dauer (2200 ms) und Kurve sind
  unverändert. Die Rakete bleibt im Stapel unter Kosmo und Karte: Sie kann
  Karte und Texte zu keinem Zeitpunkt überdecken. Die Feier-Karte ist der
  neue Baustein `DialogKarte` (`lib/ui/widgets/dialog_karte.dart`): eine voll
  deckende Unterlage in `AppColors.hintergrund` (Alpha 255) unter dem
  bisherigen Glas-Verlauf – davor trug eine einzige `BoxDecoration` Farbe
  *und* Verlauf, und Flutter malt dann nur den Verlauf (55 % Lila am Anfang):
  Kachel-Ecke und Sparschwein schienen durch die Karte. Kein
  `BackdropFilter` (Spezifikation: Unschärfe zu teuer auf dem Fire HD 10);
  der Abdunkler bleibt. Kosmo sitzt jetzt mit 12 dp Abstand über der Karte
  (vorher 0 dp). Tests: `test/unit/dialog_karte_test.dart` (Struktur der
  Unterlage; Pixel-Probe mit grünem und rotem Hintergrund dahinter – in der
  Karte gleich, außerhalb verschieden, Gegenprobe im alten Aufbau
  durchscheinend), `test/unit/levelup_feier_animation_test.dart`
  (Endposition in allen vier Prüfgrößen, Sampling 0/25/50/75/100 % des Flugs
  mit Mal-Reihenfolge Rakete unter Karte), `test/ui/levelup_feier_ui_test.dart`
  (echte Spielwelt × vier Prüfgrößen: Rakete außerhalb, Karte ist eine
  `DialogKarte`, 12 dp zu Kosmo, Screen-Prüfer ohne neuen Befund; dazu ein
  Pixel-Nachweis: die Rakete passiert die Karte hinter ihr, ohne dass sich
  ein Pixel der Karte ändert). Neuer Helfer `test/helfer/bild_pixels.dart`
  (Bild eines Repaint-Bereichs aufnehmen und Pixel lesen). Der AP4-Eintrag
  „Kosmo sitzt ohne Abstand auf der Feier-Karte“ ist aus
  `test/helfer/bekannte_befunde.dart` entfernt (Liste schrumpft). Golden
  `test/ui/goldens/levelup_feier_hoch_800x1280.png` ist neu erzeugt. Keine
  neuen Abhängigkeiten, keine neuen Tokens. Das Abnahme-Golden
  `test/abnahme/goldens/levelup_feier_hoch_800x1280.png` (Stand vor AP4) hat
  die Rolle Test in PR #35 neu erzeugt.

- **AP3 – Kosmo-Sprechblase auf voller Breite** (UI-Überholung 2, Teil 2,
  umgesetzt): Die Kosmo-Leiste füllt die Breite, die der Screen ihr gibt
  (Entwurf `02_welt_*`): `Companion` baut Kosmo links und die Sprechblase in
  `Expanded` rechts daneben; die feste Obergrenze von 460 dp ist weg. Ein
  Satz, der in eine Zeile passt, steht in einer Zeile (z. B. Kosmos Begrüßung
  in der Spielwelt ab 1280 dp Breite), längere brechen nur an Wortgrenzen um,
  abgeschnitten wird nie. Die Blase ist mindestens so hoch wie Kosmo – die
  Leiste behält ihre Höhe, egal ob ein Hinweis eine oder drei Zeilen braucht.
  Die Wipp-Animation betrifft nur noch die Kosmo-Figur (eine Drehung der
  ganzen, jetzt sehr breiten Leiste ließe ihre Enden weit ausschlagen).
  Einbau: Spielwelt und Garderobe geben der Leiste die volle Zeile; im
  Ort-Rahmen steht sie mit gleichem Abstand links und rechts am unteren Rand;
  die Minispiel-Fußzeile legt die Bild-Demo rechts neben die Leiste (12 dp),
  die Bank im Querformat die Startkarte des Minispiels (24 dp) – die Blase
  füllt die Breite dazwischen, statt in einem `FittedBox` zu schrumpfen.
  Ohne Breitengrenze des Elternteils (z. B. in einem `FittedBox`) schrumpft
  die Blase auf ihren Text (Fallback, kein Layout-Fehler). Tests:
  `test/unit/companion_test.dart` (volle Breite, eine Zeile bzw. Umbruch an
  Wortgrenzen, stabile Höhe, Fallback) und Rechteck-Prüfungen je Prüfgröße
  mit dem neuen Helfer `pruefeKosmoLeiste` (`test/ui/helpers/ui_checks.dart`)
  in `welt_screen_ui_test.dart`, `minispiele_ui_test.dart`,
  `bank_ui_test.dart` und `charakter_ui_test.dart`; der Prüfer-Lauf über
  alle Screens zeigt keinen neuen Befund (Befund-Liste unverändert). Goldens
  unter `test/ui/goldens/` (30 Dateien mit Kosmo-Leiste) sind neu erzeugt.
  Keine neuen Abhängigkeiten, keine neuen Tokens. Die 34 Abnahme-Goldens
  unter `test/abnahme/goldens/` (alle mit Kosmo-Leiste) und der Abnahmetest
  `test/abnahme/ui2t2_ap3_kosmo_blase_test.dart` (AK13: Leiste auf fünf
  Bildschirmen × vier Prüfgrößen vermessen) hat die Rolle Test in PR #32
  nachgezogen.

- **AP2 – Ortskacheln im Entwurfsaufbau** (UI-Überholung 2, Teil 2,
  umgesetzt): Die Ortskacheln der Spielwelt folgen dem Entwurf `02_welt_*`:
  Der Name steht in einer Zeile oben links über die volle Kachelbreite
  (22 dp, bei Platzmangel bis 18 dp verkleinert – `AutoScaleText`,
  `AppText.kachelName`/`kachelNameMin`), darunter die neue Unterzeile
  (14 dp: Geldstadt „Münzen sortieren“, Einkaufsladen „Bezahlen lernen“,
  Bank „Sparen & Zinsen“ – `Place.unterzeile`, statisch pro Ort), die
  Grafik unten rechts (`AppKachel.grafikBreite`/`grafikHoehe`). Damit bricht
  „Einkaufsladen“ nicht mehr mitten im Wort um. Das Raster (`world_screen.dart`)
  teilt sich die Höhe zwischen Kopfzeile und Kosmo-Leiste (mindestens 12 dp
  Luft zur Kosmo-Leiste; hochkant zwei Spalten, quer zwei bzw. ab fünf Orten
  drei; unter `AppKachel.minHoehe` scrollt es) statt nur das obere Drittel zu
  füllen. Tests: `test/unit/auto_scale_text_test.dart`,
  `test/unit/area_tile_test.dart`, Unterzeilen-Zuordnung in
  `test/unit/place_registry_test.dart`, Rechteck-Prüfungen je Prüfgröße in
  `test/ui/welt_screen_ui_test.dart` (Kacheln füllen die Fläche, Aufbau der
  Kachel); die beiden „Einkaufsladen“-Einträge sind aus
  `test/helfer/bekannte_befunde.dart` entfernt (Liste schrumpft). Goldens
  `test/ui/goldens/welt_*.png` und `levelup_feier_hoch_800x1280.png` sind neu
  erzeugt. Keine neuen Abhängigkeiten. Die Abnahme-Goldens der Spielwelt und
  der Level-Feier (`test/abnahme/goldens/spielwelt_*.png`,
  `levelup_feier_hoch_800x1280.png`) und die Issue-Fehlerprobe
  „Einkaufsladen“ in `ui2t2_ap1_screen_pruefer_test.dart` hat die Rolle Test
  in PR #31 nachgezogen.

- **AP1 – Material-Fläche und Test-Helfer: Abschluss** (UI-Überholung 2,
  Teil 2, umgesetzt): Die Hinweise der Rolle Test aus PR #29 sind umgesetzt:
  Die Detailmeldung „abgeschnitten“ des Screen-Prüfers nennt die echte
  Ursache – ohne `maxLines` jetzt „Zeile breiter als die Box (… dp), mit
  Ellipse abgekürzt (kein maxLines gesetzt)“ statt des irreführenden
  „überschreitet maxLines (null)“ (Rohnachweis für beide Fälle in
  `test/ui/screen_pruefer_test.dart`); die README beschreibt den
  Prüfer-Lauf und die Befund-Liste aktuell. Keine Änderung an `lib/`, keine
  neuen Abhängigkeiten. AP1 ist damit vollständig; die gelisteten Befunde
  beheben die Pakete AP2–AP9.

- **AP1b – Material-Fläche und Test-Helfer: Prüfer-Lauf über alle Screens,
  Befund-Liste** (UI-Überholung 2, Teil 2, umgesetzt, PR #29): Der
  Screen-Prüfer läuft als fester Entwicklungstest
  (`test/ui/screen_pruefer_test.dart`) über alle 12 Screens × vier
  Prüfgrößen nach Ende aller Animationen und wird gegen
  `test/helfer/bekannte_befunde.dart` abgeglichen – die Liste darf nur
  schrumpfen, Fehlerstil und fehlender `Material`-Vorfahre sind nie
  erlaubt. Befund-Schlüssel sind stabil (nur App-Keys, keine
  Flutter-internen GlobalKeys; Icons über Key oder Codepoint), gleichnamige
  Flächen eines Bausteins (InkWell und Fläche, Balken-Hintergrund und
  Füllung) sind ein Element, Leerraum am Zeilenende gilt nicht als
  Abschneiden. In `lib/` wurden dafür nur Keys vergeben (keine optische
  Änderung). Die Liste führt die offenen Befunde mit Grund und zuständigem
  Paket (AP2–AP9), unter anderem: „Einkaufsladen“-Umbruch in der Kachel
  (AP2), „Gesicht: …“ abgeschnitten und Pfeil-Abstände in der
  Charakter-Erstellung (AP6),
  Kosmo-Blase 4 dp unter der Minispiel-Karte in der Bank hoch (AP8), Kosmo
  über den Dialog-Karten (AP4/AP5), Abstände in der Garderobe (AP7) sowie
  zwei globale Ausnahmen (Kosmo-Figur ↔ Sprechblase, Schwein-Grafik über dem
  Füllbalken).

- **AP1a – Material-Fläche und Test-Helfer: Material-Fläche, Helfer,
  Rohnachweis** (UI-Überholung 2, Teil 2, umgesetzt, PR #28): `ScreenScaffold`
  setzt jetzt selbst ein transparentes `Scaffold` (Material-Fläche für
  alle Texte); Garderobe, Bank und Minigame-Rahmen legen kein eigenes
  `Scaffold` mehr darüber (der Screen-Key sitzt am Gerüst), die Spielwelt
  erbt die Fläche – kein Text trägt mehr den Fehlerstil (gelbe doppelte
  Unterstreichung in HUD und Level-Feier). Neu `test/helfer/`
  (`pruefgroessen.dart`: die vier Prüfgrößen; `screen_pruefer.dart`:
  Screen-Fälle aus den Registries und die Prüfungen 1–5 auf den
  Render-Objekten; `bekannte_befunde.dart`: angelegt, zunächst leer) und
  `test/ui/screen_pruefer_test.dart` als Rohnachweis (jeder der fünf
  Fehler wird an einem künstlichen Screen erkannt, ein sauberer nicht).
  Die Goldens `test/ui/goldens/welt_*.png` sind für die Material-Fläche
  neu erzeugt. Der Lauf über alle echten Screens mit Befund-Liste folgte
  mit AP1b (siehe oben). Keine neuen Abhängigkeiten.

- **Deployment-Fix – App-Icon-Prüfung der Werks-Artefaktprüfung (Teil a:
  Diagnose und Doku)** (umgesetzt): Der Deploy-Lauf nach PR #25 scheiterte an
  `apk/icon` („Icon-Datei res/BW.xml fehlt im Paket“), obwohl Build und
  `apk/minsdk` grün waren. Mit der Toolchain am selben Runner nachgestellt:
  `flutter build apk --release` baut (53,9 MB), `flutter analyze` ist ohne
  Befund, und die APK enthält `res/BW.xml` (das Adaptive Icon, 448 Bytes) –
  jeder Dateipfad aus `resources.arsc` liegt auch im Paket. Die Datei fehlt
  also nicht; die Ursache liegt in der Prüfpipeline des Factory-Skripts, nicht
  in der App. Der Fix selbst ist offen (nächster Lauf); README um den
  überholten Golden-Stand und diese Diagnose korrigiert. Keine Änderungen an
  `lib/`, Tests, Android-Ressourcen oder Abhängigkeiten.

- **UI-Überholung 2 – Weltraum-Design (Teil 1: Fundament)** (umgesetzt): Das
  Fundament des vom Owner freigegebenen Weltraum-Designs ist mit der
  Flutter-Toolchain geprüft und abgesichert: `flutter analyze` ohne Befund,
  alle Unit- und UI-Tests grün, Release-APK baut. Die Token-Namen in
  `lib/ui/theme.dart` sind unverändert, ihre Werte jetzt dunkel (Weltraum-
  Hintergrund, Glas-Flächen, weiße Haupt-Buttons mit Korallrot-Schrift);
  Poppins ist gebündelte Schrift, die Grafiken liegen als PNG unter
  `assets/images/` (Charakter als Ebenen unter `assets/images/charakter/`).
  Neu: `test/flutter_test_config.dart` lädt Poppins und die Material-Icons
  vor jedem Test in den Test-Runner (sonst Text als Balken, Fallback
  unsichtbar); `pumpeFuerGolden` in `test/ui/helpers/ui_checks.dart` löst
  die PNG-Grafiken im echten Event-Loop auf, damit Goldens echte Bilder
  zeigen; `test/unit/assets_gebuendelt_test.dart` prüft, dass jede Datei
  unter `assets/` im Asset-Manifest steht, lädt und ein gültiges Format hat
  und Poppins wirklich rendert. Die 34 Goldens unter `test/ui/goldens/` sind
  für das Weltraum-Design neu erzeugt (echte Schrift und Grafiken); die
  funktionalen Prüfungen (Hit-Test, 48 dp, Überlappung, Overflow) sind
  unverändert streng; die 34 Abnahme-Goldens unter `test/abnahme/goldens/`
  hat die Rolle Test neu erzeugt. Offen: Die Screens im Detail (Kachel-Layout
  der Spielwelt, Held-Karte, Vorschaubilder) folgen in Teil 2 nach den
  Zielbildern. Keine neuen Abhängigkeiten, Version bleibt 0.2.0+2.

- **Deployment-Fix – aapt2 für die Werks-Artefaktprüfung** (umgesetzt): Der
  Deploy-Lauf nach der UI-Überholung baute die APK erfolgreich, scheiterte
  dann aber an den Prüfungen `apk/minsdk` und `apk/icon` mit
  „aapt2 nicht gefunden (kein Android-SDK auf dem Runner)“: Die Prüfung
  (`pruefungen/lib.sh`) sucht aapt2 ausschließlich unter
  `${ANDROID_HOME:-/usr/local/lib/android/sdk}/build-tools/*/aapt2` – weder
  im `PATH` noch über den `flutter config`-Eintrag, unter dem der Build
  lief. `tools/android_sdk_setup.dart` exponiert das SDK deshalb
  zusätzlich an diesem Standardpfad (Symlink, mit `sudo -n` angelegt, da
  `/usr/local/lib` root-owned ist; idempotent, und schlägt die Exposition
  fehl, beendet sich das Werkzeug mit Exit-Code 1). Auf dem Runner
  ausgeführt und mit den echten Werksskripten gegen die frisch gebaute APK
  verifiziert: `apk/minsdk` (API 28) und `apk/icon` (App-Icon) sind grün;
  auch `flutter analyze` und `flutter test` (414 Tests) sowie
  `flutter build apk --release` (46,6 MB) laufen durch. Version bleibt
  **0.2.0+2**: Das v0.2.0-Release wurde nie veröffentlicht, der Lauf
  scheiterte vor dem Upload. Keine Änderungen an `lib/`, Tests oder
  Abhängigkeiten.

- **Deployment-Fix – Android-SDK-Bootstrap auf dem Build-Runner**
  (umgesetzt): Der Release-Build scheiterte nach Abschluss der
  UI-Überholung mit „`[!] No Android SDK found`" – der Runner liefert
  Flutter, Gradle-/Pub-Cache und JDK 17, aber kein Android-SDK. Neu:
  `tools/android_sdk_setup.dart` installiert cmdline-tools,
  platform-tools, Plattform 36 und Build-Tools 36.0.0 direkt von
  dl.google.com unter `$RUNNER_TOOL_CACHE/android-sdk`, akzeptiert die
  SDK-Lizenzen (öffentliche Prüfsummen) und ist idempotent; SDK und JDK
  sind einmalig per `flutter config` registriert (siehe Abschnitt
  „Android-SDK auf dem Build-Runner einrichten“). `flutter build apk
  --release` läuft damit auf dem Runner durch (verifiziert:
  `app-release.apk`, 46,6 MB, minSdk 28, versionCode 2); das NDK,
  Plattform 35 und CMake hat der erste Build über die Android-CLI selbst
  nachinstalliert. Version auf **0.2.0+2** gehoben, damit das Release der
  überholten UI nicht mit dem bestehenden v0.1.0 kollidiert und als
  Update über v0.1.0 installierbar ist. Neue Dev-Abhängigkeit: `archive`
  (pub.dev, reines Dart), nur für das Bootstrap-Werkzeug. Keine
  Änderungen an `lib/` oder Tests.

- **AP6 – QA-Abschluss** (UI-Überholung, umgesetzt): Die
  UI-Qualitätssicherung ist über alle Screens geschlossen. Der letzte
  Review-Befund ist behoben: Die Farbliterale im XP-Balken des HUD
  (`lib/ui/widgets/hud.dart`) nutzen jetzt die zentralen Tokens
  `AppColors.bahn` (existierte seit AP4) und den neuen `AppRadius.balken`
  – reine Token-Umstellung ohne optische Änderung, alle Goldens bleiben
  stabil. Neue Tests `test/ui/theme_zentralitaet_test.dart` (Kriterium 18):
  alle fünf Screen-Gruppen (Spielwelt, Minispiele inkl. Auswahl, Garderobe,
  Bank, Belohnungs-Karte und Level-Feier) werden über den echten Ablauf
  geöffnet und darauf geprüft, dass das wirksame ThemeData in allen
  Token-Feldern dem zentralen `buildAppTheme()` entspricht und kein Screen
  ein eigenes Theme setzt. Entscheidung zu den Alt-Tokens dokumentiert:
  `MRColors`/`MRFormen` bleiben zentral in `lib/ui/theme.dart`, weil die
  Screens außerhalb der fünf Gruppen (Charaktererstellung/Start, Orte
  Geldstadt/Einkaufsladen) laut Spezifikung einem Nachtrag zugewiesen sind
  und die CustomPainter-Illustrationen sie als Grafikfarben nutzen. README:
  Anleitung um Theme-Zentralität und beide Golden-Suites erweitert, die
  Fire-HD-10-Stichprobe des Owners vorbereitet (Checkliste). Suite komplett
  grün (`flutter analyze`, `flutter test` mit `test/unit`, `test/ui`,
  `test/abnahme`). Keine neuen Abhängigkeiten, ein neuer Token
  (`AppRadius.balken`).

- **AP5 – Belohnungen** (UI-Überholung, umgesetzt): Die Belohnungs-Momente
  sind auf das zentrale Design-System umgestellt – das Belohnungs-Overlay,
  das jedes Minispiel beschließt (`lib/ui/widgets/reward.dart`), und die
  Level-Feier in der Spielwelt (`levelup_feier.dart`). Beide Feiern zeigen
  jetzt die gemeinsame Belohnungs-Karte: weiß mit Ecken und E2-Dialog-
  Schatten (statt der dunklen Kontur des Prototyps), Sterne in Gold auf
  einem getönten Chip der Bereichsfarbe Gold, Zähler als Chips nach
  Typo-Skala, Konfetti in der Bereichspalette; der Scrim nutzt den
  zentralen Token `AppColors.scrim`. Alle Keys, Texte, Sounds, Sprachausgaben
  und Aktionen sind unverändert (Abnahme AP5–AP9 bleibt grün): „Nochmal“ und
  „Weiter“ bleiben je 56 dp hoch und vollständig bedienbar, die Feier
  blockiert als modales Overlay den Screen darunter. Auslegung (wie AP4,
  keine neuen Features): Das im Entwurf beschriebene Kartenraster mit Preis
  und Status „frei/gesperrt/eingelöst“ (Belohnungs-Shop) existiert in der
  App nicht und wurde nicht erfunden – „Belohnungen“ ist hier die Feier-Karte
  samt dem Ansehen der erspielten Sterne, XP und Geld. UI-Tests in
  `test/ui/belohnungen_ui_test.dart` prüfen alle vier Ziel-Varianten auf
  Hit-Test, ≥ 48 dp (Buttons 56 hoch), paarweise Überlappung, Overflow und
  SafeArea mit simulierten Systemleisten plus komplette Durchläufe
  (Einkauf bis zur Feier, „Nochmal“, „Weiter“, Level-Feier bestätigen);
  `belohnungen_golden_test.dart` committet 5 Goldens. Keine neuen
  Abhängigkeiten, keine neuen Tokens.

- **AP4 – Sparschwein/Bank** (UI-Überholung, umgesetzt): Die Bank ist nach
  dem freigegebenen Entwurf auf das zentrale Design-System umgestellt und
  hat dafür jetzt einen eigenen Rahmen (`BankRahmen` in
  `lib/ui/screens/places/bank/`): Kopfzeile aus 56-dp-Zurück-Kreis und
  Titel „Bank“ (SafeArea über `ScreenScaffold`, Kosmo unten im Fluss) und
  einen modalen Overlay-Slot. Die Bankszene baut responsiv auf: Hochformat
  stehen Sparziel-Kontostand (Geschenk-Piktogramm, Fortschrittsbalken mit
  neuer Token-Farbe `AppColors.bahn`, Betrag in Display-Größe), Geldsack
  und Sparschwein untereinander, Querformat der Geldsack neben Schwein und
  Kontostand – Zieh-Objekt (≥ 64 dp) und Drop-Ziel bleiben immer
  gleichzeitig sichtbar; die Geldstücke liegen in einer `Wrap` statt unter
  `FittedBox`, damit ihre Touch-Targets nie zusammengeschoben werden, und in
  Querformat passt das Schwein seine Größe der verfügbaren Höhe an (mit
  Systemleisten 1280×800: kleiner, sonst Normalgröße 320). Flächen
  unterhalb der Zielauflösungen (z. B. die 800×600-Standardfläche der
  Unit-Tests) schrumpfen gleichmäßig statt zu überlaufen – auf allen vier
  Ziel-Varianten bleibt der Faktor 1. Die
  Sparziel-Feier läuft als modales Overlay (Absorber darunter, 56-dp-
  „Juhu!“-Candy-Button) statt im Stack über der Szene. Die übrigen Orte
  (Geldstadt, Einkaufsladen) laufen bewusst weiter im alten gemeinsamen
  `OrtRahmen`, damit deren committete Abnahme-Goldens stabil bleiben – sie
  sind als Altlast für AP6 vermerkt. Alle Keys, Texte und Aktionen (Münzen
  einzahlen, Ziel feiern, Sparabenteuer starten, zurück) bleiben
  unverändert – die Abnahme der alten Runde (AP7/AP9) bleibt grün.
  UI-Tests in `test/ui/` prüfen alle vier Ziel-Varianten auf Hit-Test,
  ≥ 48 dp (Zieh-Objekt ≥ 64), paarweise Überlappung, Overflow und SafeArea
  mit simulierten Systemleisten plus einen kompletten Durchlauf der
  Bank-Aktionen inklusive Feier; 5 Goldens committet. Keine neuen
  Abhängigkeiten; zwei neue zentrale Tokens (`AppColors.bahn`,
  `AppColors.scrim`).

- **AP3 – Charakter** (UI-Überholung, umgesetzt): Die Garderobe ist nach dem
  freigegebenen Entwurf auf das zentrale Design-System umgestellt: Hochformat
  steht die große Figur oben auf einer weißen Karte (etwa 45 % der Höhe, eine
  2-s-Idle-Bewegung, nur transform, bewusst endlich, damit Tests und Goldens
  deterministisch bleiben), darunter das Panel mit den Outfit-Kacheln;
  Querformat steht die Figur links, das Panel rechts (zentriert, scrollt bei
  knappem Platz). Kopfzeile mit 56-dp-Zurück-Kreis und Titel in der
  Bereichsfarbe Violett, Kosmo unten im Fluss – kein `Stack`/`Positioned`
  für Interaktives, SafeArea über `ScreenScaffold`. Die Outfit-Kacheln
  (≥ 64 dp, ganze Kachel ist das Touch-Target mit Druck-Rückmeldung) zeigen
  das Teil am eigenen Charakter (gesperrte gedimmt mit Schloss und Bedingung
  als Piktogramm), angezogene Teile auf heller Primärfläche mit Häkchen.
  Alle Keys, Texte und Aktionen (anziehen, ausziehen, gesperrte Teile
  erklären, zurück zur Spielwelt) bleiben unverändert – die Abnahme der
  alten Runde (AP8/AP9) bleibt grün. UI-Tests in `test/ui/` prüfen alle
  vier Ziel-Varianten (800×1280, 1920×1200, Hoch/Quer) auf Hit-Test,
  ≥ 48 dp (Kacheln ≥ 64), paarweise Überlappung, Overflow und SafeArea mit
  simulierten Systemleisten plus einen kompletten Durchlauf der
  Charakter-Aktionen; 4 Goldens committet. Keine neuen Abhängigkeiten.

- **AP2 – Minispiele** (UI-Überholung, umgesetzt): Alle drei Minispiele
  (Geldstadt „Münzen sortieren“, Einkaufsladen „Einkaufen und bezahlen“,
  „Sparabenteuer“) sind nach dem freigegebenen Entwurf auf das zentrale
  Design-System umgestellt: gemeinsamer `MinigameRahmen` (SafeArea, 56-dp-
  Zurück-Kreis, Kopfzeile mit Titel und Phasen-Chip, Spielfeld zentriert und
  maximal 720 dp breit, Kosmo mit Bild-Demo unten; Belohnungs-Feier über den
  modalen Overlay-Slot statt Stack). Neue Bausteine `GameDragItem`
  (Zieh-Objekte ≥ 64 dp) und `GameDropZone` (Ziel-Boxen ≥ 96×96 dp mit
  dickem Farbrand); Ziel-Boxen im Portrait als Reihe unten (maximal 4, Wrap
  bricht um), im Querformat als zwei Spalten seitlich – überall ohne
  Overflow und ohne überlappende interaktive Elemente. Die Auswahl-Karte im
  Ort (`MinigameKarte`) zeigt Vorschaubild, Namen und Schwierigkeitssterne
  (`Minigame.schwierigkeit`, 1–3) und ist mindestens 96 dp hoch. Das
  Belohnungs-Overlay hat den im Entwurf vorgesehenen „Nochmal“-Button
  (neben „Weiter!“, beide 56 dp hoch): Er startet das Minispiel über dieselbe
  Route von vorn. Alle Keys, Texte und der komplette Spielablauf bleiben
  unverändert (Abnahme AP5–AP7 grün). UI-Tests in `test/ui/` prüfen alle
  Phasen je Minispiel auf allen vier Ziel-Varianten (800×1280, 1920×1200,
  Hoch/Quer): Hit-Test, ≥ 48 dp (Ziel-Boxen 96, Zieh-Objekte 64), paarweise
  Überlappung, Overflow plus ein kompletter Durchlauf mit „Nochmal“ und
  „Weiter“; 16 committete Goldens (je Minispiel und Auswahl-Karte je
  Variante). Keine neuen Abhängigkeiten.

- **AP1 – Design-System und Spielwelt-Übersicht** (UI-Überholung, umgesetzt):
  Zentrales Design-System in `lib/ui/theme.dart` (Farben, Abstände, Radien,
  drei Schatten-Ebenen, Typografie-Skala, `AppTouch.min` 48 dp /
  `AppTouch.comfort` 56 dp, Bewegungs-Tokens) mit `buildAppTheme()`; die
  Spielwelt-Übersicht ist nach dem freigegebenen Entwurf neu gebaut –
  Kopfzeile (Zurück-Kreis 56 dp, HUD, Charakter-Mini mit separatem
  Garderoben-Knopf 48 dp), Orts-Kachelraster (Portrait 2-spaltig, Querformat
  bis zu 4 Spalten, scrollbar), Kosmo unten; keine interaktiven Elemente mehr
  in Stack/Positioned (einzige Ausnahme: die modale Level-Feier, blockiert
  Eingaben darunter). Neue Bausteine `ScreenScaffold`, `PrimaryCtaButton`,
  `BackCircleButton`, `AreaTile`, `CoinChip` für alle folgenden Screens.
  UI-Qualitätssicherung in `test/ui/`: je Auflösung (800×1280, 1920×1200,
  Hoch/Quer) Hit-Test-, 48-dp-, paarweiser Überlappungs- und Overflow-Prüfung
  plus committete Goldens; `flutter test --update-goldens test/ui` erneuert
  sie. Schrift: Nunito konnte in der Werksumgebung nicht gebündelt werden –
  es greift der laut Entwurf vorgesehene Roboto-Fallback in derselben Skala
  (`AppText.fontFamily`). `material_ui` bleibt Abhängigkeit: In diesem
  Flutter-SDK (3.50) ist `flutter/material.dart` selbst deprecated und
  material_ui die kanonische Material-Bibliothek (Entscheidung im Issue
  begründet). Keine neuen Abhängigkeiten.
- **AP9 – Kompletter Rundlauf und Fortschritt über Neustart** (umgesetzt): Der
  gesamte Ablauf ist in einem Zug und ohne Lesen per Touch spielbar – vom
  ersten Start über die Charaktererstellung, die Ortswahl und das Minispiel
  bis zur sofortigen Belohnung und zur Einzahlung des verdienten Geldes ins
  Sparschwein (AK31); ein eigener Rundlauf-Test spielt die ganze Kette
  durch, inklusive Level-Aufstieg nach drei Runden, angelegtem Hut und
  kompletter Einzahlung. Für den Neustart (AK32) unterstützt die App jetzt
  eine echte Neustart-Simulation: Erhöht der Aufrufer `MuenzRaketeApp.sitzung`
  (oder tauscht die Persistenz aus), lädt die App den Spielstand neu aus der
  Speicherdatei und baut sich komplett frisch auf – ohne Spielstand in die
  Charaktererstellung, mit Spielstand direkt in die Spielwelt, auch wenn sie
  vorher mitten im Minispiel geschlossen wurde. Tests bestätigen, dass
  Charakter, Outfits, Geld, Sterne/XP/Level und Sparfortschritt den Neustart
  vollständig überleben; ohne Abschluss einer Runde bleibt die Belohnung
  aus. Feinschliff Leistung (Entwurf Abschnitt 6): RepaintBoundary um
  Kosmos Wipp-Animation, die Rakete der Level-Feier und die Belohnungskarte
  – Animations-Frames zeichnen die Himmel-Wiese-Szene nicht mehr mit, was
  die schwachen Zieltablets entlastet. Keine neuen Abhängigkeiten. AK33
  (Installation und flüssige Bedienung auf Fire HD 10 und Lenovo Tab M10
  Plus) und AK34 (kindgerechter Gesamteindruck) prüft der Owner manuell auf
  den Geräten.
- **AP8 – Fortschrittsanzeige, Level und Outfit** (umgesetzt): Die
  Spielwelt-Übersicht trägt oben rechts ein HUD, das Sterne, Level,
  XP-Fortschritt (Balken bis zum nächsten Level) und Taschengeld jederzeit
  ablesbar macht (AK27). Ein Level-Aufstieg durch XP wird gefeiert: Die Feier
  (Raketen-Start, Fanfare, Kosmos Lob als Text und Sprachausgabe) wartet im
  Spielstand, bis das Kind zurück in die Spielwelt kommt, und überlebt auch
  einen App-Neustart (AK28). Die eigene Figur in der Spielwelt ist antippbar
  und öffnet die neue Garderobe: Outfit-Teile schalten sich über Fortschritt
  frei (Hut ab Level 2, Kappe ab 6 Sternen, Sternbrille ab 12 Sternen,
  AK29), lassen sich per Tipp anlegen und ausziehen und sind sofort am
  Charakter sichtbar und gesichert (AK30); gesperrte Teile zeigen Schloss
  und Bedingung als Piktogramm, Kosmo erklärt freundlich, wie sie frei
  werden. Zusätzlich feiert die Bank das Sparziel jetzt auch, wenn es
  außerhalb der Bank erreicht wurde (z. B. durch eine Sparabenteuer-Runde) –
  die Feier-Flag bleibt bis zur Bestätigung gespeichert (Nachtrag zum
  Review aus AP7). Die Karussell-Pfeile der Charaktererstellung sind jetzt
  96×96 dp groß, die Farbpunkte gewachsen (Review-Hinweis aus AP2). Keine
  neuen Abhängigkeiten.
- **AP7 – Minispiel Sparabenteuer und Bank-Einzahlung** (umgesetzt): Die
  Bank ist jetzt aktiv: Das Kind zieht Münzen und Scheine aus seinem
  Geldsack (sein echtes Taschengeld) per Drag-and-drop in das große
  Sparschwein – die Münze fliegt in einer Wurf-Parabel in den Schlitz, das
  Schwein hüpft und klirrt, der Kontostand („gespart / Sparziel“) und der
  Füllstand im Schwein aktualisieren sich sofort und sind sofort gesichert
  (AK24). Das echte Sparziel (5,00 €) wird mit einer eigenen Feier aus
  Jingle, Geschenk und Kosmos Lob begangen (AK23). Die Startkarte in der
  Bank öffnet das neue Minispiel „Sparabenteuer“ (aus der Minigame-Registry,
  Route `/spiel/sparabenteuer_werfen`): Das Kind wirft die Runden-Münzen
  (50/20/10 ct, Ziel 0,80 €) ins Schwein, der Füllstand und der Rest-Zähler
  wachsen sichtbar mit jedem Wurf (AK22); die 2-€-Ablenk-Münze wird
  freundlich abgelehnt – Kosmo erklärt per Text und Sprachausgabe, die Münze
  bleibt liegen, nichts wird abgezogen, sofort wiederholbar (AK25). Nach dem
  Ziel gibt es sofort Sterne (3/2/1), +40 XP und +0,30 €, und das gesparte
  Spielgeld (0,80 €) bleibt zusätzlich im echten Sparschwein liegen (AK26).
  Anleitung und Fehler sind ohne Lesekenntnisse verstehbar (Demo als Bild
  neben Kosmo, alles vorgelesen). Keine neuen Abhängigkeiten.
- **AP6 – Minispiel Einkaufsladen** (umgesetzt): Im Ort Einkaufsladen (jetzt
  mit Waren und Preisschildern samt Münz-Piktogramm auf der Theke) startet
  eine Karte das Minispiel „Einkaufen“: Das Kind wählt per Touch eine Ware
  (Apfel 0,50 €, Malbuch 1,20 €, Ball 2,50 €, jede mit Preisschild aus
  Münz-Reihe und Preis) und zieht Münzen aus dem Spielgeld-Beutel auf die
  Kasse, deren Rest-Zähler den offenen Betrag mitzählt (AK17). Wird zu viel
  gezahlt, öffnet sich die Wechselgeld-Schublade und das Kind holt sich den
  Restbetrag zurück – der Rest-Zähler zählt jede Münze herunter; die
  Ablenk-Münze (größer als das ganze Wechselgeld) wird freundlich abgelehnt:
  Kosmo gibt einen Tipp als Text und Sprachausgabe, die Ablage wackelt, die
  Münze bleibt liegen, nichts wird abgezogen (AK18, AK20). Jede Phase wird
  als Piktogramm-Demo neben Kosmo gezeigt und vorgelesen (AK19). Nach dem
  Abschluss feiert das Belohnungs-Overlay sofort: Sterne (3/2/1 nach
  Fehlversuchen), +40 XP und +0,80 € wandern sofort in den gesicherten
  Spielstand (AK21, `GameState.gibBelohnung`). Keine neuen Abhängigkeiten.
- **AP5 – Minispiel Geldstadt mit Belohnungssystem** (umgesetzt): Im Ort
  Geldstadt startet eine große Karte das Minispiel „Münzen sortieren“ –
  der Einstieg kommt aus der neuen Minigame-Registry (`/spiel/<id>`), der Ort
  selbst bleibt unangetastet. Phase 1 ordnet Euro-Münzen und -Scheine
  (1 ct bis 2 € sowie 5/10/20 €, `core/money`) per Drag-and-drop den Kisten
  mit Beispiel-Stück und Wertzahl zu, Phase 2 legt sie im Regal nach Wert
  sortiert ab (AK13). Kosmo erklärt jede Phase als Text mit Sprachausgabe,
  daneben steht die Anleitung als Piktogramm-Demo (AK14). Falsche Ablagen
  bestrafen nie: Die Kiste wackelt, Kosmo gibt einen freundlichen Tipp, das
  Stück fliegt zurück und kann sofort wieder gezogen werden (AK15). Danach
  feiert das Belohnungs-Overlay sofort: Sterne fliegen ein, XP- und
  Geldzähler zählen hoch, Konfetti, Jingle, Kosmo lobt per Stimme; Sterne
  (3 ohne Fehler, 2 bei 1–2, 1 ab 3 Fehlversuchen), +40 XP und +0,50 €
  wandern sofort in den gesicherten Spielstand (AK16, `GameState.gibBelohnung`).
  Der AssetSoundService nutzt jetzt einen kleinen Player-Pool, damit Jingle
  und Münz-Klirren sich überlappen können. Keine neuen Abhängigkeiten.
- **AP4 – Begleitfigur und Vorlesefunktion** (umgesetzt): Kosmo, eine kleine
  Münz-Rakete mit Gesicht, begleitet das Kind in der Spielwelt und in allen
  Orten: Jeder Hinweis erscheint als Sprechblase mit Text und
  Lautsprecher-Symbol (Tippen wiederholt das Vorlesen) und wird automatisch
  über das Android-System-TTS auf Deutsch vorgelesen (`flutter_tts`, ohne
  Google-Dienste; ohne installierte Stimme bleibt der Text nutzbar). Die
  Produktiv-Services (TTS und Sound) hängen hinter einem ServiceScope im
  Widget-Baum; fünf synthetisierte Soundeffekte (Klick, Münze, Erfolg,
  Hinweis, Level-Up, erzeugt mit `tools/gen_sounds.dart`) liegen als WAV
  komplett in der APK und werden über `audioplayers` abgespielt. Neue
  Abhängigkeiten laut Entwurf: `flutter_tts`, `audioplayers`.
- **AP3 – Spielwelt-Übersicht mit Orten** (umgesetzt): Die Spielwelt zeigt
  Ortskarten (großes Piktogramm + Name) ausschließlich aus der
  Place-Registry: Geldstadt (Stadtszene mit Häusern und Münzbrunnen),
  Einkaufsladen (Marktstand mit Waren) und Bank mit großem Sparschwein und
  Sparziel-Anzeige (Geschenk-Piktogramm + Fortschrittsbalken aus dem
  Spielstand). Jede Karte ist per Touch erreichbar, der Haus-Button oben
  links führt aus jedem Ort zurück zur Übersicht; zusätzliche Orte lassen
  sich registrieren, ohne die Übersicht zu ändern. Die
  Minispiel-Einstiege innerhalb der Orte folgen mit AP5–AP7.
- **AP2 – Charakter erstellen und Spielstand anlegen** (umgesetzt): Beim
  ersten Start ohne Spielstand zeigt der Start-Screen direkt die
  Charaktererstellung – große Live-Vorschau (Astronaut als Vektorgrafik), zwei
  Pfeil-Karussells (Frisur mit 4, Gesichtsform mit 3 Optionen) und zwei
  Farbpaletten (Haare, Anzug, je 6 Farben), jede Auswahl sofort sichtbar. Der
  Raketen-Start-Button legt den Spielstand an und startet in die Spielwelt;
  mit vorhandenem Spielstand startet die App direkt dort. Zentraler Zustand
  (`GameState` als ChangeNotifier, bereitgestellt über `ZustandScope`) mit
  Startgeld 2,00 €, Sparziel 5,00 €, XP/Level-Modell; Speicherung als
  JSON-Datei über `DateiPersistenz` (neue Abhängigkeit: `path_provider`).
- **AP1 – Grundgerüst und App-Identität** (umgesetzt): Flutter-Projekt mit
  minSdk 28, eigenem App-Icon (Adaptive Icon + PNG-Mipmaps), Start-Screen mit
  Navigation zur Spielwelt, Theme und Service-Schnittstellen
  (Persistenz/Sprache/Sound) mit In-Memory-Fakes, Unit- und Widget-Tests.
  Spielwelt ist noch ein Platzhalter; Charaktererstellung, Orte, Begleitfigur
  und Minispiele folgen in AP2–AP9.
