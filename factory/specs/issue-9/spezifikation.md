## Spezifikation: Kosmo-Texte im Einkaufsladen passen zur Situation

### 1. Ziel
Im Bezahlen-Screen des Einkaufsladens begleitet Kosmo das Kind mit passenden Texten: Beim Wechselgeld neutral („Jetzt bekommst du Geld zurück!“) statt „Du hast zu viel bezahlt!“, und hinter der Belohnung bleibt der Text auf dem Stand der letzten Phase statt auf die erste zurückzufallen. Der Satz wird Zeichen für Zeichen aus dem Issue übernommen, damit die bereits vorhandene Sprachdatei passt; es wird nichts neu aufgenommen.

### 2. Umfang
- Kosmo-Text der Wechselgeld-Phase (`KosmoTexte.einkaufsladenWechselgeld` in `lib/ui/widgets/companion.dart`)
- Kosmo-Text der Phase `_Phase.fertig` hinter der Belohnung (`lib/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart`, switch rund um Zeile 205)
- Neuer Abnahmetest in `test/abnahme/`, Anpassung betroffener Goldens in `test/ui` und `test/langsam`

**Nicht im Umfang:** andere Minispiele oder Screens, neue Sprachaufnahmen oder Änderungen an `erzeuge.py` / `kosmo_audio_index.g.dart`, Layout von Schublade und Belohnungsfenster, neue Abhängigkeiten, Material-Icons, Zeichnungen im Code, Änderungen an `lib/ui/theme.dart`.

### 3. Anforderungen
1. `KosmoTexte.einkaufsladenWechselgeld` hat exakt den Wert „Jetzt bekommst du Geld zurück! Zieh es dir aus der Schublade.“ – Zeichen für Zeichen, damit die vorhandene Datei `assets/audio/kosmo/einkaufsladenWechselgeldNeu.mp3` passt.
2. In der Wechselgeld-Phase zeigt Kosmo diesen Satz; „Du hast zu viel bezahlt!“ erscheint nirgends mehr.
3. Im switch für den Kosmo-Text gibt es einen Fall `_Phase.fertig`: Ist `_zurueck` nicht leer, der Wechselgeld-Text, sonst der bestehende Bezahlen-Text der Phase bezahlen.
4. Hinter der Belohnung bleibt der Kosmo-Text auf dem Stand der letzten Phase; kein Rückfall auf „Zieh Münzen auf die Kasse“.
5. Keine neue Sprachaufnahme: Die Datei `einkaufsladenWechselgeldNeu.mp3` bleibt unverändert und im Index registriert; `erzeuge.py` wird nicht ausgeführt, nichts wird umbenannt.
6. Nur die genannten Produktivdateien werden geändert; keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, Werte nur aus `lib/ui/theme.dart`.
7. Neuer Abnahmetest in `test/abnahme/`: Nach Überzahlen und vollständigem Wechselgeld steht hinter der Belohnung der Wechselgeld-Text; er schlägt vor der Änderung fehl.
8. Bestehende Tests werden nur angepasst, wo sie das alte Verhalten festschreiben, nie abgeschwächt; betroffene Goldens werden mit `flutter test --update-goldens` neu erzeugt und angesehen.

### 4. Akzeptanzkriterien
- **AK1:** Gab es keine passende Münze, lautet der Kosmo-Text der Wechselgeld-Phase neutral: „Jetzt bekommst du Geld zurück! Zieh es dir aus der Schublade.“ – Zeichen für Zeichen. [test]
- **AK2:** Nach Überzahlen und vollständigem Wechselgeld steht hinter der Belohnung der Wechselgeld-Text statt „Zieh Münzen auf die Kasse“. [test]
- **AK3:** Zahlt das Kind passend ohne Wechselgeld, zeigt die Phase hinter der Belohnung unverändert den Bezahlen-Text. [test]
- **AK4:** Der neue Satz wird vorgelesen: Die vorhandene Sprachdatei bleibt registriert und der Unit-Test, der zu jedem Kosmo-Satz eine Datei verlangt, läuft grün. [schritt:flutter test test/unit]
- **AK5:** Durch die Änderung ist nichts kaputtgegangen: Analyse, Tests ohne langsam-Tag und die Golden-Tests mit langsam-Tag (nach Neu-Erzeugung der betroffenen Goldens) laufen grün. [schritt:flutter analyze, schritt:flutter test --exclude-tags langsam, schritt:flutter test --tags langsam]

### 5. Annahmen
- **A1:** „Bezahlen-Text“ im `_Phase.fertig`-Fall meint den unveränderten Text der Phase bezahlen; es wird kein neuer Text eingeführt, weil Schritt 2 des Issues nur „sonst der Bezahlen-Text“ verlangt.
- **A2:** „Hinter der Belohnung“ ist der Zustand `_Phase.fertig`, in dem das Belohnungsfenster über dem Bezahlen-Screen liegt.
- **A3:** Die Zuordnung Satz → Datei läuft über den generierten Index; weil der Wortlaut Zeichen für Zeichen dem Index-Eintrag entspricht, bleibt der bestehende Unit-Test ohne Änderung an Index oder Datei grün.

### 6. Offene Punkte (blockieren die Umsetzung nicht)
- Ob auch andere Minispiele hinter der Belohnung auf ihre erste Phase zurückfallen, wurde nicht untersucht und ist nicht Teil dieses Auftrags.
- Die Beobachtung stammt vom Pixel 7 Pro im Querformat; Ziel-Hardware sind Tablets. Da es ein reiner Text-Fix ist, ist das Verhalten auf Tablets unverändert korrekt.

### 7. Arbeitspakete
**AP1 – Wechselgeld neutral begleiten, Belohnung sauber abschließen**
- Ziel: Das Kind bekommt beim Überzahlen einen neutralen Wechselgeld-Text und hinter der Belohnung den Stand der letzten Phase zu sehen, mit passender Sprachaufnahme.
- Kriterien: AK1–AK5
- Abhängigkeiten: keine

Keine Rückfrage nötig: Der Auftrag ist vollständig festgelegt, alle Angaben passen zum Flutter-Stack und die Sprachdatei liegt bereits auf main.
