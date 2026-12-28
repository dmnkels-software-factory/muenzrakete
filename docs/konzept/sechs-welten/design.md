**Entwurf: Sechs neue Welten, Fortschritt je Welt, Raketenteile und Schwierigkeit nach Alter**

Antwort auf den Hinweis der Spezifikation: Symbole und Kosmo-Textvorlagen sind in Abschnitt 4 und 5 enthalten.

## 1. Architektur

Flutter-App, komplett offline, alles lokal. Der Entwurf ergänzt die vorhandene App um fünf lose gekoppelte Bausteine:

- **Welt-Katalog** (`lib/welten/`): reine Dart-Daten für 7 Welten mit je 3 Orten in fester Reihenfolge (R2). Nichts davon wird gespeichert.
- **Spielstand** (`lib/spielstand/`): ein zentraler `SpielstandStore` als einziger Schreiber; lädt beim Start mit Migration (AP1), sichert bei jeder Änderung.
- **Fortschritt und Rakete** (`lib/fortschritt/`, `lib/rakete/`): Freischaltung, Welt-Abschluss und Raketenteile sind reine Funktionen des Fortschritts und werden nie gespeichert. So gibt es keine widersprüchlichen Stände und alles ist mit Unit-Tests prüfbar (R11).
- **Alter und Schwierigkeit** (`lib/alter/`): Alter → Altersstufe → `SchwierigkeitsProfil` mit den Werten aus A2. Jedes Minispiel bekommt das Profil beim Start übergeben und kennt keine eigenen Beträge.
- **Minispiel-Hülle** (`lib/spiele/basis/`): Erklärung → Spiel → Ergebnis. Alle 21 Spiele laufen durch dieselbe Hülle; Optik, Bedienung, Sterne und TTS-Prüfung sind überall gleich.

Begründung: Offline-Speicherung zwingt zu lokalem Zustand; die Ableitung von Freischaltung und Raketenteilen aus dem Fortschritt hält den Spielstand klein. Entwurfsentscheidung: `SprachAusgabe` wird als Schnittstelle injiziert (Produktion: vorhandene TTS, Tests: Aufzeichnung) und jedes Minispiel erhält ein injiziertes `Random`, damit Widget-Tests deterministisch laufen.

## 2. Module und Verzeichnisstruktur

| Verzeichnis | Zuständigkeit |
|---|---|
| `lib/spielstand/` | `Spielstand`, `SpielstandStore`, Persistierung, Migration (AP1) |
| `lib/alter/` | `AltersPicker` (6–10, nur Antippen), `altersstufe()`, `schwierigkeitsProfil()` |
| `lib/welten/` | `WeltId` (feste Reihenfolge), `Welt`, `Ort`, Katalog |
| `lib/fortschritt/` | Regeln (`isteGeschafft`, `weltAbgeschlossen`, `istFreigeschaltet`), Widgets `FortschrittsRing`, `OrtKarte` |
| `lib/rakete/` | `Raketenteil` (A1), `Rakete`-Widget (7 Ebenen), `Feier`-Overlay |
| `lib/kosmo/` | `kosmo_texte.dart` (alle Sätze als Textvorlagen mit Platzhaltern), Sprechblase |
| `lib/fehlerberichte/` | `beforeSend`-Filter für Sentry (R9) |
| `lib/spiele/basis/` | `MinispielHuelle`, Bausteine: Münzleiste, Sternanzeige, Uhr, Warenkarten mit Bild, Tagesstreifen |
| `lib/spiele/<welt>/` | je Welt ein Ordner mit ihren drei Spielen; Welt 1: vorhandene Spiele (AP7) |

Zusammenhang: Übersicht und Welt-Screen lesen nur aus dem `SpielstandStore`; Regeln und Raketenteile werden daraus abgeleitet; Spiele melden ihr Ergebnis (Sterne, Geld) an den Store und kehren über die Hülle zurück.

## 3. Datenmodell und Zustand

Zentrale Typen (Signaturen):

- `enum WeltId { welt1, wunschmond, brauchwas, schnaepchenStern, fleissStern, zinsinsel, herzstern }` – welt1 behält Namen und Optik (A8).
- `enum Altersstufe { jahr6bis7, jahr8bis9, jahr10 }`
- `enum Raketenteil { fluegel, lackierung, antrieb, fenster, antenne, landebeine, sternAnstrich }` – Reihenfolge nach A1, Teil n für Welt n.
- `class OrtFortschritt { bool geschafft; int sterne; }` (sterne 0–3)
- `class SchwierigkeitsProfil { int minBetrag, maxBetrag, auswahl, rundenMin, rundenMax; Zeitdruck zeitdruck; }` – Werte aus A2.
- `class Spielstand { int schemaVersion; int? alter; Map<WeltId, Map<String, OrtFortschritt>> fortschritt; /* vorhandene Felder unverändert */ }`

Zustand lebt im `SpielstandStore` (ChangeNotifier, eine Instanz). Geändert wird er nur durch seine Methoden (`alterSetzen`, `ortGeschafft`, `geldAendern`); jede Änderung schreibt asynchron und entprellt auf den Speicher. Abgeleitet und nie gespeichert: `istFreigeschaltet(welt)`, `weltAbgeschlossen(welt)`, `gesperrtHinweis(welt)`, `teilFuer(welt)`.

Migration (AP1): `schemaVersion` fehlt oder ist älter → Fortschritt der bisherigen Welt nach `welt1` übernehmen, gespielte Minispiele als `geschafft` setzen; Sterne aus dem Altstand, falls dort keine gespeichert sind: 1 Stern (Entwurfsentscheidung). `alter` ist `null` → beim Start genau einmal der nicht wegklickbare AltersPicker; danach ist `alter` gesetzt, es wird nie wieder gefragt.

R9: Das Alter steht nur im Spielstand. Der Sentry-Filter entfernt vor dem Senden Tags, Kontexte und Extras mit den Schlüsseln `alter`, `altersgruppe`, `age`, `agegroup` (Groß-/Kleinschreibung egal); gesetzt werden sie nie, der Spielstand wird nie angehängt.

## 4. Screens und Bedienung

Zielgruppe Kinder 6–10 auf Android-Tablets ab Fire HD 10 / Lenovo Tab M10 Plus: Bedienflächen mindestens 56 dp, Anweisungen nur als Bild plus Sprachausgabe, Text nur als Zahlen (Preise, Münzen) und große Ortsnamen. Jedes Antippen gibt sofort Feedback (Sound, Puls); Kosmos Sprechblase wiederholt auf Antippen.

**Übersicht (Planetengarten)** – Zweck: Gesamtfortschritt und Einstieg. Oben bleibt die vorhandene Leiste (Sterne, Level, XP, Geld). Rechts oben ein Kosmo-Knopf (48 dp) öffnet den Charakterbogen mit dem Alter (AP3). Mitte: die Rakete (ca. 220 dp hoch) mit allen freigeschalteten Teilen, fehlende Teile als gestrichelte Silhouette. Darunter die Planetenbahn: 7 Planeten in fester Reihenfolge, horizontal, Welt 1 zuerst.

- freier Planet: Bild in voller Farbe, `FortschrittsRing` mit 3 Segmenten (je Ort eins) um das Bild; Antippen → Rakete fliegt zum Planeten (400 ms), Welt-Screen öffnet sich.
- gesperrter Planet: auf 55 % abgedunkelt, Schloss-Symbol; Antippen → Kosmo spricht den Hinweis (A5) und zeigt ihn in der Sprechblase.
- Rückkehr aus einer Welt: Ring füllt sich animiert (600 ms); ist die Welt damit komplett, startet die Feier.

**Welt-Screen** – drei Ortskarten (quadratisch, je etwa 30 % der Breite) mit großem Symbol und kleinem Namen; geschaffte Orte zeigen oben rechts ein grünes Häkchen und darunter bis zu drei goldene Sterne. Kosmo stellt die Welt beim ersten Betreten per Sprachausgabe vor. Zurück-Knopf (Rakete) oben links. Dieser Screen ist generisch; „Welt betreten“ heißt nur: Katalogeintrag, Ortskarten, Kosmo-Intro.

**Feier-Overlay** (A4) – 3–5 s, überall antippbar zum Überspringen, endet automatisch in der Übersicht: Sternregen, der vollständige Planet mit geschlossenem Ring, das neue Raketenteil fliegt ein und setzt sich an die Rakete; Kosmo lobt per Sprachausgabe. Danach ist die Übersicht sofort bedienbar.

**Alter wählen** – Vollbild-Overlay mit Kosmo („Wie alt bist du?“) und fünf großen Zahlenknöpfen 6 7 8 9 10 (je ≥ 72 dp, eine Reihe), kein Textfeld, kein Wegklicken ohne Wahl; nach dem Antippen bestätigt Kosmo („Du bist 7. Ich passe die Spiele für dich an.“). Derselbe Dialog bei Charaktererstellung, beim einmaligen Nachfragen und beim späteren Ändern.

**Minispiel-Hülle** – oben Münzleiste und Zurück; Erklär-Overlay mit Kosmo-Piktogramm und Sprachausgabe (Antippen wiederholt); Spielfläche; Ergebnis mit nacheinander eingeblendeten Sternen, Münzen und Häkchen; zurück zum Welt-Screen.

**Die 18 neuen Spiele** (alle Werte aus dem Profil):

- **Eisdiele** – Tagesstreifen (Sonne) oben; jeder Tag bringt 1 € als Münze; zwei große Knöpfe: Eis (Bild mit Preis) oder Sparschwein. Der Sparstand füllt das Sparschwein. Nach der Rundenzahl aus dem Profil erscheint der große Wunsch; reicht das Ersparte, leuchtet er, sonst sagt Kosmo, wie viele Tage noch fehlen.
- **Sparschwein-Rennen** – eigene Rakete auf einer Bahn; in Runden je 1 € entscheiden: sparen oder ausgeben; jeder gesparte Euro lässt die Rakete eine Stufe wachsen und ein Stück fliegen; Renndauer nach Profil.
- **Wunschliste** – Wishkarten mit Bild und Preis durch Antippen zweier Karten in aufsteigende Reihenfolge bringen; richtig → Karten rasten ein; dann ein Sparziel antippen; unten Tages-Symbole bis zum Ziel (Preis in Tagen à 1 €).
- **Rucksack packen** – Ausflugspiktogramm (Wetter, Ort) zeigt, was gebraucht wird; Gegenstände als Karten; Antippen legt in den Rucksack; Falsches hüpft zurück, Kosmo erklärt per Sprachausgabe.
- **Einkaufswagen** – Regal mit Bildkarten und Preisen, darüber die Münzleiste als Budget, unten der Zettel als Piktogramme; zu Teures hüpft mit rotem Puls und Ton, das Kind muss umplanen (Artikel zurücklegen).
- **Kosmo hat Hunger** – Kosmo mit knurrendem Magen; 2–4 große Speisekarten (Brot, Bonbon, Apfel …); die Wahl zeigt die Folge direkt an Kosmo (Energiebalken, Gesicht), ohne Worte.
- **Zwei Läden** – zwei Ladenfronten nebeneinander, gleiche Ware mit Preisschildern; günstigeren Laden antippen; falsch → beide Preise als Münzreihen unter den Schildern, noch einmal.
- **Große oder kleine Packung** – zwei Packungen mit Inhalt als Icons (z. B. 4 Tüten gegen 2 Tüten) und Preis; günstigere je Inhalt antippen; Auflösung zeigt beide Preise je Tüte als Münzreihe.
- **Angebots-Detektiv** – eine Ware mit altem und neuem Preisschild sowie Stückzahl; zwei Knöpfe: wirklich billiger (Daumen hoch) oder nicht (durchgestrichener Daumen); die Lupe zeigt die Auflösung als Münzreihen.
- **Jobs** – drei Aufgaben als Karten: Blumen gießen (Gießkanne auf welkende Blume), Roboter putzen (mit dem Finger wischen bis es blitzt), Pakete sortieren (Pakete in farbige Kisten ziehen); jede erledigte Aufgabe bringt Münzen; Tempo und Lohn nach Profil.
- **Fleiß-Uhr** (dritter Ort auf dem Fleißstern, Entwurfsentscheidung zur Benennung) – Kind wählt 1–3 Aufgabenstapel; die einfache Uhr (Zifferblatt mit Sonnenstand) stellt sich je Stapel weiter; mehr Stapel = mehr Münzen, aber mehr vergangene Zeit; Auflösung als Vergleich (Münzreihe gegen Uhr).
- **Limonadenstand** – drei Schritte als Symbole: einkaufen (Kisten mit Preis), Preis festlegen (Plus-/Minus in Münzschritten), verkaufen (Kunden kommen, kaufen oder gehen); am Ende Münzvergleich: Gewinn = grüne Reihe länger, Verlust = rote Reihe länger, ohne Zahlenlesen.
- **Bäumchen-Bank** – Münzen an den Baum legen (Betrag aus dem Profil); Tag-Knopf (Sonne → Mond) spult Spieltage; nach der Spardauer wachsen Früchte (je 5 € angelegt eine Frucht = 1 €, Mindestbetrag nach Stufe); Ernten-Animation.
- **Leihen kostet etwas** – Kosmos Hand gibt Münzen; das Kind kauft damit; später hält Kosmo die Rückgabe hin, die Extra-Münze leuchtet rot; Beträge: 6–7 Jahre 5 € → 6 € (A6), 8–9 Jahre 8 € → 10 €, 10 Jahre 12 € → 15 € (Entwurfsentscheidung, damit AP21 „Beträge nach Alter“ erfüllt ist).
- **Erst sparen oder gleich leihen** – Wunsch mit Preis; zwei große Wege-Knöpfe: Sparschwein (erst sparen) oder Kosmo-Hand (gleich leihen); beide Wege werden gespielt: Sparen = Tagesknöpfe bis die Summe reicht, Leihen = Wunsch sofort und danach Münzen an Kosmo zurückgeben; am Ende stehen beide Wege mit Uhr und Münzen nebeneinander.
- **Geschenk aussuchen** – Regal mit Geschenkkarten und Preisen, Budget als Münzleiste; zu Teures wird abgelehnt (Karte hüpft, Leiste pulst rot, Kosmo sagt „Das ist zu teuer.“); Passendes wird eingepackt und verschenkt.
- **Spenden-Topf** – Topf mit Herz; das Kind tippt eigene Münzen hinein (Betrag nach Profil); Tiere jubeln, ein Deko-Stern erscheint dauerhaft in der Welt (A7); der Topf zeigt den Herzfüllstand.
- **Gemeinsames Ziel** – Zielbild mit Preis über zwei Sparschweinen (Kind und Kosmo); pro Runde spart das Kind, Kosmo legt dasselbe dazu; die Zielleiste füllt sich; nach der Dauer aus dem Profil ist das Ziel erreicht, kleine Feier mit Kosmo.

**Kosmo-Sätze (Textvorlagen in `lib/kosmo/kosmo_texte.dart`, Platzhalter in {}):**

- Alter: „Wie alt bist du? Tippe auf deine Zahl.“ / „Du bist {alter}. Ich passe die Spiele für dich an.“ / Ändern: „Tippe dein neues Alter an.“
- Gesperrt (A5): „{welt} ist noch geschlossen. Auf {aktuelleWelt} musst du noch {n} Ort{e} schaffen.“ (bei n = 1: „noch einen Ort“)
- Feier: „Juhu! Du hast {welt} komplett geschafft!“ / „Deine Rakete bekommt {teil}!“ – Teile gesprochen als: Flügel, neue Farbe, Antrieb, Fenster, Antenne, Landebeine, Stern.
- Welt-Intros: Wunschmond: „Willkommen auf dem Wunschmond! Hier lernst du: Wer spart, erfüllt sich große Wünsche.“ / Brauchwas: „Willkommen auf Brauchwas! Hier fragst du: Brauche ich das wirklich?“ / Schnäppchen-Stern: „Willkommen auf dem Schnäppchen-Stern! Hier findest du, wo alles am günstigsten ist.“ / Fleißstern: „Willkommen auf dem Fleißstern! Hier verdienst du dir Geld mit Arbeiten.“ / Zinsinsel: „Willkommen auf der Zinsinsel! Hier kann Geld wachsen, wenn du es anlegst.“ / Herzstern: „Willkommen auf dem Herzstern! Hier lernst du: Schenken macht glücklich.“
- Spiel-Intros: Eisdiele: „Jeden Tag bekommst du einen Euro. Eis kaufen oder sparen? Du entscheidest!“ / Sparschwein-Rennen: „Spar so viel du kannst! Jeder Euro lässt deine Rakete wachsen.“ / Wunschliste: „Sortiere die Wünsche: erst der billigste! Such dir dann ein Sparziel aus.“ / Rucksack: „Wir packen den Rucksack. Was brauchst du wirklich? Tippe es an!“ / Einkaufswagen: „Kauf erst das, was du wirklich brauchst. Pass auf dein Geld auf!“ / Kosmo hat Hunger: „Kosmo hat Hunger. Was ist gut für ihn?“ / Zwei Läden: „Beide Läden verkaufen dasselbe. Wo ist es billiger?“ / Packung: „Große oder kleine Packung? Wo bekommst du mehr für dein Geld?“ / Angebots-Detektiv: „Ist das Angebot wirklich billiger? Du entscheidest!“ / Jobs: „Hier gibt es Arbeit. Mitmachen bringt Geld!“ / Fleiß-Uhr: „Mehr Arbeit bringt mehr Lohn. Aber die Zeit läuft!“ / Limonadenstand: „Dein eigener Stand! Kauf ein, such dir einen Preis und verkaufe.“ / Bäumchen-Bank: „Lege dein Geld an den Baum. Warte ein paar Tage, dann wachsen Früchte!“ / Leihen: „Du bekommst {leih} Euro von Kosmo. Zurück musst du {zurueck} Euro geben!“ / Sparen oder Leihen: „Erst sparen oder gleich leihen? Probiere beides aus!“ / Geschenk: „Such ein Geschenk aus. Nicht alles passt in dein Geld!“ / Spenden-Topf: „Mit deinem Geld hilfst du Tieren. Dafür gibt es eine Belohnung!“ / Gemeinsames Ziel: „Du und Kosmo sparen zusammen. Schafft ihr das Ziel?“

## 5. Gestaltung

- **Stil:** vorhandenes Weltraum-Design (dunkler Sternenhimmel, flache Farben, runde Formen) wird unverändert weitergeführt; neue Screens nutzen dieselben Farb- und Formregeln.
- **Farben:** Hintergrund-Verlauf #0B1026 → #1C2B4D; Karten #16233F mit 16 dp Ecken; Text #FFFFFF. Planetenfarben: Welt 1 unverändert, Wunschmond #C77DFF, Brauchwas #FF9F45, Schnäppchen-Stern #FFD166, Fleißstern #FF6B6B, Zinsinsel #4ADE80, Herzstern #FF7EB6. Fortschrittsring: gefüllt in Planetenfarbe, leer #2A3A5C, Ringbreite 8 dp.
- **Typografie:** vorhandene Schrift weiterverwenden. Größen auf dem Tablet: Titel 32 sp, Ortsnamen 18 sp, Zahlen (Preise, Münzen) 28 sp fett, Kosmo-Sprechblase 20 sp; nichts unter 16 sp.
- **Symbole ohne Lesen (alle Vektor, flach, dünne dunkle Kontur):** Häkchen grün #3DDC84 mit weißem Haken; Sterne gold #FFD166, leere Sterne als dunkle Umrisse; Schloss #8FA3C8 auf dunklem Kreis; Münze gold mit Zahl; Sparschwein; Sonne und Mond für Spieltage; Zeiger-Uhr; Gießkanne, Roboter, Paket, Kiste; Limonadenkrug; Baum mit Münz-Früchten; Kosmo-Hand; Geschenk; Topf mit Herz; zwei Hände; Lupe; Daumen hoch und durchgestrichen; Ladenfront; Packung; Eistüte; Rucksack; Einkaufswagen; Wunsch-Stern; Liste. Preise immer als Zahl mit €-Münze.
- **Raketenteile** als klar unterscheidbare Silhouetten: Flügel, Streifen-Lackierung, Flammen-Antrieb, Fenster, Antenne, Landebeine, Stern-Aufkleber; fehlende Teile als gestrichelte Umriss-Silhouette, damit das nächste Ziel sichtbar bleibt.
- **Bewegung:** Planeten schweben sanft (4 s Sinus), Rakete schwebet leicht; Antipp-Puls 100 ms (Skalierung 0,95); Ring füllt in 600 ms, Häkchen poppt (200 ms), Sterne erscheinen nacheinander (je 150 ms Versatz); Feier 3–5 s mit höchstens 60 Partikeln; Screen-Übergänge 300 ms weich. Bei System-Einstellung „Animationen aus“ dauert die Feier 1 s ohne Partikel.

## 6. Leistung

Budget auf dem Fire HD 10 (schwächste Hardware): Übersicht und Welt-Screen 60 fps im Leerlauf und beim Scrollen, Feier mindestens 45 fps im Mittel, Kaltstart bis bedienbare Übersicht unter 3 s, Speicher unter 300 MB, APK-Zuwachs unter 20 MB. Eingehalten durch: Vektorgrafiken für alle neuen Symbole und Planeten (keine großen Bitmaps), höchstens 60 Partikel in der Feier, ein gemeinsamer AnimationController pro Screen für Dauerkanimationen, `RepaintBoundary` um Rakete und jeden Planeten, Aufbau nur sichtbarer Planeten (`ListView.builder`), Spielstand-Schreiben asynchron und entprellt, TTS und Sounds über die vorhandenen Player ohne zusätzliche Instanzen.

## 7. Tests

- **Unit-Tests:** Freischaltung (3 Orte geschafft → nächste Welt frei), Welt-Abschluss, Raketenteil-Reihenfolge (A1), Alter → Profil (A2-Werte für 6, 8, 10), Migration Altstand → Welt 1 mit geschafften Orten, Speichern/Laden-Rundgang, Sentry-Filter (Event mit Tags/Kontext `alter` kommt gefiltert zurück), Spielregeln aller 18 neuen Spiele als reine Logikklassen (Eisdiele-Runden, Sortierung, Preisvergleich, Zins-Früchte, Leih-Beträge, Spendenbetrag, Ziel-Rechnung).
- **Widget-Tests:** Fortschrittsring 0/3, 2/3, 3/3; OrtKarte mit Häkchen und Sternen; gesperrter Planet mit Schloss und Kosmo-Hinweis; Alterspicker (fünf Knöpfe, ≥ 48 dp, kein Textfeld, nicht wegklickbar); Feier endet automatisch und durch Antippen, Übersicht danach bedienbar; Rakete zeigt alle Teile; jedes Minispiel wird im Test ausschließlich über Bild-Knöpfe (Taps) gelöst; Kosmo-Sätze über die Aufzeichnungs-SprachAusgabe mit Wortlaut aus `kosmo_texte.dart` geprüft.
- **Goldens** (build/abnahme-bilder): uebersicht, uebersicht_gesperrt, welt_screen, feier, alter_waehlen sowie je Welt ein Spiel-Screenshot; Schriften vorher mit `FontLoader` laden.
- **Abnahme** in `test/abnahme`, Lauf mit `flutter test test/abnahme`.

## 8. Prüfbarkeit

Alle Akzeptanzkriterien haben eine Prüfart und sind mit diesem Entwurf prüfbar:

- [test] „ohne Lesen spielbar“ bei allen Spielen: prüfbar, weil jedes Spiel ausschließlich über Bild-Knöpfe lösbar ist und alle Anweisungen über die Sprachausgabe kommen; der Widget-Test löst jedes Spiel nur mit Taps.
- [test] Kosmo per Sprachausgabe (AP5, AP8, AP11, AP14, AP17, AP20, AP23): prüfbar über die Aufzeichnungs-SprachAusgabe mit Wortlaut aus dem Katalog.
- [test] „Alter in keinem Fehlerbericht“ (AP2): prüfbar über den Unit-Test des Filters.
- [test] „genau einmal abgefragt“ (AP2): prüfbar, weil der Picker nicht wegklickbar ist und `alter` danach gesetzt ist (zweiter Start fragt nicht).
- [test] „App arbeitet komplett offline“ (AP1): alle Tests laufen ohne Netzwerk; die gesamte Funktion ist ohne Verbindung prüfbar.
- [test] „flüssig“-Kriterien in AP4 sind [manuell]: nur auf dem Gerät vom Owner prüfbar; das Budget aus Abschnitt 6 liefert den Maßstab, Goldens liefern das Soll-Bild.
- [schritt:flutter test] läuft, weil alle genannten Tests mit `flutter test` laufen.

## 9. Zuordnung zu den Arbeitspaketen

| AP | Module |
|---|---|
| AP1 | `lib/spielstand/` (Schema, Migration), Startablauf |
| AP2 | `lib/alter/` (AltersPicker, Profil), `lib/fehlerberichte/` (Filter), einmalige Abfrage |
| AP3 | Charakterbogen in der Übersicht (Alter ändern), `lib/alter/` |
| AP4 | `lib/fortschritt/` (Ring, OrtKarte), Übersicht, Welt-Screen |
| AP5 | `lib/welten/` (Katalog), Freischaltungsregeln, gesperrte Planeten, Kosmo-Hinweis |
| AP6 | `lib/rakete/` (Teile, Rakete-Widget, Feier) |
| AP7 | Profil-Injektion in die drei vorhandenen Spiele |
| AP8 | Wunschmond-Eintrag, `lib/spiele/wunschmond/eisdiele.dart` |
| AP9 | `lib/spiele/wunschmond/sparschwein_rennen.dart` |
| AP10 | `lib/spiele/wunschmond/wunschliste.dart` |
| AP11 | Brauchwas-Eintrag, `lib/spiele/brauchwas/rucksack.dart` |
| AP12 | `lib/spiele/brauchwas/einkaufswagen.dart` |
| AP13 | `lib/spiele/brauchwas/kosmo_hunger.dart` |
| AP14 | Schnäppchen-Stern-Eintrag, `lib/spiele/schnaepchenstern/zwei_laeden.dart` |
| AP15 | `lib/spiele/schnaepchenstern/packung.dart` |
| AP16 | `lib/spiele/schnaepchenstern/angebots_detektiv.dart` |
| AP17 | Fleißstern-Eintrag, `lib/spiele/fleissstern/jobs.dart` |
| AP18 | `lib/spiele/fleissstern/fleiss_uhr.dart` |
| AP19 | `lib/spiele/fleissstern/limonadenstand.dart` |
| AP20 | Zinsinsel-Eintrag, `lib/spiele/zinsinsel/baeumchen_bank.dart` |
| AP21 | `lib/spiele/zinsinsel/leihen.dart` |
| AP22 | `lib/spiele/zinsinsel/sparen_oder_leihen.dart` |
| AP23 | Herzstern-Eintrag, `lib/spiele/herzstern/geschenk.dart` |
| AP24 | `lib/spiele/herzstern/spenden_topf.dart` |
| AP25 | `lib/spiele/herzstern/gemeinsames_ziel.dart` |

Reihenfolge und Schnitt wie in der Spezifikation. „Welt betreten“ ist jeweils nur Katalogeintrag, Ortskarten und Kosmo-Intro; der Welt-Screen selbst ist generisch und wird in AP4 einmal gebaut.

## 10. Risiken

- Die vorhandene Codestruktur ist dem Design nicht bekannt; Entwicklung ordnet die Module den vorhandenen Ordnern zu, ohne die Verantwortlichkeiten zu ändern.
- 18 neue Spiele: ohne konsequente Nutzung der Hülle driftet Optik und Bedienung auseinander; das Review prüft jedes neue Spiel gegen die Hülle.
- Fehlende TTS-Stimme auf dem Gerät (Fire HD): die Vorlesefunktion gibt es bereits; ohne Stimme bleiben Piktogramme, Kosmo-Texte werden zusätzlich in der Sprechblase gezeigt – für „erklärte“ Inhalte bleibt das ein Restrisiko.
- Balancing-Werte (A2) sind Vorgaben; die Feinjustierung bleibt wie in der Spezifikation offen.
- Migration: „gespielt = geschafft“ kann Fortschritt zeigen, den das Kind nicht als geschafft empfindet – laut R8 gewollt; der Sterne-Fallback (1 Stern) ist Entwurfsentscheidung.
- Leih-Beträge: A6 nennt fest 5 € → 6 €, AP21 verlangt „Beträge nach Alter“. Entwurfsentscheidung: 6–7 Jahre 5 → 6, 8–9 Jahre 8 → 10, 10 Jahre 12 → 15; Hinweis an die Spezifikation geht raus.
- Altersänderung während eines laufenden Spiels: das Profil wird beim Start eines Minispiels gelesen; neue Werte gelten ab dem nächsten Spielstart (erfüllt AP3).
