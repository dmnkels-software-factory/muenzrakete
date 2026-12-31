## Spezifikation

### 1. Ziel
Das Belohnungsfenster für Geldgewinn zeigt heute ein Sparschwein, obwohl das Geld im Geldbeutel ankommt. Künftig zeigt der Eintrag `belohnung_geld` dieselbe Münze wie die Geld-Anzeige im HUD, sodass das Symbol dem Ort entspricht, an dem das Geld ankommt.

### 2. Umfang
- `lib/ui/widgets/reward.dart` (Key `belohnung_geld`, rund um Zeile 330): Symboltausch
- Vorab-Prüfung im Code, wohin `centGewinn` gebucht wird
- Neuer Abnahmetest unter `test/abnahme/`
- Anpassung betroffener Tests und Neu-Erzeugung der Goldens in `test/ui` und `test/langsam`

**Nicht im Umfang:** Änderungen an anderen Screens oder Symbolen (z. B. Sparschwein-Übersicht), Änderungen an `lib/ui/theme.dart`, der Buchungslogik selbst, neue Assets, neue Pakete, Material-Icons, Zeichnungen im Code.

### 3. Anforderungen
1. Vor jeder Änderung prüft die Entwicklung im Code, wohin `centGewinn` gebucht wird: als Taschengeld oder ins Sparschwein. Das Ergebnis wird im Lauf festgehalten.
2. Wird `centGewinn` als Taschengeld gebucht, ersetzt in `lib/ui/widgets/reward.dart` (Key `belohnung_geld`) dasselbe Münz-Bild, das `CoinChip` im HUD (`lib/ui/widgets/hud.dart`, Key `hud_geld`) verwendet, das `Symbol.sparschwein` — in gleicher Größe wie bisher (28 kompakt, 40 sonst).
3. Wird `centGewinn` an einer Stelle ins Sparschwein gebucht, bleibt dort `Symbol.sparschwein` unverändert.
4. Reihenfolge einhalten: zuerst ein Abnahmetest in `test/abnahme/`, der heute fehlschlägt; dann die Änderung; dann `flutter analyze` und `flutter test`; zuletzt betroffene Goldens aus `test/ui` und `test/langsam` mit `flutter test --update-goldens` neu erzeugen und ansehen.
5. Bestehende Tests nur anpassen, wo sie das alte Verhalten (Sparschwein in `belohnung_geld`) festschreiben — nie abschwächen.
6. Nur die genannten Stellen ändern: keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, Werte nur aus `lib/ui/theme.dart`.

### 4. Akzeptanzkriterien
- **AK1** (präzisiert aus „Das Symbol entspricht dem Ort, an dem das Geld ankommt.“ und „Dasselbe Symbol wie bei der Geld-Anzeige oben.“): Gewinnt das Kind Taschengeld, zeigt das Belohnungsfenster im Eintrag `belohnung_geld` dieselbe Münze wie die Geld-Anzeige oben im HUD (Key `hud_geld`), in unveränderter Größe (28 kompakt, 40 sonst). [test]
- **AK2**: Wird der Geldgewinn an einer Stelle ins Sparschwein gebucht, zeigt `belohnung_geld` dort weiterhin das Sparschwein-Symbol. [test]
- **AK3**: Statische Analyse und schnelle Testsuite laufen grün, inklusive des neuen Abnahmetests unter `test/abnahme/`. [schritt:flutter analyze, schritt:flutter test --exclude-tags langsam]
- **AK4**: Die langsame Testsuite läuft mit den neu erzeugten Goldens aus `test/ui` und `test/langsam` grün. [schritt:flutter test --tags langsam]
- **AK5**: Die neu erzeugten Goldens sind gesichtet: Im Belohnungsfenster erscheint die Münze statt des Sparschweins. [manuell]

### 5. Annahmen
- `centGewinn` wird als Taschengeld in den Geldbeutel gebucht (so der Issue-Titel „landet aber im Geldbeutel“); die Entwicklung bestätigt das in der Vorab-Prüfung nach Anforderung 1. Kommt sonst heraus, gilt Anforderung 3.
- „Gleiche Größe wie bisher“ heißt: die heutigen Größen 28 (kompakt) und 40 (sonst) in `reward.dart` bleiben unverändert.
- Als Münz-Bild wird genau das Bild/Widget verwendet, das `CoinChip` für `hud_geld` rendert; es wird kein neues Asset eingeführt.

### 6. Offene Punkte (blockieren nicht)
- Mischfälle (teils Taschengeld, teils Sparschwein) sind nicht ausgeschlossen; die Entwicklung entscheidet dann je Buchungsstelle und begründet das im Lauf.

### 7. Arbeitspakete
**AP1 – Belohnung mit Geldgewinn zeigt die Münze statt des Sparschweins**
- Ziel: Das Belohnungsfenster zeigt bei Geldgewinn dasselbe Münz-Bild wie die Geld-Anzeige im HUD statt des Sparschweins, passend zum Buchungsort.
- Kriterien: AK1, AK2, AK3, AK4, AK5
- Abhängigkeiten: keine
