**[Spezifikation] Minispiel-Karten: Schwierigkeits-Sterne entfernen**

## 1. Ziel
Die Minigame-Karte zeigt die Schwierigkeit nicht mehr als Sterne; `_sterne()` und sein Aufruf entfallen. Damit widerspricht die Karte nicht mehr der Anzeige des Orts als geschafft mit 3 Sternen, und Sterne im Umfeld des Orts stehen nur noch für erreichte Sterne.

## 2. Umfang
- `lib/ui/widgets/minigame_karte.dart`: `_sterne()` und seinen Aufruf entfernen, Semantik-Text der Karte ohne den Teil „Schwierigkeit x von 3 Sternen“.
- Ein neuer Abnahmetest in `test/abnahme/`; bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben; betroffene Goldens in `test/ui` und `test/langsam` neu erzeugen.

**Nicht im Umfang:** Änderungen am Modell (`minigame.schwierigkeit` bleibt), eine Anzeige der Schwierigkeit an anderer Stelle, andere Karten oder Screens, neue Pakete, Material-Icons oder Zeichnungen im Code, neue Werte außerhalb von `lib/ui/theme.dart`.

## 3. Anforderungen
1. In `MinigameKarte` gibt es kein `SymbolBild` mit `Symbol.stern` oder `Symbol.sternLeer` mehr; `_sterne()` und sein Aufruf sind entfernt.
2. Der Semantik-Text der Karte enthält keinen Bestandteil „Schwierigkeit x von 3 Sternen“ mehr.
3. `minigame.schwierigkeit` bleibt im Modell unverändert – es entfällt nur die Anzeige in der Karte.
4. Die Änderung wird durch einen neuen Abnahmetest in `test/abnahme/` belegt, der vor der Änderung fehlschlägt und danach grün ist.
5. Betroffene Goldens in `test/ui` und `test/langsam` werden mit `flutter test --update-goldens` neu erzeugt und angesehen.
6. Geändert wird nur die genannte Stelle: keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, Werte nur aus `lib/ui/theme.dart`; vorher `factory/KONVENTIONEN.md` lesen.
7. Reihenfolge: 1. Test schreiben, der heute fehlschlägt; 2. ändern; 3. `flutter analyze` und `flutter test`; 4. Goldens neu erzeugen und ansehen.

## 4. Akzeptanzkriterien
1. In `MinigameKarte` gibt es kein `SymbolBild` mit `Symbol.stern` oder `Symbol.sternLeer`; `_sterne()` und sein Aufruf sind entfernt. [test]
2. Der Semantik-Text der Karte enthält keinen Teil „Schwierigkeit x von 3 Sternen“ mehr. [test]
3. `minigame.schwierigkeit` bleibt im Modell unverändert: Ein Abnahmetest legt ein Minigame mit einer Schwierigkeit an und liest sie unverändert wieder aus. [test]
4. `flutter analyze`, `flutter test --exclude-tags langsam` und `flutter test --tags langsam` laufen grün; die betroffenen Goldens in `test/ui` und `test/langsam` sind neu erzeugt und ihre Tests sind grün. [schritt:flutter analyze, schritt:flutter test --exclude-tags langsam, schritt:flutter test --tags langsam]
5. Die Karte ist auch ohne die Sterne auf einen Blick verständlich; an der freigewordenen Stelle entsteht kein störender Leerraum. [manuell]

Die drei Kriterien aus dem Issue sind damit abgedeckt: „Die Schwierigkeit wird nicht mit denselben Sternen wie die Belohnung dargestellt“ und „Werden Sterne gezeigt, sind es die erreichten“ durch Kriterium 1, „Ohne Lesen verständlich“ durch Kriterium 2 (Maschinenlesbarkeit) und Kriterium 5 (visuell).

## 5. Annahmen
- **A1 – Freigewordene Stelle:** `_sterne()` entfällt samt Aufruf, der übrige Widget-Baum und alle Abstände der Karte bleiben unverändert; der Platz wird nicht neu gefüllt. Begründung: minimaler Eingriff, keine neuen Werte nötig.
- **A2 – 3-von-3-Anzeige:** Die im Bildschirmfoto genannte Anzeige des Orts als geschafft mit 3 Sternen ist nicht Teil von `MinigameKarte` und bleibt unverändert.
- **A3 – Testverteilung:** Goldens in `test/ui` laufen ohne Tag `langsam`, die in `test/langsam` mit Tag `langsam`; daher prüft Kriterium 4 beide Testbefehle.
- **A4 – Bestehende Tests:** Tests, die die Schwierigkeits-Sterne oder den alten Semantik-Text festschreiben, werden an die neue Darstellung angepasst, nicht abgeschwächt.

## 6. Offene Punkte (blockieren nicht)
- Ob die Schwierigkeit künftig an anderer Stelle (z. B. im Detail-Screen eines Minigpiels) angezeigt wird, ist nicht Teil dieses Auftrags.
- Das Bildschirmfoto stammt von einem Smartphone (Pixel 7 Pro), Zielplattform sind Tablets; für die Kartendarstellung ist das ohne Einfluss.

## 7. Arbeitspakete
**AP1 – Minispiel-Karte ohne Schwierigkeits-Sterne**
- Ziel: Die Minigame-Karte zeigt keine Schwierigkeits-Sterne mehr, damit Sterne auf der Karte nur noch erreichte Sterne bedeuten.
- Kriterien: Akzeptanzkriterien 1–5
- Braucht: keine
