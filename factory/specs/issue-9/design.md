**Entwurf zu AP1: Kosmo-Texte im Einkaufsladen passen zur Situation**

**1. Architektur**
Keine Architekturänderung. Der Fix folgt dem bestehenden Muster: Kosmo-Sätze sind Konstanten in `companion.dart`, die phaseabhängige Auswahl passiert per switch im Screen. Ich gehe bewusst keine neue Abstraktion (z. B. eine zentrale Phasen→Text-Tabelle): Bei zwei betroffenen Stellen wäre das eine Umgestaltung außerhalb des Umfangs ohne Nutzen, und die Sprachdatei-Zuordnung hängt ohnehin am Wortlaut der Konstanten.

**2. Module und Verzeichnisstruktur**
- `lib/ui/widgets/companion.dart`: enthält die Kosmo-Text-Konstanten. Änderung: nur der Wert von `KosmoTexte.einkaufsladenWechselgeld`.
- `lib/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart`: Stateful-Screen des Bezahl-Minigames mit `_Phase` und dem Wechselgeld `_zurueck`. Änderung: ein zusätzlicher Fall `_Phase.fertig` im switch, der den Kosmo-Text liefert (rund um Zeile 205).
- `lib/core/services/kosmo_audio_index.g.dart` (generiert, Satz→Datei) und `assets/audio/kosmo/einkaufsladenWechselgeldNeu.mp3`: unverändert, werden nicht angefasst; relevant, weil der neue Wortlaut an den Index-Eintrag gebunden ist.
- `test/abnahme/`: eine neue Testdatei (Vorschlag, Entwurfsentscheidung: `einkaufsladen_bezahlen_kosmo_text_test.dart`).
- `test/ui` und `test/langsam`: bestehende Golden-Tests; betroffene Goldens werden neu erzeugt.

**3. Datenmodell und Zustand**
Zustandsträger ist der State des Bezahl-Screens: die Phase (`_Phase`, u. a. bezahlen, wechselgeld, fertig) und `_zurueck`, das noch zurückzugebende Wechselgeld. Zustandswechsel geschehen nur durch die Gesten des Kindes: Münze auf die Kasse ziehen (bezahlen → wechselgeld bei Überzahlen), Wechselgeld aus der Schublade entnehmen (wechselgeld → fertig mit Belohnungsfenster). Der angezeigte Kosmo-Text ist abgeleiteter Zustand, es kommt keine neue State-Variable hinzu. Neu: Im Fall `_Phase.fertig` wird der Text aus `_zurueck` abgeleitet – nicht leer → `KosmoTexte.einkaufsladenWechselgeld`, leer → der bestehende Bezahlen-Text der Phase bezahlen (Annahme A1). Entwurfsentscheidung: `nicht leer` typgerecht umsetzen (Liste: `isNotEmpty`, Betrag: `> 0`) und die Konstante wiederverwenden statt den Satz zu kopieren.

**4. Screens und Bedienung**
Betroffen ist nur der Bezahl-Screen des Einkaufsladens (Zweck: Zahlen mit Münzen üben, Wechselgeld verstehen). Elemente unverändert: Kasse/Ablage, Münzen, Schublade in der Wechselgeld-Phase, Belohnungsfenster in der Phase fertig. Übergänge unverändert, weiterhin per Drag mit großen, kindgerechten Bedienflächen für Tablets (Fire HD 10, Lenovo Tab M10 Plus, Zielgruppe Kinder). Nur die Textinhalte ändern sich: kurze Sätze in der Du-Form, neutral und ohne Vorwurf (statt „Du hast zu viel bezahlt!“ künftig „Jetzt bekommst du Geld zurück! Zieh es dir aus der Schublade.“). Der neue Satz ist nur geringfügig länger als der alte; die Sprechblase bleibt auf dem 10,1"-Tablet ohne Scrollen lesbar, ein Zeilenumbruch mehr ist vertretbar und wird über die Goldens visuell geprüft. Keine neuen Animationen, Rückmeldungen oder Interaktionselemente.

**5. Gestaltung**
Unverändert: Stil, Farben, Typografie, Abstände und Bewegung kommen weiterhin ausschließlich aus `lib/ui/theme.dart`; keine neuen Werte, Icons oder Zeichnungen im Code. Der neue Text hält die Tonform der übrigen Kosmo-Sätze (Du-Form, kurze Aufforderung mit Ausrufezeichen). Durch den geänderten Wortlaut ändern sich Pixel in den Goldens – das ist der einzige gestalterische Effekt.

**6. Leistung**
Der Fix berührt die Budgets nicht: ein geändertes String-Literal und ein zusätzlicher switch-Fall sind O(1), es kommen keine Widgets, Animationen, Assets oder Ladevorgänge hinzu (die MP3 existiert bereits und ist im Index registriert). Bildrate (stabile 60 fps beim Münz-Drag auf dem Fire HD 10 als schwächster Hardware), Startzeit und Speicher bleiben damit genau auf dem Stand des Bestands.

**7. Tests**
- Unit-Tests: `test/unit/services_test.dart` (zu jedem Kosmo-Satz eine Datei im Index) bleibt unverändert und grün, weil der Wortlaut exakt dem Index-Eintrag entspricht (AK4). Keine neuen Unit-Tests nötig.
- Abnahmetest (neu, `test/abnahme/`): spielt Überzahlen → Wechselgeld vollständig aus der Schublade entnehmen → Belohnung und vergleicht die Kosmo-Texte exakt (AK1, AK2); zweiter Fall passende Zahlung ohne Wechselgeld → hinter der Belohnung der Bezahlen-Text (AK3). Muss vor der Änderung fehlschlagen.
- Golden-Tests: betroffene Goldens in `test/ui` und `test/langsam` mit `--update-goldens` neu erzeugen und ansehen; bestehende Tests nur anpassen, wo sie das alte Verhalten festgeschrieben haben, nie abschwächen.

**8. Prüfbarkeit**
- AK1 [test]: Abnahmetest liest den angezeigten Kosmo-Text der Wechselgeld-Phase und vergleicht ihn Zeichen für Zeichen. ✔
- AK2 [test]: Abnahmetest spielt den vollständigen Ablauf und vergleicht den Text in der Phase fertig. ✔
- AK3 [test]: Abnahmetest mit passender Zahlung, Vergleich des unveränderten Bezahlen-Texts. ✔
- AK4 [schritt:flutter test test/unit]: bestehender services_test grün, da Wortlaut und Index-Eintrag übereinstimmen; keine neue Datei, kein `erzeuge.py`-Lauf. ✔
- AK5 [schritt:flutter analyze / schritt:flutter test --exclude-tags langsam / schritt:flutter test --tags langsam]: Projektbefehle, Goldens nach Neu-Erzeugung grün. ✔
Alle Prüfarten sind vorhanden und mit diesem Entwurf tatsächlich prüfbar; keine Rückfrage an die Spezifikation nötig.

**9. Zuordnung zu den Arbeitspaketen**
AP1 umfasst alles in einem Schnitt: `companion.dart` (Konstante), `einkaufsladen_bezahlen.dart` (switch-Fall `_Phase.fertig`), neue Abnahmetestdatei in `test/abnahme/`, Neu-Erzeugung der betroffenen Goldens in `test/ui` und `test/langsam`. Reihenfolge wie im Issue: 1. fehlschlagender Abnahmetest, 2. Änderung, 3. `flutter analyze` und `flutter test`, 4. Goldens neu erzeugen und ansehen.

**10. Risiken**
- Wortlaut weicht ab (Groß-/Kleinschreibung, Satzzeichen) → Sprachdatei passt nicht mehr und `services_test.dart` wird rot. Abhilfe: Satz exakt aus der Spezifikation übernehmen.
- Determinismus des Abnahmetests: Sind Preise oder Münzwerte im Screen zufällig, braucht der Test eine feste Konfiguration; ginge das nur mit Änderungen außerhalb der zwei Produktivdateien, ist vorher die Spezifikation zu fragen.
- Goldens: Der Text taucht womöglich in mehreren Golden-Dateien auf; nur wirklich betroffene neu erzeugen und jedes Bild ansehen (Zeilenumbruch auf dem kleinsten Tablet).
- Falsch interpretiertes „nicht leer“ bei `_zurueck` würde den sonst-Zweig (AK3) brechen – typgerechte Prüfung wie oben.
- Performance/Stabilität: kein Risiko, da nur Konstante und ein switch-Fall.
