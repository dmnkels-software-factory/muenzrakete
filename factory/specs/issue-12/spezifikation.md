## 1. Ziel
Die App bekommt sechs neue Welten (Wunschmond, Brauchwas, Schnäppchen-Stern, Fleißstern, Zinsinsel, Herzstern) mit je drei Orten und Minispielen nach den Konzepten in `docs/konzept/sechs-welten/`. Alle 18 Spiele sind ohne Lesen spielbar, Kosmo erklärt per Sprachausgabe, und die Schwierigkeit richtet sich nach der Altersstufe.

## 2. Umfang
- Sechs Planeten in fester Reihenfolge nach der bestehenden Welt, mit Freischaltung, kindgerechten Sperr-Hinweisen und Fortschritt (Sterne, Fortschrittsring, Raketenteil, Feier) über den vorhandenen Mechanismus
- 18 Minispiele (je Welt drei Orte), ohne Lesen spielbar, mit Kosmo-Erklärung per Sprachausgabe
- Schwierigkeitswerte je Altersstufe für alle 18 Spiele (Tabelle 1)

**Nicht im Umfang:** Spielstand-Übernahme, Alter-Abfrage, Fortschrittsringe, Freischaltung, Raketenteil und Feier (fertig, werden nur um sechs Welten erweitert), Internet, Server, Konto, neue Berechtigungen, Signieren der Auslieferung (übernimmt die Factory).

## 3. Anforderungen
1. Die Übersicht zeigt sieben Planeten in fester Reihenfolge: bestehende Welt, Wunschmond, Brauchwas, Schnäppchen-Stern, Fleißstern, Zinsinsel, Herzstern.
2. Die nächste Welt wird freigeschaltet, sobald alle Orte der aktuellen mindestens einmal geschafft sind; gesperrte Planeten sind sichtbar, erkennbar gesperrt und nennen kindgerecht, was noch fehlt.
3. Jede neue Welt hat drei Orte mit je einem Minispiel; alle 18 Spiele sind ohne Lesen spielbar; Kosmo erklärt jedes Spiel per Sprachausgabe.
4. Alle Spiele passen Beträge, Münzzahl, Rechenschritte, Zeitdruck und Auswahlmöglichkeiten an die Altersstufe an (Stufenlogik wie `lib/core/spiele/welt1_schwierigkeit.dart`, Werte in Tabelle 1).
5. Geschaffte Orte zählen wie bisher für Sterne, Fortschrittsring, Freischaltung, Raketenteil und Feier; bestehende Spielstände bleiben erhalten.
6. Weltraum-Design, Touch-Ziele ≥ 48 dp, keine Überlappungen, flüssig auf Fire HD 10 / Lenovo Tab M10 Plus, komplett offline.

**Tabelle 1 – Werte je Altersstufe** (Stufe 1 = jüngste, Stufe 4 = älteste; Annahmen)

| Minispiel | Stufe 1 | Stufe 2 | Stufe 3 | Stufe 4 |
| --- | --- | --- | --- | --- |
| Eisdiele | 5 Tage, Eis 1 €, Wunsch 4 € | 6 Tage, Eis 1 €, Wunsch 5 € | 8 Tage, Eis 2 €, Wunsch 6 € | 10 Tage, Eis 2 €, Wunsch 8 € |
| Sparschwein-Rennen | 30 s, 3 Stationen, 1 € je Station, Ziel 2 € | 40 s, 4 Stationen, 1 €, Ziel 3 € | 50 s, 5 Stationen, 2 €, Ziel 4 € | 60 s, 6 Stationen, 2 €, Ziel 5 € |
| Wunschliste | 3 Wünsche à 1–5 €, 1 € je Tag | 4 Wünsche à 1–10 €, 1 € je Tag | 5 Wünsche à 1–20 €, 2 € je Tag | 6 Wünsche à 1–50 €, 2 € je Tag |
| Rucksack packen | 4 Gegenstände, 2 nötig | 6, davon 3 | 8, davon 4 | 10, davon 5 |
| Einkaufswagen | 5 € Budget, 4 Artikel, 3 nötig | 8 €, 6 Artikel, 4 nötig | 12 €, 8 Artikel, 5 nötig | 20 €, 10 Artikel, 6 nötig |
| Kosmo hat Hunger | 3 Runden, 2 Snacks | 4 Runden, 2 Snacks | 4 Runden, 3 Snacks | 5 Runden, 3 Snacks |
| Zwei Läden | 3 Vergleiche, 1–5 €, Unterschied ≥ 1 € | 4 Vergleiche, 1–10 €, ≥ 1 € | 4 Vergleiche, 1–20 €, ≥ 50 ct | 5 Vergleiche, 1–50 €, ≥ 20 ct |
| Große oder kleine Packung | 3 Vergleiche | 4 Vergleiche | 5 Vergleiche | 6 Vergleiche |
| Angebots-Detektiv | 3 Fälle | 4 Fälle | 5 Fälle | 6 Fälle |
| Jobs (je Job) | 60 s, 3 Einheiten, 1 € je Einheit | 50 s, 4 Einheiten, 1 € | 45 s, 5 Einheiten, 2 € | 40 s, 6 Einheiten, 2 € |
| Mehr Arbeit, einfache Uhr | 3 Aufgaben in 90 s, Lohn 3 € | 4 Aufgaben in 80 s, 4 € | 5 Aufgaben in 70 s, 6 € | 6 Aufgaben in 60 s, 8 € |
| Limonadenstand | 5 € Start, Krug 1 €, Becher 1–2 €, 4 Kunden | 8 €, 2 €, 1–3 €, 5 Kunden | 10 €, 2 €, 0,50–3 €, 6 Kunden | 12 €, 3 €, 0,50–4 €, 8 Kunden |
| Bäumchen-Bank | 5 € anlegen, 3 Tage, +1 € Zinsen | 10 €, 4 Tage, +2 € | 20 €, 5 Tage, +4 € | 50 €, 6 Tage, +10 € |
| Leihen kostet etwas | 5 € leihen, 6 € zurück | 5 €, 6 € | 10 €, 12 € | 20 €, 24 € |
| Erst sparen oder gleich leihen | 3 Tage sparen oder 1 € Mehrpreis | 4 Tage, 1 € | 5 Tage, 2 € | 6 Tage, 4 € |
| Geschenk aussuchen | 5 € Budget, 3 Geschenke | 8 €, 4 Geschenke | 12 €, 6 Geschenke | 20 €, 8 Geschenke |
| Spenden-Topf | 1 € von 5 € | 2 € von 8 € | 3 € von 10 € | 5 € von 15 € |
| Gemeinsames Ziel mit Kosmo | 6 € in 3 Tagen | 8 € in 4 Tagen | 16 € in 4 Tagen | 24 € in 6 Tagen |

Begründung: Bis Stufe 2 bleiben alle Beträge unter 10 € in ganzen Euro (gezählt, nicht gerechnet), die Auswahl ist klein und der Zeitdruck gering. Ab Stufe 3 kommen größere Beträge, feinere Preisunterschiede und mehr Zeitdruck; Stufe 4 erhöht nur Umfang und Feinheit, nicht die Regelvielfalt.

## 4. Akzeptanzkriterien
Die bestätigten Kriterien des Intakes übernehme ich je Paket mit Prüfart (siehe Liste in Abschnitt 7 bzw. das Feld `arbeitspakete`). Übergreifende Kriterien liegen in den Paketen, in denen sie zuerst bzw. zuletzt prüfbar sind:
- Sieben Planeten in fester Reihenfolge, kindgerechte Sperr-Hinweise, Erhalt des bestehenden Spielstands: AP1.1 [test]
- Freischaltung der nächsten Welt, sobald alle drei Orte der aktuellen geschafft sind, mit Sterne, Fortschrittsring, Raketenteil und Feier: AP3.4, AP6.4, AP9.4, AP12.4, AP15.4, AP18.4 [test]
- Ohne-Lesen-Spielbarkeit und Kosmo-Vorstellung per Sprachausgabe: je Paket [test]
- Altersstufen-Werte je Spiel: je Paket, geprüft gegen Tabelle 1 [test]
- Touch-Ziele ≥ 48 dp und keine Überlappungen auf allen neuen Bildschirmen: je Paket [test]
- Flüssigkeit und komplett offline auf Fire HD 10 / Lenovo Tab M10 Plus: AP18.5 [manuell]

## 5. Annahmen
- Altersstufen und Grenzen unverändert aus `lib/core/spiele/welt1_schwierigkeit.dart`; Tabelle 1 nennt sie Stufe 1–4 (1 = jüngste). Grund: gleiche Logik und gleiche Grenzen wie in der ersten Welt, keine zweite Begriffswelt.
- Alle Zahlenwerte in Tabelle 1 sind Annahmen. Grund: kleine runde Beträge, ganze Euro für die Jüngsten, wachsende Regelvielfalt statt neuer Rechenarten.
- Preise werden als Münzreihen und Piktogramme gezeigt, ab Stufe 3 zusätzlich als Ziffern. Grund: „per Bilder“ heißt ohne Rechnen; ältere Kinder sehen die Zahl daneben.
- Der große Wunsch in der Eisdiele erscheint nach der halben Rundenzahl (aufgerundet). Grund: vorher muss das Kind mindestens zweimal sparen oder kaufen können.
- Belohnung im Spenden-Topf: Pro Spende gesellt sich ein Tier sichtbar in den Herzstern, Kosmo dankt per Sprachausgabe. Grund: Belohnung „in der Welt“ laut Auftrag, ohne Gegenwert in Euro.
- Renndauer im Sparschwein-Rennen ist das Zeitlimit je Rennen; das Rennen endet mit dem Ziel oder nach Ablauf.
- Konkrete Werte und Abläufe aus `docs/konzept/sechs-welten/` gelten vor Tabelle 1; Tabelle 1 füllt nur Lücken.
- Sprachausgabe wird in Tests über einen Fake-Dienst geprüft (Aufruf mit Erklärtext), nicht über echte Sprachausgabe. Grund: Widget-Tests haben keine Sprachengine.

## 6. Offene Punkte (blockieren die Umsetzung nicht)
- Feinabstimmung der Werte in Tabelle 1 nach einem Playtest mit Kindern.
- Genaue Kosmo-Formulierungen und die Tier-Grafiken im Herzstern (Design).
- Ob neben Raketenteil und Feier je Welt ein eigenes Weltsymbol gezeigt wird, entscheidet das Design im Rahmen des bestehenden Musters.

## 7. Arbeitspakete
Kurzform; die Akzeptanzkriterien mit Prüfart stehen im Feld `arbeitspakete`.
- AP1 – Wunschmond betreten und Eisdiele spielen (braucht: keine). Kriterien AP1.1–1.5.
- AP2 – Sparschwein-Rennen (braucht: AP1). Kriterien AP2.1–2.3.
- AP3 – Wunschliste mit Sparziel (braucht: AP1); schließt den Wunschmond ab und schaltet Brauchwas frei. Kriterien AP3.1–3.4.
- AP4 – Brauchwas betreten und Rucksack packen (braucht: AP3). Kriterien AP4.1–4.5.
- AP5 – Einkaufswagen mit begrenztem Geld (braucht: AP4). Kriterien AP5.1–5.3.
- AP6 – Kosmo hat Hunger (braucht: AP4); schließt Brauchwas ab und schaltet den Schnäppchen-Stern frei. Kriterien AP6.1–6.4.
- AP7 – Schnäppchen-Stern betreten und zwei Läden vergleichen (braucht: AP6). Kriterien AP7.1–7.5.
- AP8 – Große oder kleine Packung (braucht: AP7). Kriterien AP8.1–8.3.
- AP9 – Angebots-Detektiv (braucht: AP7); schließt den Schnäppchen-Stern ab und schaltet den Fleißstern frei. Kriterien AP9.1–9.4.
- AP10 – Fleißstern betreten und Jobs spielen (braucht: AP9). Kriterien AP10.1–10.5.
- AP11 – Mehr Arbeit, mehr Lohn, einfache Uhr (braucht: AP10). Kriterien AP11.1–11.3.
- AP12 – Limonadenstand (braucht: AP10); schließt den Fleißstern ab und schaltet die Zinsinsel frei. Kriterien AP12.1–12.4.
- AP13 – Zinsinsel betreten und Bäumchen-Bank (braucht: AP12). Kriterien AP13.1–13.5.
- AP14 – Leihen kostet etwas (braucht: AP13). Kriterien AP14.1–14.3.
- AP15 – Erst sparen oder gleich leihen (braucht: AP13); schließt die Zinsinsel ab und schaltet den Herzstern frei. Kriterien AP15.1–15.4.
- AP16 – Herzstern betreten und Geschenk aussuchen (braucht: AP15). Kriterien AP16.1–16.5.
- AP17 – Spenden-Topf (braucht: AP16). Kriterien AP17.1–17.3.
- AP18 – Gemeinsames Ziel mit Kosmo (braucht: AP16); schließt den Herzstern ab. Kriterien AP18.1–18.5.
