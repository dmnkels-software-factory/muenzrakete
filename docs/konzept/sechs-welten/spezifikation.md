**Ziel**
Die App bekommt sechs neue Welten in fester Reihenfolge, sichtbaren Fortschritt je Welt und Ort, Raketenteile als Belohnung sowie eine Altersangabe (6–10), an die alle Minispiele ihre Schwierigkeit anpassen. Bestehende Spielstände werden übernommen, die App bleibt komplett offline.

Hinweis aus dem Intake ist aufgenommen: Alter und Altersgruppe erscheinen in keinem Fehlerbericht (keine Tags, kein Kontext) – in R9 und in den Kriterien von AP2 festgehalten.

**Umfang**
- Fortschrittsring je Planet, Häkchen und Sterne je Ort, Feier bei vollständig geschaffter Welt
- Sechs neue Planeten mit je drei Orten und Minispielen, Freischaltlogik, gesperrt-Hinweise per Sprachausgabe
- Raketenteile als Belohnung, sichtbar an der Rakete in der Übersicht
- Alter 6–10: Eingabe bei der Charaktererstellung, einmalige Abfrage bei Altständen, später änderbar, Schwierigkeitsanpassung aller Minispiele
- Übernahme alter Spielstände, lokale Speicherung, keine Alter-Daten in Fehlerberichten

**Nicht im Umfang**
Server, Konto, Internet-Pflicht, neue Charaktere, Mehrsprachigkeit, Elternteil-Bereich mit PIN, inhaltliche Umbauten der drei bisherigen Minispiele außer der Schwierigkeitsanpassung.

**Anforderungen**
R1 Fortschritt: In der Übersicht zeigt jeder Planet einen Fortschrittsring; in einer Welt zeigt jeder geschaffte Ort Häkchen und erreichte Sterne, ohne Lesen erkennbar; alles wird lokal gespeichert.
R2 Reihenfolge und Freischaltung: Sieben Welten in fester Reihenfolge (bisherige Welt zuerst); die nächste Welt schaltet frei, sobald alle drei Orte der aktuellen Welt mindestens einmal geschafft sind; gesperrte Planeten sind sichtbar, klar gesperrt und nennen kindgerecht, was fehlt; Kosmo sagt es per Sprachausgabe.
R3 Feier: Eine vollständig geschaffte Welt wird mit einer Animation gefeiert, Kosmo lobt per Sprachausgabe.
R4 Neue Welten: Wunschmond, Brauchwas, Schnäppchen-Stern, Fleißstern, Zinsinsel, Herzstern – je drei Orte mit Minispielen wie im Issue beschrieben; jedes Minispiel ist ohne Lesen spielbar; Kosmo erklärt alle neuen Inhalte per Sprachausgabe.
R5 Raketenteile: Für jede geschaffte Welt ein neues Teil, insgesamt 7, sichtbar an der Rakete in der Übersicht als Gesamtfortschritt.
R6 Alter: Bei der Charaktererstellung per Antippen angegeben (6–10, ohne Tastatur), später änderbar, bei Altständen beim nächsten Start genau einmal abgefragt.
R7 Schwierigkeit: Alle Minispiele, alte und neue, passen Beträge, Münzen, Auswahlmöglichkeiten und Zeitdruck der Altersstufe an (Werte in Annahme A2).
R8 Speicherung und Migration: Fortschritt je Welt und Ort, Raketenteile und Alter lokal gespeichert; bei Altständen gilt: bisherige Welt = Welt 1, bereits gespielte Minispiele = geschafft.
R9 Datenschutz: Alter und Altersgruppe stehen in keinem Fehlerbericht (keine Tags, kein Kontext); die App funktioniert weiter komplett offline.
R10 Design: Weltraum-Design, Touch-Ziele ≥ 48 dp, keine Überlappungen, flüssig auf Fire HD 10 und Lenovo Tab M10 Plus.
R11 Tests: Freischaltung, Fortschritt, Altersanpassung, Speicherung und Übernahme alter Spielstände sind durch Tests abgedeckt und laufen in `flutter test`.

**Akzeptanzkriterien** (Prüfart in eckigen Klammern, je Arbeitspaket zugeordnet)
- AP1: Spielstand ohne Welt-Struktur wird übernommen (bisherige Welt = Welt 1, gespielte Minispiele = geschafft) [test] · alles bisher Gebaute funktioniert weiter [test] · App arbeitet komplett offline [test] · Übernahme durch Tests abgedeckt [schritt:flutter test]
- AP2: Alter bei Charaktererstellung per Antippen (6–10, ohne Tastatur) [test] · Altstand fragt Alter genau einmal ab [test] · Alter und Fortschritt lokal gespeichert, überleben Neustart [test] · Alter in keinem Fehlerbericht (keine Tags, kein Kontext) [test] · Abfrage, Speicherung und Fehlerbericht-Filter durch Tests abgedeckt [schritt:flutter test]
- AP3: Alter später per Antippen änderbar und bleibt erhalten [test] · nach Änderung gelten neue Werte in allen Minispielen [test]
- AP4: Fortschrittsring je Planet (0/3 bis 3/3) [test] · Häkchen und Sterne je Ort ohne Lesen erkennbar [test] · Fortschritt überlebt Neustart [test] · Touch-Ziele ≥ 48 dp, keine Überlappungen [test] · Übersicht läuft flüssig auf Fire HD 10 / Lenovo M10 Plus [manuell]
- AP5: feste Planetenreihenfolge [test] · nächste Welt frei nach drei geschafften Orten [test] · gesperrte Planeten sichtbar, mit Schloss und Hinweis, was fehlt [test] · Kosmo sagt per Sprachausgabe, was fehlt [test]
- AP6: je geschaffter Welt ein Raketenteil (7, feste Reihenfolge) [test] · Rakete zeigt alle Teile als Gesamtfortschritt [test] · vollständige Welt wird mit Animation gefeiert, Kosmo lobt per Sprachausgabe [test] · Feier endet von selbst, Übersicht bedienbar [test] · Raketenteile überleben Neustart [test]
- AP7: Einkaufsladen, Geldstadt, Bank/Sparabenteuer passen Schwierigkeit der Altersstufe an [test] · Werte für Alter 6 und 10 wie in Annahmen [test] · bisherige Minispiele bleiben ohne Lesen spielbar [test]
- AP8: Wunschmond betretbar, drei Orte ohne Lesen erkennbar [test] · Kosmo stellt ihn per Sprachausgabe vor [test] · Eisdiele: 1 € pro Tag, Eis kaufen oder sparen, nach Runden wartet der große Wunsch [test] · Rundenzahl und Preise nach Alter, ohne Lesen spielbar [test]
- AP9: Sparschwein-Rennen: Rakete wächst mit jedem gesparten Euro, ohne Lesen [test] · Sparbetrag und Renndauer nach Alter [test]
- AP10: Wunschliste: nach Preis sortieren, Sparziel wählen, Tage bis zum Ziel [test] · Anzahl und Preisbereich nach Alter [test]
- AP11: Brauchwas betretbar, drei Orte ohne Lesen erkennbar [test] · Kosmo stellt ihn per Sprachausgabe vor [test] · Rucksack packen: nur was man wirklich braucht, ohne Lesen [test] · Auswahlmöglichkeiten nach Alter [test]
- AP12: Einkaufswagen mit begrenztem Geld, erst das Nötige, Umplanen wenn Geld nicht reicht [test] · Budget und Artikelanzahl nach Alter [test]
- AP13: Kosmo hat Hunger: Brot oder Bonbon, Folge für Kosmo, ohne Lesen [test] · Auswahl und Folgen nach Alter [test]
- AP14: Schnäppchen-Stern betretbar, drei Orte ohne Lesen erkennbar [test] · Kosmo stellt ihn per Sprachausgabe vor [test] · zwei Läden, gleiche Ware, günstiger per Bilder finden [test] · Preise und Preisunterschiede nach Alter [test]
- AP15: große oder kleine Packung nur mit Bildern vergleichen, günstigere wählen [test] · Anzahl der Vergleiche nach Alter [test]
- AP16: Angebots-Detektiv: per Bilder erkennen, ob das Sonderangebot wirklich billiger ist [test] · Anzahl der Fälle nach Alter [test]
- AP17: Fleißstern betretbar, drei Orte ohne Lesen erkennbar [test] · Kosmo stellt ihn per Sprachausgabe vor [test] · Jobs (Blumen gießen, Roboter putzen, Pakete sortieren) ohne Lesen, mit Lohn [test] · Tempo und Lohn nach Alter [test]
- AP18: mehr Arbeit = mehr Lohn, kostet Zeit; einfache Uhr zeigt vergangene Zeit [test] · Zeitdruck und Lohn nach Alter [test]
- AP19: Limonadenstand: einkaufen, Preis festlegen, verkaufen; Gewinn/Verlust ohne Lesen erkennbar [test] · Beträge nach Alter [test]
- AP20: Zinsinsel betretbar, drei Orte ohne Lesen erkennbar [test] · Kosmo stellt sie per Sprachausgabe vor [test] · Bäumchen-Bank: Geld anlegen, nach Spieltagen wachsen Früchte als Zinsen [test] · Betrag und Spardauer nach Alter [test]
- AP21: Kind leiht von Kosmo 5 € und muss 6 € zurückgeben, ohne Lesen erkennbar [test] · Beträge nach Alter [test]
- AP22: entscheiden, ob erst sparen oder gleich leihen, beide Folgen erleben, ohne Lesen [test] · Wartezeit und Mehrpreis nach Alter [test]
- AP23: Herzstern betretbar, drei Orte ohne Lesen erkennbar [test] · Kosmo stellt ihn per Sprachausgabe vor [test] · Geschenk im Budget aussuchen, zu Teures wird abgelehnt [test] · Budget und Auswahl nach Alter [test]
- AP24: Spenden-Topf: Teil des Geldes für Tiere, Belohnung in der Welt [test] · Spendenbetrag nach Alter [test]
- AP25: gemeinsames Ziel mit Kosmo erreichen, ohne Lesen [test] · Zielbetrag und Dauer nach Alter [test]

**Annahmen**
A1 Sieben Raketenteile in fester Reihenfolge: Flügel, Lackierung, Antrieb, Fenster, Antenne, Landebeine, Stern-Anstrich – je geschaffter Welt eins, beginnend mit Welt 1.
A2 Schwierigkeitsstufen: Alter 6–7: Beträge 1–5 €, ganze Euro, 2 Auswahlmöglichkeiten, kein Zeitdruck, 3–4 Runden; Alter 8–9: 1–10 €, 3 Möglichkeiten, leichter Zeitdruck, 4–5 Runden; Alter 10: 1–20 €, 4 Möglichkeiten, spürbarer Zeitdruck, 5–6 Runden.
A3 „Tage“ in Eisdiele und Bäumchen-Bank sind Spieltage (Runden), keine echten Kalendertage.
A4 Feier-Animation dauert etwa 3–5 Sekunden, ist antippbar überspringbar und endet automatisch in der Übersicht.
A5 Gesperrt-Hinweis: gedimmter Planet mit Schloss-Symbol; Kosmo sagt z. B. „Auf dem Wunschmond musst du noch zwei Orte schaffen.“
A6 Bei „Leihen kostet etwas“ leiht das Kind von Kosmo (5 €, Rückgabe 6 €).
A7 Belohnung im Spenden-Topf: ein Deko-Objekt bzw. Stern in der Welt.
A8 Die bisherige Welt behält Namen und Optik; Fehlerberichte werden so gefiltert, dass Alter und Altersgruppe weder als Tag noch im Kontext auftauchen.

**Offene Punkte** (blockieren nicht)
- Feinjustierung der Balancing-Werte je Minispiel während des Tests
- Wortlaut der Kosmo-Sätze legt das Design fest
- Name und Optik der ersten Welt bleiben unverändert

**Arbeitspakete**
- AP1 – Alten Spielstand übernehmen (braucht: keine)
- AP2 – Alter erfassen und lokal speichern (AP1)
- AP3 – Alter später ändern (AP2)
- AP4 – Fortschritt je Welt und Ort anzeigen (AP1)
- AP5 – Weltenreihenfolge, Freischaltung und gesperrte Planeten (AP4)
- AP6 – Welt abschließen: Raketenteil und Feier (AP5)
- AP7 – Schwierigkeit der bisherigen Minispiele nach Alter (AP2)
- AP8 – Wunschmond betreten und Eisdiele spielen (AP5, AP7)
- AP9 – Sparschwein-Rennen (AP8)
- AP10 – Wunschliste mit Sparziel (AP8)
- AP11 – Brauchwas betreten und Rucksack packen (AP5, AP7, AP10)
- AP12 – Einkaufswagen mit begrenztem Geld (AP11)
- AP13 – Kosmo hat Hunger (AP11)
- AP14 – Schnäppchen-Stern betreten und zwei Läden vergleichen (AP5, AP7, AP13)
- AP15 – Große oder kleine Packung (AP14)
- AP16 – Angebots-Detektiv (AP14)
- AP17 – Fleißstern betreten und Jobs spielen (AP5, AP7, AP16)
- AP18 – Mehr Arbeit, mehr Lohn, einfache Uhr (AP17)
- AP19 – Limonadenstand (AP17)
- AP20 – Zinsinsel betreten und Bäumchen-Bank (AP5, AP7, AP19)
- AP21 – Leihen kostet etwas (AP20)
- AP22 – Erst sparen oder gleich leihen (AP20)
- AP23 – Herzstern betreten und Geschenk aussuchen (AP5, AP7, AP22)
- AP24 – Spenden-Topf (AP23)
- AP25 – Gemeinsames Ziel mit Kosmo (AP23)
