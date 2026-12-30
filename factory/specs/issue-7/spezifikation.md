## Spezifikation

### 1. Ziel
Das Haus-Symbol bedeutet in der App überall dasselbe: zurück zur Spielwelt bzw. zum Start. Ein Schritt zurück – etwa aus dem Minispiel zum Ort – bekommt das Pfeil-Symbol, und die Zurück-Geste verhält sich wie dieser Pfeil.

### 2. Umfang
- `lib/ui/widgets/minigame_rahmen.dart`: Knopf im Minispiel (rund um Zeile 240) von `Symbol.haus` auf `Symbol.pfeilLinks`; Ziel und Semantik bleiben.
- Prüfen und falls nötig anpassen aller Knöpfe mit `Symbol.haus` in `ort_rahmen.dart`, `bank.dart`, `ankleide_screen.dart`, `world_screen.dart`.
- Neuer Abnahmetest in `test/abnahme/` für den Zurück-Knopf im Minispiel.
- Von der Änderung betroffene Goldens in `test/ui` und `test/langsam` neu erzeugen und ansehen.

**Nicht im Umfang:** neue Knöpfe oder Navigationsschritte, andere Symbole, Icon-Redesign, Material-Icons, neue Pakete, Änderungen am Verhalten der Zurück-Geste außerhalb des Minispiels.

### 3. Anforderungen
1. Der Knopf im Minispiel-Rahmen (`lib/ui/widgets/minigame_rahmen.dart`, rund um Zeile 240) zeigt `Symbol.pfeilLinks` statt `Symbol.haus`; Tippen führt unverändert zum Ort, Ziel und Semantik bleiben.
2. In `ort_rahmen.dart`, `bank.dart`, `ankleide_screen.dart`, `world_screen.dart` trägt jeder Knopf `Symbol.haus` nur dann, wenn sein Ziel die Spielwelt oder der Start ist; jeder Knopf für einen Schritt zurück zeigt `Symbol.pfeilLinks`.
3. Die Zurück-Geste im Minispiel führt wie der Pfeil-Knopf zum Ort.
4. Vorher `factory/KONVENTIONEN.md` lesen; nur die genannten Stellen ändern; keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, Werte nur aus `lib/ui/theme.dart`.
5. Reihenfolge: erst der heute fehlschlagende Abnahmetest in `test/abnahme/`, dann die Änderung, dann `flutter analyze` und `flutter test`, dann betroffene Goldens mit `flutter test --update-goldens` neu erzeugen und ansehen.
6. Bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben; nie abschwächen.

### 4. Akzeptanzkriterien
1. Öffnet man ein Minispiel, zeigt der Knopf oben links den linken Pfeil (`Symbol.pfeilLinks`) statt des Hauses; ein Tippen darauf führt zum Ort. [test]
2. Löst man im Minispiel die Zurück-Geste aus, landet man wie beim Tippen auf den Pfeil-Knopf beim Ort. [test]
3. Der neue Abnahmetest für den Minispiel-Zurück-Knopf liegt in `test/abnahme/` und `flutter test test/abnahme` läuft grün. [schritt:flutter test test/abnahme]
4. Auf den geprüften Bildschirmen (Ort-Rahmen, Bank, Ankleide, Spielwelt) gilt: Jeder Knopf mit Haus-Symbol führt zur Spielwelt bzw. zum Start; jeder Knopf für einen Schritt zurück zeigt den linken Pfeil (`Symbol.pfeilLinks`). [test]
5. `flutter analyze` läuft ohne Befunde. [schritt:flutter analyze]
6. `flutter test --exclude-tags langsam` läuft grün. [schritt:flutter test --exclude-tags langsam]
7. Die betroffenen Golden-Tests in `test/ui` und `test/langsam` laufen mit neu erzeugten Goldens grün. [schritt:flutter test --tags langsam]

### 5. Annahmen
- „Start“ und „Spielwelt“ sind die einzigen zulässigen Ziele für `Symbol.haus`; jedes andere Ziel (z. B. der Ort aus einem Minispiel) gilt als „einen Schritt zurück“ und bekommt `Symbol.pfeilLinks`. Begründung: Das Issue nennt die Dateien, aber nicht die Einzelziele aller Knöpfe.
- Als „Zurück-Geste“ gilt die System-zurück-Geste von Android; sie soll im Minispiel auf denselben Bildschirm führen wie der Pfeil-Knopf.
- Nur die von der Symboländerung betroffenen Goldens werden neu erzeugt.

### 6. Offene Punkte (blockieren die Umsetzung nicht)
- Die Angabe „rund um Zeile 240“ kann sich inzwischen verschoben haben; die Entwicklung lokalisiert den Knopf im Minispiel-Rahmen selbst.
- Zeigt ein Knopf auf der Spielwelt selbst bereits das Haus und führt zur Spielwelt, bleibt er unverändert.

### 7. Arbeitspakete
**AP1 – Im Minispiel führt der Pfeil-Knopf zum Ort**
- Ziel: Der Zurück-Knopf im Minispiel zeigt `Symbol.pfeilLinks` und führt zum Ort; die Zurück-Geste verhält sich genauso.
- Kriterien: 1, 2, 3
- Benötigt: keine

**AP2 – Haus nur noch zur Spielwelt oder zum Start**
- Ziel: Alle Knöpfe mit `Symbol.haus` in `ort_rahmen.dart`, `bank.dart`, `ankleide_screen.dart`, `world_screen.dart` zeigen das Haus nur bei Ziel Spielwelt/Start, sonst den linken Pfeil.
- Kriterien: 4, 5, 6, 7
- Benötigt: keine (wird nach AP1 umgesetzt)
