**[Spezifikation] Münze nur angetippt: Kosmo-Hinweis statt Nichts**

### 1. Ziel
Tippt ein Kind eine ziehbare Münze an, statt sie zu ziehen, zeigt Kosmo künftig den Hinweis „Halte die Münze fest und zieh sie mit dem Finger!“ und spricht ihn aus – in allen Spielen mit ziehbaren Münzen, ohne dass ein Fehler gezählt wird. Das Ziehen bleibt unverändert.

### 2. Umfang
- `GameDragItem` bekommt den optionalen Callback `beimAntippen` und löst ihn per Tipp aus, ohne das Ziehen zu beeinträchtigen.
- `Coin` reicht den Callback durch.
- `KosmoTexte.zieheMuenze` mit dem zeichengleichen Text der bereits vorhandenen Sprachdatei.
- Alle Spiele mit ziehbaren Münzen (Bank eingeschlossen) setzen den Callback auf den Kosmo-Hinweis.
- Liste `saetze` (`gruppeKosmoAudio`) in `test/unit/services_test.dart` um den neuen Satz ergänzt.
- Neuer Abnahmetest in `test/abnahme/`; betroffene Goldens in `test/ui` und `test/langsam` neu erzeugt.

**Nicht im Umfang:** Hand-Animation, Ablage per Tipp, neue Audiodatei oder Aufnahme (`erzeuge.py` wird nicht ausgeführt), Änderungen an Zieh-Objekten ohne Münze, neue Pakete, Material-Icons, Zeichnungen im Code, Werte außerhalb von `lib/ui/theme.dart`, Änderungen an nicht genannten Dateien (außer Testdateien).

### 3. Anforderungen
1. `GameDragItem` (`lib/ui/widgets/game_drag_item.dart`) erhält den Parameter `VoidCallback? beimAntippen` und legt sein Kind in `GestureDetector(behavior: HitTestBehavior.opaque, onTap: beimAntippen)`. Die bestehende Zieh-Erkennung bleibt funktionsfähig.
2. `Coin` (`lib/ui/widgets/coin.dart`) reicht `beimAntippen` an `GameDragItem` durch.
3. `KosmoTexte.zieheMuenze` hat exakt den Wert `Halte die Münze fest und zieh sie mit dem Finger!` – zeichengleich mit dem Eintrag für `assets/audio/kosmo/zieheMuenze.mp3` in `lib/core/services/kosmo_audio_index.g.dart`. Es wird nichts neu aufgenommen, `erzeuge.py` wird nicht ausgeführt.
4. Jedes Spiel mit ziehbaren Münzen – `lib/ui/screens/places/bank/bank.dart` eingeschlossen – setzt `beimAntippen` so, dass `KosmoTexte.zieheMuenze` als Kosmo-Hinweis angezeigt und gesprochen wird. Ein Tipp zählt keinen Fehler und ändert keinen Betrag.
5. Anzeige und Sprachausgabe laufen über den vorhandenen Kosmo-Hinweis-Mechanismus (`lib/ui/widgets/companion.dart`); diese Datei wird nur angefasst, soweit der Mechanismus den Hinweis nicht schon hergibt.
6. `KosmoTexte.zieheMuenze` steht in `test/unit/services_test.dart` in der Liste `saetze` (`gruppeKosmoAudio`).
7. Ein neuer Abnahmetest in `test/abnahme/` belegt: Tipp zeigt den Text, ändert keinen Betrag, zählt keinen Fehler; Ziehen funktioniert wie bisher. Er wird vor der Änderung geschrieben und schlägt vorher fehl.
8. Betroffene Goldens in `test/ui` und `test/langsam` werden mit `flutter test --update-goldens` neu erzeugt und angesehen. Bestehende Tests werden nur angepasst, wo sie das alte Verhalten (Tipp ohne Reaktion) festschreiben, und nicht abgeschwächt.
9. Vor der Umsetzung liest die Entwicklung `factory/KONVENTIONEN.md`. Geändert werden nur die genannten Dateien und Testdateien.

### 4. Akzeptanzkriterien
1. Tippt das Kind auf eine ziehbare Münze, erscheint der Kosmo-Hinweis „Halte die Münze fest und zieh sie mit dem Finger!“ sichtbar und wird gesprochen; es wird kein Fehler gezählt und der Betrag ändert sich nicht. [test]
2. Zieht das Kind die Münze, funktioniert das Ziehen wie bisher. [test]
3. Der Hinweis auf Tipp wirkt in allen Spielen mit ziehbaren Münzen, auch im Bank-Spiel. [test]
4. `KosmoTexte.zieheMuenze` ist zeichengleich mit dem Text der vorhandenen Sprachdatei `assets/audio/kosmo/zieheMuenze.mp3` und in der Liste `saetze` (`gruppeKosmoAudio`) in `test/unit/services_test.dart` aufgenommen. [schritt: flutter test test/unit]
5. `flutter analyze` ist ohne Befunde; `flutter test --exclude-tags langsam` und `flutter test --tags langsam` sind grün, einschließlich der neu erzeugten Goldens in `test/ui` und `test/langsam`. [schritt: flutter analyze, schritt: flutter test --exclude-tags langsam, schritt: flutter test --tags langsam]

### 5. Annahmen
- **Dateiliste ist vollständig:** Bank ist das einzige Spiel, dessen Spielcode `beimAntippen` selbst setzen muss. Begründung: Der Owner erlaubt nur die genannten Stellen. Findet die Entwicklung ein weiteres Spiel mit ziehbaren Münzen, dessen Datei nicht genannt ist, bleibt diese unangetastet; `coin.dart` liefert den Hinweis dann als Standardwert, damit auch dieses Spiel den Hinweis bekommt.
- **„Alle Spiele mit Ziehen“** ist mit Schritt 4 des Owners auf ziehbare Münzen eingegrenzt. Andere Zieh-Objekte ohne Münze bleiben unverändert, weil der vorgegebene Text sich auf die Münze bezieht.
- **„Kein Fehler wird gezählt“** heißt: Der Tipp erhöht keinen Fehlerzähler des Spiels und löst keine negative Rückmeldung aus (kein Fehlersound, keine Fehler-Animation).
- **companion.dart** ist genannt, weil Anzeige und Sprachausgabe dort stattfinden. Eine vorhandene Hinweis-Methode wird bevorzugt genutzt.

### 6. Offene Punkte (blockieren nicht)
- Lässt sich die Sprachausgabe im Widget-Test nicht abfangen, prüft der Abnahmetest den angezeigten Text und den an die Sprachausgabe übergebenen Satz über den vorhandenen Test-Zugang; die hörbare Wiedergabe auf dem Gerät bleibt davon unberührt.
- Ob künftig andere Zieh-Objekte einen eigenen Hinweis bekommen, ist nicht Teil dieses Auftrags.

### 7. Arbeitspakete
**AP1 – Münze antippen und Hinweis zum Ziehen bekommen**
- Ziel: Ein Tipp auf eine ziehbare Münze zeigt und spricht den Kosmo-Hinweis, ohne Fehler oder Betragsänderung; Ziehen bleibt unverändert.
- Kriterien: 1, 2, 3, 4, 5
- Braucht: keine
