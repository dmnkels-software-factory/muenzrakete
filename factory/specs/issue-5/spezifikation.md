## 1. Ziel
Der im Weltenbildschirm gewählte Planet ist auf einen Blick erkennbar: größer, mit hellem Rahmen, und sein Name steht einmal unter der Planeten-Reihe. Beim Wechsel zieht die Markierung und der Name mit, ohne dass bei 891x411 dp etwas überläuft.

## 2. Umfang
- `lib/ui/widgets/planeten_karte.dart`: gewählter Planet mit FortschrittsRing groesse 72, Rahmen AppColors.primaerHell, Breite 4.
- Aufruf in `lib/ui/screens/world/world_screen.dart`: Name des gewählten Planeten (WeltKatalog.welt(id).name, AppText.hinweis, Key `planet_name`) einmal unter der Reihe; Reihenabstand bei Bedarf verkleinern.
- Neuer Abnahmetest in `test/abnahme/`, betroffene Goldens in `test/ui` und `test/langsam` neu erzeugen.

**Nicht im Umfang:** eigene Motive je Planet (das Issue-Kriterium „Jeder Planet hat ein eigenes Motiv“ gilt laut Schritt 4 des Auftrags hier nicht und folgt erst mit Bildern vom Owner), neue Pakete, Material-Icons, Zeichnungen im Code.

## 3. Anforderungen
1. Der gewählte Planet hat FortschrittsRing groesse 72 (statt 64), Rahmen AppColors.primaerHell, Breite 4; nicht gewählte Planeten sind unverändert.
2. Unter der Planeten-Reihe wird genau einmal der Name des gewählten Planeten gezeigt: WeltKatalog.welt(id).name, AppText.hinweis, Key `planet_name`.
3. `planet_name` zeigt zu Beginn „MünzRakete“, nach Wahl eines anderen freien Planeten dessen Namen.
4. Bei 891x411 dp und 1280x800 dp gibt es keinen Overflow und keine Überlappung von Planetenkarten, Name und Orten; nötigenfalls Abstand der Reihe verkleinern.
5. Ein neuer Abnahmetest in `test/abnahme/` belegt Name, Wechsel und Overflow-Freiheit (vorher rot, nachher grün).
6. `flutter analyze` und `flutter test` sind grün; betroffene Goldens in `test/ui` und `test/langsam` sind neu erzeugt und angesehen.
7. Geändert werden nur `lib/ui/widgets/planeten_karte.dart` und der Aufruf in `lib/ui/screens/world/world_screen.dart` (plus Tests/Goldens); keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, Werte nur aus `lib/ui/theme.dart`. Bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben, nie abschwächen.

## 4. Akzeptanzkriterien
- AK1: Der gewählte Planet hat FortschrittsRing groesse 72, Rahmen AppColors.primaerHell, Breite 4; nicht gewählte sind unverändert.
- AK2: Unter der Planeten-Reihe gibt es genau einen Text mit Key `planet_name`, Stil AppText.hinweis, Inhalt WeltKatalog.welt(id).name des gewählten Planeten: zu Beginn „MünzRakete“, nach Wahl eines anderen freien Planeten dessen Name.
- AK3: Bei 891x411 dp und 1280x800 dp gibt es keinen Overflow und keine Überlappung von Planetenkarten, Name und Orten.
- AK4: `flutter analyze` und alle Tests (ohne und mit Tag langsam) laufen grün; die betroffenen Goldens in `test/ui` und `test/langsam` sind neu erzeugt.
- AK5: Die neu erzeugten Goldens in `test/ui` und `test/langsam` sind angesehen: gewählter Planet größer mit hellem Rahmen, Name einmal unter der Reihe, nichts überlappt.

## 5. Annahmen
1. Fehlen in `lib/ui/theme.dart` Konstanten für 72 (Größe), 4 (Rahmenbreite) oder ein kleinerer Reihenabstand, dürfen genau diese dort ergänzt werden – der Auftrag verlangt Werte nur aus theme.dart, sonst ist er nicht umsetzbar; theme.dart bleibt sonst unangetastet.
2. Das Issue-Kriterium „deutlich markiert (Größe und Rahmen)“ ist durch die exakten Werte des Auftrags (72 / primaerHell / 4) umgesetzt.
3. Der Name steht einmal unter der Reihe, nicht je Planet (Schritt 2 des Auftrags).

## 6. Offene Punkte
- Eigene Motive je Planet: kommt, sobald der Owner Bilder liefert; blockiert diesen Auftrag nicht.

## 7. Arbeitspakete
**AP1 – Gewählten Planet deutlich markieren und seinen Namen unter der Reihe zeigen**
- Ziel: Im Weltenbildschirm ist die Wahl auf einen Blick erkennbar – größerer Planet mit hellem Rahmen und sein Name unter der Reihe, der beim Wechsel mitzieht.
- Kriterien: AK1, AK2, AK3, AK4, AK5
- braucht: keine
