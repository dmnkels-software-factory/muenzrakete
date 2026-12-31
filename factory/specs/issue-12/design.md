## Entwurf: Sechs neue Welten mit 18 Minispielen

Grundlage: Spezifikation vom 31.12. samt Hinweisen an das Design. Eigene Entscheidungen sind mit **[E]** markiert. Bestehende Spielstand-, Freischaltungs-, Fortschritts-, Raketen-, Feier- und Sprachausgabe-Mechanik werden nur genutzt und um sechs Welten erweitert, nicht umgebaut.

### 1. Architektur

Flutter-App ohne neue Abhängigkeiten (Stack ohne Basis-Pakete, komplett offline). Jede der sechs Welten wird ein eigenes Modul mit einem Welt-Screen und drei Spiel-Modulen; alle Spiele bauen auf gemeinsamen Spiel-Bausteinen auf, die im ersten Arbeitspaket entstehen **[E]**. Der bestehende Welt-1-Stil bleibt das Muster: Welt-Registry in der Übersicht wird um sechs Einträge in fester Reihenfolge erweitert, Betreten, Freischaltung, Sterne, Fortschrittsring, Raketenteil und Feier laufen durch die vorhandenen Dienste. Sprachausgabe, Spieluhr und Zufall werden als injizierbare Dienste hinter kleinen Schnittstellen geführt (`Sprachausgabe.sag(String)`, `SpielUhr` mit Sekunden-Stream, seedbarer `Random`) **[E]** — das ist die Voraussetzung dafür, dass alle Abnahmetests ohne echte Sprachengine, echte Uhr und echten Zufall laufen. Kein State-Package: Spielzustände sind `ChangeNotifier`, Screens `StatefulWidget` mit `AnimatedBuilder`, wie bisher in der App.

### 2. Module und Verzeichnisstruktur

- `lib/core/spiele/welt2_schwierigkeit.dart` … `welt7_schwierigkeit.dart` – je Welt eine reine Datenklasse mit den Werten aus Tabelle 1, Stufe aus dem Alter über die bestehende Stufenlogik aus `welt1_schwierigkeit.dart`. Neue Dateien nach diesem Muster **[E]**.
- `lib/spiele/bausteine/` – gemeinsame UI-Bausteine für alle 18 Spiele **[E]**: `MuenzReihe` (Preis als Münzen, 50 ct als halbe Münze), `PreisSchild` (Münzreihe + Piktogramm, ab Stufe 3 zusätzlich Ziffer), `KosmoBlase` (Sprechblase mit Kosmo, löst Sprachausgabe aus, Tippen wiederholt), `SpielRahmen` (Kopfzeile mit Kosmo-Button, Fortschritt und Beenden-X 56 dp), `TagSchalter` (Nächster-Tag-Knopf mit Sonne-Mond-Symbolik), `UhrAnzeige` (Kreisbogen für vergangene Zeit), `EndOverlay` (Geschafft/Nochmal mit Sternen), `Wackler`/`ErfolgStempel` (Rückmeldungen).
- `lib/welten/welt2_wunschmond/` … `welt7_herzstern/` – je Welt `weltN_screen.dart` (Orte-Raster mit Kosmo-Intro) und je Ort ein Paket `spielN_x/` mit `x_screen.dart`, `x_logik.dart` (Zustand, ChangeNotifier), `x_texte.dart` (Kosmo-Texte als Konstanten) **[E]**.
- Bestehende Übersicht: Planeten-Liste um sechs Einträge erweitern (Name, Symbol, Reihenfolge, Sperr-Hinweis-Text); Sperr-Hinweis = Schloss-Symbol, entsättigter Planet, Tippen löst Kosmo-Blase plus Sprachausgabe mit dem konkreten Hinweis aus.
- Dienste: bestehender Sprachausgabe-Dienst, neue `SpielUhr`-Abstraktion (in Tests durch Fake ersetzt), bestehender Sound-Dienst für Effekte.

### 3. Datenmodell und Zustand

- **Persistiert (bestehend, unverändert):** Spielstand mit Welten/Orten, Alter, Sternen, Fortschrittsring, Raketenteilen, Feier. Neue Welt-IDs `welt2`…`welt7` mit je drei Ort-IDs; Alter-Stand unverändert. Ein alter Spielstand ohne diese Einträge wird als „alle sechs Welten gesperrt“ gelesen — damit bleibt er erhalten.
- **Flüchtig je Spielsitzung:** je Spiel eine Zustandsklasse mit `phase` (intro, spielen, geschafft, nochmal) und spielspezifischen Feldern, z. B. `EisdieleZustand(tag, gespartMuenzen, eisGegessen, wunschErschienen, wunschGekauft)`, `RennenZustand(restZeit, station, gespart, rakete)`, `WunschlisteZustand(wuensche, reihenfolge, sparziel, tageBisZiel)`, `RucksackZustand(gegenstaende, benoetigt, gewaehlt)`, `EinkaufswagenZustand(budget, artikel, korb, restBudget)`, `HungerZustand(runde, auswahl, kosmoStimmung)`, `VergleichZustand(faelle, index, richtig)`, `JobsZustand(job, einheiten, restZeit, lohn)`, `UhrZustand(aufgaben, erledigt, vergangeneZeit, lohn)`, `LimonadenZustand(kapital, krugPreis, becherPreis, kunden, verkauft, gewinn)`, `BankZustand(angelegt, tage, zinsen)`, `LeihZustand(geliehen, zurueck, differenz)`, `SparLeihZustand(weg, wartezeit, mehrpreis)`, `GeschenkZustand(budget, geschenke, abgelehnt)`, `SpendenZustand(betrag, tiere)`, `GemeinsamZustand(ziel, tage, anteilKind, anteilKosmo)`.
- **Änderer:** ausschließlich Taps des Kindes, Ticks der `SpielUhr` (nur in zeitlimitierten Spielen), Tag-Schalter, Beenden-X. Bei „geschafft“ schreibt das Spiel einmalig den Ort in den bestehenden Spielstand — Sterne, Ring, Freischaltung, Raketenteil und Feier folgen aus dem vorhandenen Mechanismus. Zufall (Preise, Fälle, Kunden, Tier-Reihenfolge) kommt ausschließlich aus dem injizierten `Random` mit festem Seed im Test.

### 4. Screens und Bedienung

Zielgruppe Kinder in vier Altersstufen (kleine Beträge, ohne Lesen), Zielgeräte 10-Zoll-Tablets (Fire HD 10, Lenovo Tab M10 Plus: 1920×1200 px, rund 1280×800 dp). Grundraster [E]: Rand 24 dp, Abstand 16 dp, Touch-Ziele mindestens 56 dp (Sicherheitsmarge über 48 dp), Hauptknöpfe 64–96 dp hoch über volle Breite unten, Kacheln ab 120 dp. Jede Information gibt es immer als Piktogramm plus Sprachausgabe, nie nur als Text; Text dient ab Stufe 3 zusätzlich. Rückmeldung kommt sofort (≤ 100 ms), Animationen dauern 150–400 ms.

**Gemeinsamer Ablauf jedes Spiels [E]:** Tippen auf Ort → Spiel-Intro: Kosmo erklärt in 3–4 Piktogramm-Schritten mit Sprachausgabe (Tippen überspringt) → Spielen → bei Erfolg EndOverlay „Geschafft!“ mit Sternen, Konfetti 600 ms, Weiter → zurück zum Welt-Screen, Häkchen und Ring aktualisieren sich; dritter Erfolg einer Welt löst bestehende Raketenteil-Feier aus und der nächste Planet leuchtet auf. Kosmo-Button oben wiederholt jederzeit die Erklärung.

**Übersicht (bestehend, erweitert):** sieben Planeten in fester Reihenfolge. Gesperrte: entsättigt, Schloss-Symbol; Tippen darauf zeigt Kosmo-Blase plus Sprachausgabe, z. B. „Hier ist noch zu! Schaff zuerst alle drei Orte auf dem Wunschmond — es fehlt noch 1!“ mit Häkchen-Symbolen 2/3.

**Welt-Screens (je Welt gleiches Muster [E]):** Rakete landet (500 ms), Kosmo schwebt ein und stellt die Welt per Sprachausgabe vor (Wunschmond: „Willkommen auf dem Wunschmond! Hier lernst du sparen.“), drei Orts-Kacheln (je 3:1 groß, Piktogramm, Häkchen/Stern, Fortschrittsring) leuchten nacheinander auf, Zurück-Knopf unten links.

**Welt 2 Wunschmond (Eisblau):**
- *Eisdiele:* Theke mit Eis-Waffel plus Preis, Sparschwein mit Münzzähler, Geldquelle rechts. Je Tag erscheint 1 € (Münze fliegt zum Kind); Knöpfe „Eis kaufen“ / „Sparen“ (Schwein-Icon). Ab Tag ⌈Tage/2⌉ erscheint der große Wunsch als Bild mit Preis. Letzter Tag: genug gespart → Wunsch klingelt ab, Konfetti; sonst Kosmo: „Noch nicht genug — versuch es nochmal!“
- *Sparschwein-Rennen:* Rennstrecke quer, eigenes Sparschwein mit Rakete; an jeder Station wählt das Kind „Sparen“ (Münze ins Schwein, Rakete wächst um 15 % je Euro, 350 ms, Münzklang) oder „Ausgeben“ (Münze weg, kleines Blitz-Symbol, kein Nachteil außer weniger Sparguthaben). Ziel: Zielbetrag vor Ablauf des Zeitlimits (Balken oben). Ziel erreicht → Rakete hebt ab, geschafft.
- *Wunschliste:* Wunschkarten (Bild plus Münzpreis) liegen ungeordnet; Sortieren durch Ziehen in die Rangleiste von „erst billig“ nach „teuer“ (große Slots); falsch → Karte springt zurück mit Wackler. Dann Sparziel antippen (Herz-Symbol); unten erscheinen die Tage bis zum Ziel als Tages-Symbole (ab Stufe 3 zusätzlich Ziffer: „3 Tage“).

**Welt 3 Brauchwas (Grün):**
- *Rucksack packen:* Ausflugsszene (Wiese, Sonne, Berge), Gegenstände als große Kacheln (Trinkflasche, Jacke, Sonnenschutz, Sandalen, Ball, Kuscheltier …). Nötige antippen → wandern mit Bogen in den Rucksack; Falsches wackelt. Abschließend Häkchen-Knopf: alle Nötigen drin → geschafft.
- *Einkaufswagen:* Ladenregal mit Artikel-Kacheln, oben Budget als Münzreihe mit Restanzeige. Artikel in den Korb legen → Korb-Münzsumme steigt; über Budget → Restanzeige rot, Artikel lassen sich zurücklegen (Umplanen). Kassen-Knopf: alle nötigen Artikel drin und Summe ≤ Budget → geschafft; fehlt etwas Nötiges → Kosmo zeigt auf die Lücke.
- *Kosmo hat Hunger:* Kosmo mit knurrendem Bauch (Sound, Symbol); zwei große Teller: Brot / Bonbon. Wahl → Kosmo isst (Animation): Brot → satt, lacht, Herz; Bonbon → kurz lachend, dann Zahnweh-Symbol und trauriger Kosmo. 3–5 Runden, danach Stimmungs-Reihe mit Smileys.

**Welt 4 Schnäppchen-Stern (Orange):**
- *Zwei Läden:* zwei Läden nebeneinander mit gleicher Ware, je Preis als Münzreihe (+ Ziffer ab Stufe 3); Kind tippt den günstigeren Laden → Kasse klingelt, Stern; falsch → beide Preise werden noch einmal hervorgehoben, neuer Versuch.
- *Große oder kleine Packung:* zwei Packungen als Bilder mit Inhalt als N Stück-Symbole und Preis als Münzen; darunter je eine Zeile „ein Stück kostet“ als Münzen (halbe Münze erlaubt) — reiner Bildvergleich, keine Rechenausdrücke. Günstigere Packung wählen.
- *Angebots-Detektiv:* Sonderangebots-Schild (rotes %-Symbol, gestrichelter Preis) neben Normalpreis; Kind tippt „Wirklich billiger!“ (Lupe) oder „Schwindel!“ (X). Richtig → Detektiv-Stempel; falsch → Aufklärung per Münzvergleich.

**Welt 5 Fleißstern (Koralle):**
- *Jobs (ein Ort, drei Spiele):* Wahl-Screen mit drei Kacheln. Blumen gießen: Gießkanne unter Blumenreihe, tippen → Wasser-Splash, Blume blüht; alle blühend vor Zeitende = geschafft. Roboter putzen: Flecken wegwischen (Drag), putzend glänzt der Roboter. Pakete sortieren: Pakete mit Farbsymbol tippen → fliegen in die passende Kiste. Lohn: je Einheit 1–2 € in den Lohntopf, Anzeige als Münzreihe.
- *Mehr Arbeit, einfache Uhr:* Aufgabenkarten (3–6) je mit Lohn-Münze; antippen → Kurzaktion 2 s, Häkchen, Münze fällt in den Topf. Uhr: Kreisbogen füllt sich mit vergangener Zeit, Ticken bei 25/50/75 %, Glocke am Ende. Mehr erledigte Aufgaben = mehr Lohn, die Zeit läuft weiter — das Kind erlebt den Tausch.
- *Limonadenstand:* Phase 1 Einkaufen (Krug-Kachel mit Preis, Plus/Minus für Becher). Phase 2 Preis festlegen: Becherpreis über Plus/Minus in der erlaubten Spanne. Phase 3 Verkaufen: Kunden Schlange (Zahlungsbereitschaft aus Seed); kauft → Münze klimpert; geht ohne Kauf → leerer Becher. Ende: Gewinn = grüner Pfeil plus Münzhaufen, Verlust = roter Pfeil plus Minus-Wolke, Kosmo erklärt.

**Welt 6 Zinsinsel (Türkis):**
- *Bäumchen-Bank:* Anlege-Spot (Erde) plus Münzen zum Anlegen; Tag-Schalter lässt einen Spieltag vergehen, Bäumchen wächst sichtbar; nach Spardauer (3–6 Tage) hängen Früchte = Zinsen, Ernte-Knopf → geschafft.
- *Leihen kostet etwas:* Kosmo reicht 5 € (Münzen fliegen zum Kind); Rückgabe: Kind legt 6 € zurück, eine Münze ist rot (die kostet das Leihen). Abschlussszene: 5 gelbe + 1 rote Münze, Kosmo: „Leihen kostet etwas!“
- *Erst sparen oder gleich leihen:* Wunsch-Stern mit Preis; zwei Wege-Knöpfe: „Sparen“ (Tages-Symbole füllen sich, Wartezeit) oder „Leihen“ (Wunsch sofort, aber Mehrpreis-Münze rot). Danach bietet Kosmo den jeweils anderen Weg an; Abschluss vergleicht beide Spalten nebeneinander (Sparen: gewartet, voller Beutel; Leihen: sofort, rote Münze).

**Welt 7 Herzstern (Rosa):**
- *Geschenk aussuchen:* Geschenkregal (3–8 Geschenke mit Münzpreis), Budget oben; zu Teures → rotes X, Kassenton, Karte wackelt zurück; passendes → Freund (kleiner Außerirdischer) freut sich, Herz fliegt.
- *Spenden-Topf:* Topf mit Herz, Münz-Schieber für den Spendenbetrag (ganze Münzen aus dem vorgegebenen Stock), Bestätigen → Münzen fallen in den Topf, ein Tier erscheint im Herzstern-Hintergrund und bleibt dort, Kosmo dankt.
- *Gemeinsames Ziel mit Kosmo:* Ziel-Stern mit Betrag; je Tag legt das Kind eine Münze und Kosmo seinen Anteil dazu (Animation), Fortschrittsbalken füllt sich; nach der Dauer ist das Ziel erreicht → gemeinsame Feier mit Herz und Konfetti.

### 5. Gestaltung

Bestehende Design-Tokens der App (Weltraum-Hintergrund, Schrift, Knopfstil, Kosmo-Figur) bleiben maßgeblich; neu kommen nur je Welt ein Akzent und eine Flächenfarbe hinzu **[E]**:

| Welt | Akzent | Fläche |
| --- | --- | --- |
| Wunschmond | #58C7F3 | #0E3A5C |
| Brauchwas | #6CC24A | #2E5E1F |
| Schnäppchen-Stern | #FFB300 | #7A4A00 |
| Fleißstern | #FF6E40 | #6B2A1B |
| Zinsinsel | #2DD4BF | #0F4C4A |
| Herzstern | #FF6FA8 | #7A1F4C |

Gemeinsam: Münzgold #FFC83D mit Rand #C98A00, Erfolg #7BD88F, Fehler #FF5D5D, Text hell auf Fläche mit Kontrast ≥ 4,5:1, Symbole ≥ 3:1. Typografie: bestehende Kinder-Schrift; Titel 28–32 sp, Kosmo-Text 20–22 sp, Zahlen (ab Stufe 3) 40–56 sp. Bewegung [E]: Standard 200 ms easeOutCubic; Erfolg: Stempel 300 ms plus Konfetti 600 ms; Fehler: Wackler 250 ms plus roter Blitz 150 ms; Kosmo schwebt ±4 px über 2,4 s; höchstens eine Daueranimation (funkelnde Sterne) pro Screen, pausiert im EndOverlay. Grafik als CustomPainter und kleine PNGs (≤ 1024 px), keine großen Bildersets; Sounds ≤ 500 ms aus dem bestehenden Sound-Dienst.

### 6. Leistung

Budget auf Fire HD 10 (Minimum) und Lenovo Tab M10 Plus **[E]**: 60 fps auf dem Tab M10 Plus, mindestens 30 fps auf dem Fire HD 10 in jeder Szene; Startzeit der App steigt um nicht mehr als 10 % (neue Welten werden erst beim Betreten gebaut, nicht beim App-Start); APK wächst um höchstens 12 MB (Vektorgrafik, kleine PNGs, keine neuen Pakete); kein messbarer Anstieg des Ruhezustands, da Timer, Streams und Controller beim Verlassen eines Screens freigegeben werden. Eingehalten durch: `RepaintBoundary` um die animierte Spielfläche, `AnimatedBuilder` nur auf animierte Teile, Bild-Cache für PNGs, höchstens zwei gleichzeitige Animationen pro Screen, UI-Arbeit außerhalb von build.

### 7. Tests

- **Unit (`test/unit`):** Schwierigkeitswerte aller 18 Spiele × 4 Stufen gegen Tabelle 1 (je Welt eine Testdatei); Spiellogiken (Eisdiele-Tagesschleife inkl. Wunschzeitpunkt ⌈Tage/2⌉, Sortierprüfung, Budget- und Umplan-Logik, Vergleichs- und Detektivfälle, Job-Einheiten und Lohn, Uhr-Aufgaben, Limo-Gewinn, Zinswachstum, Leih-Beträge, Spar-oder-Leih-Wege, Geschenk-Ablehnung, Spende und Tier, Gemeinsames-Ziel-Verlauf); Freischaltungskette über sieben Welten; Spielstand-Migration mit altem Stand, der nur Welt-1-Fortschritt enthält (bleibt erhalten, alle sechs Welten gesperrt).
- **Widget/Abnahme (`test/abnahme`):** je Paket Welt-Screen mit drei Piktogramm-Orten, Kosmo-Sprachaufruf über den Fake (Erklärtext vorhanden), deterministischer Durchlauf per Tap-Sequenz bis „geschafft“, Altersstufenwerte sichtbar (Kachelanzahl, Münzen, Zeitlimit), Touch-Ziele ≥ 48 dp und keine Rect-Überschneidungen interaktiver Elemente, „Ort geschafft“ löst Sterne/Ring/Raketenteil/Feier aus; Bildschirmfotos aller neuen Screens nach `build/abnahme-bilder` gemäß Anleitung (FontLoader, Tablet-Größe 1280×800 dp bei dpr 1,5).

### 8. Prüfbarkeit

Alle Kriterien haben eine Prüfart aus der Liste und sind mit diesem Entwurf prüfbar. Drei Entwurfsentscheidungen machen das möglich [E]: injizierbare Sprachausgabe (Fake prüft Aufruf mit Erklärtext), injizierbare `SpielUhr` (Zeit wird im Test gestellt), fester Zufallsseed (Preise, Fälle, Kunden deterministisch).

| Kriterien | Prüfart | Nachweis im Entwurf |
| --- | --- | --- |
| AP1.1–1.5 (7 Planeten fester Reihenfolge, Sperr-Hinweise, Spielstand-Erhalt, Wunschmond betretbar, Kosmo-Vorstellung, Eisdiele-Regeln, Werte je Stufe) | test | Reihenfolge der Planeten-Keys; Schloss sichtbar und TTS-Fake-Text mit Weltname; alter Welt-1-Stand unverändert; Eisdiele-Logik plus Widget-Durchlauf |
| AP2.1–2.3 (Rakete wächst je Euro, ohne Lesen, Limit/Stationen/Ziel) | test | Skalierung folgt Sparstand; Durchlauf nur über Piktogramm-Taps; Werte gegen Tabelle 1 |
| AP3.1–3.4 (Sortieren, Sparziel, Tage sichtbar, Werte; Abschluss Wunschmond → Brauchwas frei) | test | Sortierprüfung, TageBisZiel-Anzeige, Freischaltungs- und Feier-Auslösung über Spielstand |
| AP4.1–4.5, AP5.1–5.3, AP6.1–6.4 (Brauchwas: Betreten, Kosmo, Rucksack, Einkaufswagen inkl. Umplanen, Hunger-Folgen, Werte; Abschluss → Schnäppchen-Stern frei) | test | analog: Orte-Raster, TTS-Fake, Logik- und Durchlauftests, Freischaltungskette |
| AP7.1–7.5, AP8.1–8.3, AP9.1–9.4 (Schnäppchen-Stern: zwei Läden, Packungsvergleich ohne Rechnen, Detektiv; Abschluss → Fleißstern frei) | test | Vergleichsfälle mit Seed richtig/falsch, keine Rechenausdrücke im Baum (nur Münzreihen und Symbole), Abschlussketten |
| AP10.1–10.5, AP11.1–11.3, AP12.1–12.4 (Fleißstern: drei Jobs mit Lohn, Uhr zeigt vergangene Zeit, Limo-Gewinn/Verlust erkennbar; Abschluss → Zinsinsel frei) | test | Job-Durchläufe mit Fake-Uhr, Bogenfüllstand ablesbar, Gewinn grün/rot plus Piktogramm |
| AP13.1–13.5, AP14.1–14.3, AP15.1–15.4 (Zinsinsel: Bank-Früchte, 5 €/6 €-Anzeige, beide Wege; Abschluss → Herzstern frei) | test | Zins nach Tag-Schaltern, Münzdarstellung 5+1, beide Folgen durchspielbar |
| AP16.1–16.5, AP17.1–17.3, AP18.1–18.4 (Herzstern: Geschenk im Budget mit Ablehnung, Spende mit Tier, gemeinsames Ziel; Welt-Abschluss) | test | Ablehnung mit rotem X, Tier erscheint, Zielerreichung |
| AP18.5 (Flüssigkeit und komplett offline auf Fire HD 10 / Lenovo Tab M10 Plus) | manuell | nur von Hand auf den Geräten; im Test fragt die Factory den Owner |

Kein Kriterium benötigt echte Sprachausgabe, echte Uhr, echtes Gerät oder einen Schlüssel.

### 9. Zuordnung zu den Arbeitspaketen

Schnitt und Reihenfolge wie in der Spezifikation (AP1 → AP18, Abhängigkeiten unverändert).

- **AP1** Wunschmond betreten und Eisdiele: `lib/spiele/bausteine/` komplett anlegen; Übersicht um sechs Planeten und Sperr-Hinweise erweitern; `welt2_schwierigkeit.dart`, `welt2_screen.dart`, Eisdiele-Modul; Spielstand-Regressionstest alt-Stand.
- **AP2** Sparschwein-Rennen: Rennen-Modul (Logik, Screen, Texte).
- **AP3** Wunschliste: Wunschlisten-Modul; Abschluss Wunschmond → Brauchwas-Freischaltung über bestehenden Mechanismus.
- **AP4** Brauchwas betreten und Rucksack packen: `welt3_schwierigkeit.dart`, `welt3_screen.dart`, Rucksack-Modul.
- **AP5** Einkaufswagen: Einkaufswagen-Modul.
- **AP6** Kosmo hat Hunger: Hunger-Modul; Abschluss Brauchwas → Schnäppchen-Stern.
- **AP7** Schnäppchen-Stern betreten und zwei Läden: `welt4_schwierigkeit.dart`, `welt4_screen.dart`, Läden-Modul.
- **AP8** Große oder kleine Packung: Packungs-Modul.
- **AP9** Angebots-Detektiv: Detektiv-Modul; Abschluss Schnäppchen-Stern → Fleißstern.
- **AP10** Fleißstern betreten und Jobs: `welt5_schwierigkeit.dart`, `welt5_screen.dart`, Job-Wahl plus drei Geschicklichkeitsspiele.
- **AP11** Mehr Arbeit, einfache Uhr: Uhr-Modul mit `UhrAnzeige` und Fake-Uhr-Anbindung.
- **AP12** Limonadenstand: Limo-Modul; Abschluss Fleißstern → Zinsinsel.
- **AP13** Zinsinsel betreten und Bäumchen-Bank: `welt6_schwierigkeit.dart`, `welt6_screen.dart`, Bank-Modul.
- **AP14** Leihen kostet etwas: Leih-Modul.
- **AP15** Erst sparen oder gleich leihen: SparLeih-Modul; Abschluss Zinsinsel → Herzstern.
- **AP16** Herzstern betreten und Geschenk aussuchen: `welt7_schwierigkeit.dart`, `welt7_screen.dart`, Geschenk-Modul.
- **AP17** Spenden-Topf: Spenden-Modul inklusive Tier-Symbole im Herzstern-Hintergrund.
- **AP18** Gemeinsames Ziel mit Kosmo: Gemeinsam-Modul; Abschluss Herzstern; AP18.5 manuelle Prüfung auf Geräten.

### 10. Risiken

- Umfang von 18 Spielen in einem Issue: gemeinsame Bausteine in AP1 und das gleiche Screen-Muster je Welt halten den Aufwand pro Folgepaket klein; Abweichungen vom Muster nur mit Grund.
- Bestehende Design-Tokens sind hier nicht einsehbar; die Entwicklung nimmt die Werte aus Welt 1. Neue Akzente sind bewusst zusätzliche Farben, keine Änderungen an Bestandsfarben.
- Zeit- und zufallsabhängige Spiele (AP2, AP7–9, AP10–12, AP17) werden ohne injizierbare Uhr und festen Seed instabil in Tests — beides ist fester Bestandteil des Entwurfs und muss vor dem jeweiligen Spiel stehen.
- Vorlesefunktion auf Fire-HD-Geräten (kein Google-TTS): die bestehende Sprachausgabe der App wird unverändert genutzt; sollte sie fehlen, bleibt jedes Spiel über Piktogramme vollständig bedienbar.
- Bildschirmfotos von 20+ neuen Screens verlängern `flutter test test/abnahme`; langsame Vergleichstests gehören ins Tag `langsam`.
- Flüssigkeit und Offline-Verhalten (AP18.5) sind nur manuell prüfbar — der Owner muss die Gerätprüfung im Test selbst übernehmen.
