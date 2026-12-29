## 1. Architektur

`GameState` bleibt die einzige Wahrheitsquelle für `soundAn`, `spracheAn` und `alter`; die Abschaltung von Ton und Sprache läuft als Dekorator um die bestehenden Dienste. Dadurch muss keine Aufrufstelle geändert werden und auch die Tasten der Sperre folgen ab AP2 automatisch dem Ton-Schalter. Der Zustand der Sperre (Aufgabe, Eingabe, Fehlerzähler) lebt lokal im Widget, weil er nicht persistiert wird. Entwurfsentscheidung: der Zufall wird als `Random` injiziert, damit AK2–AK4 deterministisch prüfbar sind.

## 2. Module und Verzeichnisstruktur

- `lib/core/state/game_state.dart` (AP2): Felder `soundAn`, `spracheAn`, Persistenz, Setter.
- `lib/core/services/schaltbar.dart` (AP2, neu): `SchaltbarerSoundService`, `SchaltbarerSpeechService`. Beide implementieren die Schnittstelle des umhüllten Dienstes; `play`/`speak` tun bei `an() == false` nichts, `stop` wird immer weitergeleitet.
- `lib/ui/screens/eltern/ziffernfeld.dart` (AP1, neu): `Ziffernfeld`, zustandsloser Baustein mit Callbacks `onZiffer`, `onLoeschen`, `onOk`.
- `lib/ui/screens/eltern/sperre_screen.dart` (AP1, neu): `SperreScreen`, Konstruktorparameter `Random? random`, Standard `Random()`.
- `lib/ui/screens/eltern/eltern_screen.dart` (AP1 neu, AP2 erweitert): `ElternScreen` — in AP1 nur Alters-Picker, in AP2 zusätzlich die beiden Schalter.
- `lib/ui/routes.dart`: zwei neue Routen nach dem bestehenden Namensschema.
- `lib/ui/screens/world_screen.dart`: Knopftausch `kosmo_knopf` → `eltern_knopf`.
- `lib/ui/theme.dart`: nur, wenn Tokens aus Abschnitt 5 fehlen.
- `lib/app.dart` (AP2): Wrapper an der Stelle einhängen, an der die Dienste bereitgestellt werden.

## 3. Datenmodell und Zustand

`GameState`: `bool soundAn = true`, `bool spracheAn = true`. `toJson` schreibt beide Felder, `fromJson` liest sie als `json['soundAn'] as bool? ?? true` (gleiches Muster für `spracheAn`). Setter `setSoundAn(bool)` und `setSpracheAn(bool)` nach dem Muster des bestehenden `levelAufstiegGefeiert`-Setters: Feld setzen und speichern. `alter` samt Setter bleibt unverändert.

Wrapper: `SchaltbarerSoundService(inner, an: () => gameState.soundAn)`, Sprachausgabe analog. Geändert wird der Zustand nur durch die Setter aus der Eltern-Seite; gelesen wird er über die `an()`-Rückfragen der Wrapper.

`SperreScreen` (lokal, nicht persistiert): `_a`, `_b` (je 12–19, verschieden), `_eingabe` (String, höchstens 3 Ziffern), `_fehler` (0–3).

## 4. Screens und Bedienung

Zielgruppe: Spielwelt für Kinder ab etwa 4–10, Sperre und Eltern-Seite für Erwachsene. Zielgeräte Tablets ab Fire HD 10; das Layout muss zusätzlich auf dem Testgerät des Owners (Pixel 7 Pro im Querformat, breit und flach) ohne Scrollen bedienbar bleiben.

**Spielwelt**: `eltern_knopf` übernimmt Position und Größe des bisherigen `kosmo_knopf`, also oben in der Leiste neben Level, Geld, Garderobe und Rakete. `Symbol.schloss`, Label „Für Eltern“. Tippen öffnet die Sperre. Von der Spielwelt aus gibt es keinen anderen Weg, das Alter zu ändern.

**Sperre** (Zweck: Erwachsene hindurch, Kinder draußen):
- Kopfzeile: links Textknopf „Zurück“ (Touchziel mindestens 48 dp), Titel „Für Eltern“.
- Aufgabenfläche: Einleitung „Wie viel ist“ klein, darunter die Aufgabe „17 × 14“ sehr groß, darunter die Eingabezeile als flache Karte mit der getippten Zahl groß zentriert; ist sie leer, steht ein dezenter Platzhalter.
- Ziffernfeld rechts, Raster 3×4: 1 2 3 / 4 5 6 / 7 8 9 / Löschen 0 OK. „Löschen“ und „OK“ sind Texttasten in gleicher Zellgröße, Schrift eine Stufe kleiner als die Ziffern; „OK“ im hervorgehobenen Knopfstil der App, falls vorhanden.
- „Löschen“ entfernt die letzte Ziffer, bei leerer Eingabe passiert nichts. Zifferntasten hängen an, solange weniger als 3 Stellen getippt sind. „OK“ mit leerer Eingabe macht nichts.
- Richtige Lösung: Weiterleitung zur Eltern-Seite (ersetzt die Sperre in der Route, damit „Zurück“ dort nicht erneut auf die Sperre führt).
- Falsche Lösung: Fehlerzähler steigt, neue Aufgabe, Eingabe geleert, Hinweis „Das stimmt nicht. Noch 2 Versuche.“ (dann „Noch 1 Versuch.“). Nach dem dritten Fehler schließt die Sperre zurück zur Spielwelt.
- Beim nächsten Öffnen beginnt die Sperre von vorn (Zähler 0, neue Aufgabe).
- Keine Sprachausgabe der Aufgabe. Tastentipps spielen den bestehenden Tipp-Sound.

**Eltern-Seite** (Endzustand, AP2):
- Kopfzeile: links Textknopf „Zurück“, Titel „Für Eltern“.
- Zentrierte Karte mit drei Zeilen: Schalter „Töne“, Schalter „Sprachausgabe“, Zeile „Alter des Kindes“ mit dem Alters-Picker.
- Alters-Picker: Knopfreihe mit denselben Alterswerten wie die Pflichtabfrage, gespeichertes Alter voreingestellt und mit der Akzentfarbe gefüllt. Entspricht damit der Optik der Pflichtabfrage.
- Alles wirkt sofort und wird beim Ändern gespeichert; es gibt keinen Speichern-Knopf.
- „Zurück“ kehrt zur Spielwelt zurück.
- AP1-Fassung: gleicher Aufbau ohne die beiden Schalterzeilen.

## 5. Gestaltung

Farben, Schriften, Radien und Abstände ausschließlich aus `lib/ui/theme.dart`; neue Tokens nur anlegen, wenn kein vorhandenes passt, benannt nach dem bestehenden Schema.

- Flächen: Sperre und Eltern-Seite nutzen den Hintergrund der Pflichtabfrage; Aufgabenfläche, Eingabezeile und Einstellungskarte nutzen das vorhandene Karten-Flächen-Token.
- Einordnung nach Rolle: Aufgabe und Eingabe in der größten vorhandenen Textart (Tablet: Aufgabenzahl rund 72–96 logische Pixel), Titel in der vorhandenen Überschriftenart, Tastenbeschriftung und Zeilen in der normalen Textart, Fehlertext in der kleinen Textart mit der vorhandenen Hinweis- bzw. Akzentfarbe.
- Zifferntasten: quadratisch, Kantenlänge eine Drittel der verfügbaren Feldbreite, begrenzt auf 64 bis 104 dp; Lücken aus dem vorhandenen Abstand-Token (16/24 dp). Schalterzeilen 56 dp hoch, Schalter als Flutter-Switch mit Aktivfarbe aus dem Akzent-Token, sofern die App keine eigene Schalter-Optik hat.
- Keine Material-Icons, keine Zeichnungen im Code: „Zurück“, „Löschen“, „OK“ sind reine Texttasten, das Schloss kommt aus `Symbol.schloss`.
- Bewegung: nur der Standard-Routenübergang; bei einem Fehler blende ich den Hinweis in 200 ms ein und schüttle die Eingabezeile einmal about 300 ms um 8 dp. Keine Dauereffekte auf diesen Screens (Akku und Performance).

## 6. Leistung

Schwächste Zielhardware: Fire HD 10. Budget: 60 Bild pro Sekunde bei Tipp-Interaktion und Routenübergang — beide neuen Screens sind statisch, es läuft kein Ticker; das Schütteln ist eine kurze Transform-Animation. Kaltstart höchstens 100 ms über dem bisherigen Wert, da keine Pakete und Assets dazukommen. Speicherzuwachs unter 2 MB (Wrapper und lokale Felder, keine Bilder). Übergänge nutzen die bestehenden Standard-Übergänge, kein zusätzliches Nachladen.

## 7. Tests

Unit (`test/unit`): GameState-Roundtrip von `soundAn`/`spracheAn` in true und false sowie Laden eines JSON ohne diese Felder (AK8); Wrapper mit `FakeSoundService`/`FakeSpeechService`: bei aus bleibt die Fake-Liste nach `play`/`speak` leer und `stop` ruft den Fake auf, bei an wird weitergeleitet (AK7); Faktorziehung über 200 Seeds: beide Werte in 12–19 und verschieden.

Widget und Goldens (`test/ui`, `test/langsam`): Spielwelt mit `eltern_knopf` (ersetzt vorhandene Aufnahmen), Sperre mit festem Seed, Eltern-Seite in der Fassung des jeweiligen Pakets, alles in Tablet-Größe mit geladenen Schriften.

Abnahme (`test/abnahme`): Nutzerflüsse mit festem Seed für AK1–AK7: Knopf vorhanden und `kosmo_knopf` weg; Tippen öffnet Sperre mit Ziffernfeld; falsche Lösung ×3 öffnet nichts und schließt; richtige Lösung öffnet die Eltern-Seite, geändertes Alter überlebt das Neuladen; Ton-Schalter erreichbar, Zustand überlebt Neuladen. Bestehende Tests zur Pflichtabfrage laufen unverändert weiter.

## 8. Prüfbarkeit der Akzeptanzkriterien

- AK1 [test]: `find.byKey('eltern_knopf')` vorhanden, `kosmo_knopf` abwesend, Tippen öffnet die Sperre — prüfbar.
- AK2 [test]: mit festem Seed Aufgabe im Widget ablesen, Bereich und Verschiedenheit über mehrere Öffnungen stichprobenartig prüfen; Ziffernfeld über Textfinder — prüfbar.
- AK3 [test]: falsche Eingabe, Eltern-Seite nie im Baum; nach drei Fehlern Sperre weg, Spielwelt sichtbar — prüfbar.
- AK4 [test]: richtige Lösung, Alter im Picker wählen, GameState und Neuladen prüfen — prüfbar.
- AK5 [test]: bestehender Pflichtabfrage-Test bleibt unverändert grün — prüfbar.
- AK6 [test]: über Sperre zur Eltern-Seite, Schalter „Töne“ umlegen, Wert und Neuladen prüfen — prüfbar.
- AK7 [test]: Unit-Tests mit den Fakes — prüfbar.
- AK8 [test]: Unit-Tests am JSON-Roundtrip — prüfbar.
- AK9 [schritte]: `flutter analyze`, `flutter test --exclude-tags langsam`, `flutter test --tags langsam` — in den Werkzeugen der Factory vorhanden.
- AK10 [manuell]: Goldens für Spielwelt, Sperre und Eltern-Seite liegen nach der Umsetzung in `build/abnahme-bilder` vor; der Owner vergleicht gegen diesen Entwurf — nur von Hand prüfbar, passt.

Alle Kriterien sind mit der angegebenen Prüfart in diesem Entwurf prüfbar; keine Rückfrage an die Spezifikation nötig.

## 9. Zuordnung zu den Arbeitspaketen

**AP1 — Eltern-Bereich mit Sperre öffnen und Alter ändern (AK1–AK5)**
- Neu: `lib/ui/screens/eltern/ziffernfeld.dart`, `sperre_screen.dart`, `eltern_screen.dart` (nur Alters-Picker).
- Ändern: `lib/ui/routes.dart` (zwei Routen), `lib/ui/screens/world_screen.dart` (Knopftausch), `lib/ui/theme.dart` (nur fehlende Tokens).
- Tests: neuer Abnahmetest zuerst (schlägt heute fehl), dann Änderung; bestehende Tests und Goldens in `test/ui` und `test/langsam` anpassen, neue Goldens Sperre und Eltern-Seite (AP1-Fassung).

**AP2 — Töne und Sprachausgabe ausschalten und speichern (AK6–AK10)**
- Ändern: `lib/core/state/game_state.dart` (Felder + Setter), `lib/app.dart` (Wrapper-Einhängung), `lib/ui/screens/eltern/eltern_screen.dart` (Schalter „Töne“, „Sprachausgabe“), `lib/ui/theme.dart` (nur fehlende Tokens).
- Neu: `lib/core/services/schaltbar.dart`.
- Tests: neue Unit-Tests (AK7, AK8) und Abnahmetest (AK6) zuerst; Golden der Eltern-Seite in der Endfassung neu erzeugen.

Schnitt und Reihenfolge entsprechen der Spezifikation; AP2 baut auf AP1 auf.

## 10. Risiken

- Bestehende Goldens und Tests zeigen `kosmo_knopf` und die alte Alters-Änderung von der Spielwelt; sie dürfen nur auf das neue Verhalten angepasst, nie abgeschwächt werden.
- Ohne injizierbaren Zufall wären AK2–AK4 nicht deterministisch; der Parameter ist im Entwurf vorgesehen und muss in allen Tests genutzt werden.
- Das Testgerät des Owners ist ein Smartphone im Querformat: Das zweispaltige Layout greift erst ab 600 dp Breite, darunter stapeln Aufgabenfläche und Ziffernfeld untereinander; die Höhe muss ohne Scrollen ausreichen.
- Die Alterswerte der Pflichtabfrage werden importiert, wenn sie als Konstante vorliegen; andernfalls wird die Liste im Eltern-Verzeichnis mit identischen Werten angelegt, damit die Pflichtabfrage-Datei für AK5 unangetastet bleibt (Entwurfsentscheidung).
- Sollte die App bereits eine eigene Schalter-Optik haben, geht sie dem Standard-Switch vor; die Entwicklung entscheidet das am Bestand, ohne neue Werte außerhalb von `theme.dart`.
