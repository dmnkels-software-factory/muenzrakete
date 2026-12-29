## Entwurf AP1 – Wahl deutlich markieren, Name unter der Reihe

### 1. Architektur
Unverändert: Flutter-App, der Weltenbildschirm zeigt eine Reihe aus `PlanetenKarte`-Widgets; die gewählte Planet-Id ist bereits Zustand des Screens. Die Änderung ist rein darstellerisch und bleibt in den zwei im Auftrag genannten Dateien: Die Karte rendert die Markierung abhängig von „gewählt“, der Screen rendert darunter genau einen Namenstext. Kein neuer Zustand, kein neues Paket – der Auftrag schließt beides aus.

### 2. Module und Verzeichnisstruktur
- `lib/ui/widgets/planeten_karte.dart` – Karte eines Planeten. Neu: beim gewählten Planet FortschrittsRing groesse 72, Rahmen AppColors.primaerHell, Breite 4; nicht gewählte unverändert (64).
- `lib/ui/screens/world/world_screen.dart` – Aufruf der Karten. Neu: direkt unter der Reihe einmal `WeltKatalog.welt(gewaehlteId).name` als Text mit Key `planet_name`, Stil AppText.hinweis; Reihenabstand nur bei Bedarf verkleinern.
- `lib/ui/theme.dart` – bleibt unangetastet, außer es fehlen Konstanten für 72, 4 oder ein kleinerer Reihenabstand; dann genau diese ergänzen (Annahme 1 der Spezifikation).
- `WeltKatalog` (unverändert) – Namensquelle.
- `test/abnahme/` – neuer Widget-Test; Goldens in `test/ui` und `test/langsam` neu erzeugen.

### 3. Datenmodell und Zustand
Kein neuer Typ. Zustand: die bereits vorhandene gewählte Planet-Id des Weltenbildschirms, geändert nur durch die bestehende Tipp-Aktion auf eine freie Karte. Abgeleitet, nicht gespeichert: `istGewaehlt = kartenId == gewaehlteId` und `name = WeltKatalog.welt(gewaehlteId).name`, beides bei jedem Build neu bestimmt.

### 4. Screens und Bedienung
Nur der Weltenbildschirm ändert sich.
- Reihenfolge oben nach unten: Kopfzeile (unverändert), Planeten-Reihe, darunter einmal der Name des gewählten Planeten (zentriert, eine Zeile), darunter die drei Orte (unverändert).
- Gewählte Karte: 72 dp Ring mit 4 dp hellem Rand; übrige Karten 64 dp wie bisher.
- Bedienung: Tipp auf eine freie Karte wechselt die Wahl, gesperrte bleiben wie bisher. Trefferflächen der Karten bleiben mit 64–72 dp groß genug für Kinderhände.
- Rückmeldung: Markierung und Name springen sofort auf die neue Wahl – für ein 6-jähriges Kind die klare Bestätigung „da bin ich gelandet“, ohne zusätzlichen Text oder Dialog.
- Kompakt 891x411: Der Name behält seinen festen Platz unter der Reihe; der vertikale Abstand der Reihe wird so weit verkleinert, bis nichts überläuft. Keine Scrollfläche einführen (Entwurfsentscheidung: nur zwei Dateien erlaubt, Struktur bleibt).

### 5. Gestaltung
- Farben: Rand des gewählten Planeten AppColors.primaerHell; alles andere unverändert.
- Maße: gewählt 72 dp, sonst 64 dp; Randbreite 4 dp.
- Typografie: Name in AppText.hinweis, zentriert, eine Zeile (maxLines 1, Ellipsis als Fallback – Entwurfsentscheidung, damit ein langer Name das Kompaktlayout nicht drückt).
- Abstand: vorhandener Reihenabstand; bei Overflow kleinerer Wert aus theme.dart.
- Bewegung: keine neue Animation (Entwurfsentscheidung): Der Auftrag nennt exakte Werte, Annahme 1 erlaubt nur diese drei Konstanten, und statisches Umschalten hält die Goldens deterministisch.

### 6. Leistung
Minimum Fire HD 10 / Lenovo Tab M10 Plus. Budget: 60 fps im Weltenbildschirm, Startzeit und Speicher unverändert. Eingehalten: zwei Widget-Änderungen, ein zusätzlicher Text, kein Bild, keine Animation, kein Zustandsobjekt; Rebuilds nur bei Wahl-Wechsel.

### 7. Tests
- Unit: keine neuen, es entsteht keine Logik.
- Widget/Abnahme, neu in `test/abnahme/`: (a) genau ein `planet_name`, Text „MünzRakete“; (b) nach Wahl eines freien Planeten dessen über WeltKatalog bestimmten Name; (c) FortschrittsRing des gewählten Planeten groesse 72, Rahmen primaerHell, Breite 4, nicht gewählte unverändert; (d) kein Overflow bei 891x411 und 1280x800 dp; (e) keine Überlappung per Rechteck-Vergleich: Karten untereinander, Karten gegen Name, Name unterhalb der Reihe, Name gegen Orte.
- Goldens: betroffene Dateien in `test/ui` und `test/langsam` neu erzeugen und ansehen.
- Bestehende Tests nur anpassen, wo sie 64 oder alte Goldens festschreiben.

### 8. Prüfbarkeit
- AK1 `test` – Ring-Eigenschaften sind im Widget-Test ablesbar. ✔
- AK2 `test` – Key, Stil und Inhalt des einen Textes sind prüfbar. ✔
- AK3 `test` – Overflow meldet der Widget-Test selbst, Überlappung über Rechteck-Vergleich, beides bei beiden Größen. ✔
- AK4 `schritt:flutter analyze`, `schritt:flutter test --exclude-tags langsam`, `schritt:flutter test --tags langsam`. „Goldens neu erzeugt“ ist mitgedeckt: Golden-Tests wären mit alten Dateien rot. ✔
- AK5 `manuell` – Sichtprüfung der neuen Goldens (größerer Planet mit hellem Rand, Name einmal unter der Reihe, nichts überlappt); den Sachverhalt selbst decken AK1–AK3 ab. ✔

Alle Kriterien sind einer Prüfart zugeordnet, keine Rückfrage nötig.

### 9. Zuordnung zu den Arbeitspaketen
AP1 (einziges Paket) deckt alles: `theme.dart` (nur fehlende Konstanten), `planeten_karte.dart` (Markierung), `world_screen.dart` (Name, Abstand), neuer Test in `test/abnahme/`, Goldens in `test/ui` und `test/langsam`. Reihenfolge im Paket: 1) rot-zuerst-Test, 2) Implementierung, 3) `flutter analyze` + `flutter test`, 4) Goldens neu erzeugen und ansehen.

### 10. Risiken
- `FortschrittsRing` hat womöglich keine Parameter für Rahmenfarbe/-breite: dann minimale Parameter am Widget ergänzen (erlaubte Stelle), nicht zeichnen.
- Die zusätzliche Textzeile drückt bei 891x411: Reihenabstand verkleinern; zeigt sich zuverlässig erst im Test.
- Zahl der betroffenen Goldens kann groß sein: nur betroffene neu erzeugen, Diffs sichten.
- Der Wechsel schaltet hart um: Falls der Owner später eine weiche Animation möchte, eigener Nachtrag (bräuchte eine Zeitkonstante in theme.dart).
