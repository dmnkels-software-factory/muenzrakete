**Ziel**

Die App bekommt einen Eltern-Bereich hinter einer Erwachsenen-Sperre (Rechenaufgabe mit Ziffernfeld), in dem sich Töne, Sprachausgabe und Alter einstellen lassen. In der Spielwelt ersetzt der Knopf „Für Eltern“ den bisherigen Alters-Knopf, und die Zustände von Ton und Sprache werden im Spielstand gespeichert.

**Umfang**

- Spielstand (`lib/core/state/game_state.dart`): neue Felder `soundAn` und `spracheAn` (Standard `true`) mit Persistenz und Settern.
- Neue Dienste `SchaltbarerSoundService` und `SchaltbarerSpeechService` in `lib/core/services/schaltbar.dart`, Einhängung in `app.dart`.
- Eltern-Bereich unter `lib/ui/screens/eltern/`: Sperre (a × b, Faktoren zufällig 12–19 und verschieden, Ziffernfeld, nach 3 Fehlern schließen) und Eltern-Seite (Schalter „Töne“, Schalter „Sprachausgabe“, Alters-Picker); Route in `lib/ui/routes.dart`.
- Spielwelt: Knopf `eltern_knopf` (`Symbol.schloss`, Label „Für Eltern“) ersetzt den Alters-Knopf `kosmo_knopf`.
- Abnahmetests in `test/abnahme/`, angepasste bestehende Tests, neu erzeugte Goldens in `test/ui` und `test/langsam`.

**Nicht im Umfang**

- Änderungen an der Pflichtabfrage des Alters beim ersten Start (bleibt unverändert).
- Material-Icons, Zeichnungen im Code, neue Pakete (Konventionen).
- Ein Ton-Schalter außerhalb des Eltern-Bereichs.
- Andere Bildschirme, Spiele, Fehlerberichte (Sentry), Versionssprung und Auslieferung (macht die Factory).

**Anforderungen**

1. `game_state.dart`: Felder `bool soundAn` und `bool spracheAn`, Standard `true`; Aufnahme in `toJson` und `fromJson` (`json['soundAn'] as bool? ?? true`); Setter, die wie `levelAufstiegGefeiert` speichern.
2. Neu `lib/core/services/schaltbar.dart`: `SchaltbarerSoundService` und `SchaltbarerSpeechService` umhüllen den echten Dienst und prüfen eine Funktion `bool an()`; bei aus tun `play` und `speak` nichts, `stop` bleibt; Einhängung in `app.dart`.
3. Neu `lib/ui/screens/eltern/`: Sperre und Eltern-Seite; Route in `lib/ui/routes.dart` ergänzen.
4. Sperre: Rechenaufgabe a × b mit Ziffernfeld; beide Faktoren zufällig 12–19 und verschieden; falsche Lösung öffnet nichts; nach 3 Fehlern schließt die Sperre.
5. Eltern-Seite: Schalter „Töne“, Schalter „Sprachausgabe“ und Alters-Picker; Änderungen wirken sofort und werden gespeichert.
6. `world_screen.dart`: Knopf mit Key `eltern_knopf`, `Symbol.schloss` und Label „Für Eltern“ ersetzt den Alters-Knopf `kosmo_knopf`; das Alter lässt sich nur noch im Eltern-Bereich ändern.
7. Die Pflichtabfrage des Alters beim ersten Start bleibt unverändert.
8. Arbeitsweise: zuerst `factory/KONVENTIONEN.md` lesen; nur die genannten Stellen ändern; keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, Werte nur aus `lib/ui/theme.dart`. Reihenfolge: 1. Test in `test/abnahme/`, der heute fehlschlägt; 2. Änderung; 3. `flutter analyze` und `flutter test`; 4. betroffene Goldens mit `flutter test --update-goldens` für `test/ui` und `test/langsam` neu erzeugen und ansehen. Bestehende Tests nur anpassen, wo sie altes Verhalten festschreiben, nie abschwächen.

**Akzeptanzkriterien**

- AK1: Der Knopf „Für Eltern“ (Key `eltern_knopf`, `Symbol.schloss`, Label „Für Eltern“) ersetzt den bisherigen Alters-Knopf `kosmo_knopf` in der Spielwelt; das Alter lässt sich von der Spielwelt aus nicht mehr ändern. [test]
- AK2: Tippen auf den Knopf öffnet die Sperre mit einer Rechenaufgabe a × b und einem Ziffernfeld; beide Faktoren sind zufällig aus 12–19 und verschieden. [test]
- AK3: Eine falsche Lösung öffnet den Eltern-Bereich nicht; nach drei falschen Lösungen schließt die Sperre. [test]
- AK4: Nach der richtigen Lösung öffnet sich die Eltern-Seite; das dort mit dem Alters-Picker eingestellte Alter wird gespeichert und überlebt den Neustart. [test]
- AK5: Die Pflichtabfrage des Alters beim ersten Start bleibt unverändert. [test]
- AK6: Der Ton-Schalter ist über den Knopf „Für Eltern“ von der Spielwelt aus erreichbar; sein Zustand überlebt den Neustart. [test]
- AK7: Töne aus: `FakeSoundService` bleibt leer (play stumm, stop bleibt wirksam). Sprache aus: `FakeSpeechService` bleibt leer (speak stumm, stop bleibt wirksam). [test]
- AK8: `soundAn` und `spracheAn` überleben das Neuladen des Spielstands; ein alter Spielstand ohne diese Felder lädt mit `true`. [test]
- AK9: `flutter analyze` und `flutter test` sind grün; die betroffenen Goldens in `test/ui` und `test/langsam` sind neu erzeugt. [schritt:flutter analyze, schritt:flutter test --exclude-tags langsam, schritt:flutter test --tags langsam]
- AK10: Spielwelt mit „Für Eltern“-Knopf, Sperre und Eltern-Seite entsprechen dem Entwurf. [manuell]

**Annahmen**

- Ziffernfeld als Raster mit den Ziffern 0–9 sowie Texttasten „Löschen“ und „OK“: Material-Icons sind laut Konventionen verboten, Texttasten brauchen keine Symbole.
- Die Sperre würfelt bei jedem Öffnen eine neue Aufgabe; nach jedem Fehler kommt eine neue Aufgabe, der Fehlerzähler steigt; nach 3 Fehlern kehrt sie zur Spielwelt zurück; beim nächsten Öffnen beginnt sie von vorn (kein dauerhaftes Entsperren).
- Die Eltern-Seite trägt den Titel „Für Eltern“; die Schalter heißen „Töne“ und „Sprachausgabe“ (Wortlaut aus dem Issue); der Alters-Picker entspricht der Pflichtabfrage (dieselben Alterswerte, gespeichertes Alter voreingestellt); Schalter wirken sofort, es gibt keinen extra Speichern-Knopf.
- Die Sperre nutzt keine Sprachausgabe – die Aufgabe soll Kindern nicht vorgelesen werden; Tastentipps dürfen Töne spielen und folgen dem Ton-Schalter.
- Beim Verlassen der Eltern-Seite kehrt die App zur Spielwelt zurück.
- Das „Sichten“ der Goldens aus dem Issue läuft über den UI-Vergleich der Abnahme; für den Owner bleibt dafür AK10.

**Offene Punkte** (blockieren die Umsetzung nicht)

- Ob der Eltern-Bereich später weitere Einstellungen aufnimmt (z. B. Fehlerberichte).
- Ob die Spielwelt künftig einen direkten Ton-Schalter außerhalb des Eltern-Bereichs braucht.

**Arbeitspakete**

**AP1 – Eltern-Bereich mit Sperre öffnen und Alter ändern**
- Ziel: Hinter dem Knopf „Für Eltern“ öffnet eine Erwachsenen-Sperre den Eltern-Bereich, in dem sich das Alter ändern lässt.
- Kriterien: AK1–AK5
- Braucht: keine
- Hinweis: Die Eltern-Seite enthält in AP1 nur den Alters-Picker; die beiden Schalter kommen mit AP2, damit keine toten Bedienelemente entstehen.

**AP2 – Töne und Sprachausgabe ausschalten und speichern**
- Ziel: In der Eltern-Seite schalten zwei Schalter Töne und Sprachausgabe ab; die Einstellung wirkt sofort und überlebt den Neustart.
- Kriterien: AK6–AK10
- Braucht: AP1
