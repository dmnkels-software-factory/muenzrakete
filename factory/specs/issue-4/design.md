**Design zu AP1 – Minispiel-Karte ohne Schwierigkeits-Sterne**

Hinweis der Spezifikation berücksichtigt: kein neues Design, das Kartenlayout bleibt. Der Entwurf beschreibt nur, was sich ändert, und legt die eine offene Detailfrage (Umgang mit dem Platz der Sterne) fest.

**1. Architektur**
Keine strukturelle Änderung. `MinigameKarte` bleibt ein reines Darstellungs-Widget, das seine Daten (Minigame samt Fortschritt) unverändert über den Konstruktor bekommt; Modell, Datenfluss und alle anderen Screens bleiben wie sie sind. Die Schwierigkeit wird schlicht nicht mehr in der Karte angezeigt – der minimale Eingriff, den Auftrag und Spezifikation verlangen. Neue Pakete, Icons oder Werte außerhalb von `lib/ui/theme.dart` sind nicht nötig.

**2. Module und Verzeichnisstruktur**
- `lib/ui/widgets/minigame_karte.dart` – einziges geändertes Produktivmodul: `_sterne()` und sein Aufruf entfallen, der Semantik-Text der Karte verliert den Bestandteil „Schwierigkeit x von 3 Sternen“.
- `test/abnahme/` – eine neue Abnahmetest-Datei für AK1–AK3 (z. B. `minigame_karte_test.dart`).
- `test/ui` und `test/langsam` – bestehende Widget-/Golden-Tests, die die Karte zeigen, werden an die neue Darstellung angepasst und deren Goldens neu erzeugt; nicht gelöscht, nicht abgeschwächt.
Keine neuen Verzeichnisse, keine neuen Abhängigkeiten.

**3. Datenmodell und Zustand**
Unverändert. `minigame.schwierigkeit` bleibt im Modell (AK3); es gibt keinen neuen Zustand und keine neuen Typen. Die Karte hält weiterhin keinen eigenen Zustand, sie wird nur schmaler im Widget-Baum.

**4. Screens und Bedienung**
Betroffen ist ausschließlich die Minigame-Karte:
- Zweck bleibt: Minigame auf einen Blick erkennbar machen (für Kinder ab ca. 6 Jahren, Tablet, Querformat).
- Elemente: Nach der Änderung zeigt die Karte keine Sterne mehr; Titel, Motiv und alle übrigen Bestandteile bleiben an derselben Stelle mit denselben Abständen. Keine neuen Bedienelemente, kein neuer Text, keine neuen Übergänge oder Animationen.
- Zur freigewordenen Stelle (Entwurfsentscheidung, Präzisierung zu A1): `_sterne()` samt Aufruf wird ohne Ersatz entfernt. Ein Abstand, der *ausschließlich* die Sterne von ihrem Nachbarn getrennt hat, entfällt mit; Abstände zwischen zwei verbleibenden Elementen bleiben unverändert. So gibt es weder einen Lochplatz noch doppelten Leerraum (AK5). Der Platz wird nicht neu gefüllt, die Schwierigkeit wird nicht anderweitig in der Karte gezeigt.
- Rückmeldung und Animationen: unverändert, da sich an der Interaktion nichts ändert.

**5. Gestaltung**
Keine Änderung an Stil, Farben, Typografie oder Bewegung. Es entfallen nur die `SymbolBild`-Instanzen mit `Symbol.stern` und `Symbol.sternLeer`. Alle verbleibenden Werte kommen weiterhin ausschließlich aus `lib/ui/theme.dart`; keine Material-Icons, keine Zeichnungen im Code, keine neuen Grafiken. Die verbleibende Karte muss ohne die Sternzeile weiterhin wie bisher aussehen (gleiche Ecken, Flächen, Schrift).

**6. Leistung**
Durch die Änderung ergibt sich kein neues Budget: Auf den Mindestgeräten (Fire HD 10, Lenovo Tab M10 Plus) werden pro Karte nur weniger Widgets aufgebaut – die bestehenden Anforderungen an Bildrate beim Scrollen und Startzeit bleiben unberührt. Nichts Neues, das ein Budget verletzen könnte.

**7. Tests**
- Unit-Tests: keine Änderung; das Modell ist unverändert.
- Abnahmetests (`test/abnahme/`, neu):
  - AK1: `MinigameKarte` mit einem Minigame (Schwierigkeit und Fortschritt gesetzt) rendern; im Baum findet sich kein `SymbolBild` mit `Symbol.stern` oder `Symbol.sternLeer`.
  - AK2: Semantik-Text der Karte (eigener Knoten samt Nachkommen) enthält den Bestandteil „Schwierigkeit … von 3 Sternen“ nicht mehr. Dafür Semantics im Test aktivieren (`ensureSemantics`), sonst ist der Knoten leer.
  - AK3: Minigame mit gesetzter Schwierigkeit anlegen und unverändert wieder auslesen.
  - AK1- und AK2-Test müssen vor der Änderung fehlschlagen, danach grün sein.
- Widget-/Golden-Tests (`test/ui` ohne Tag `langsam`, `test/langsam` mit Tag `langsam`): betroffene Goldens mit `--update-goldens` neu erzeugen und ansehen – Kriterium: keine Sterne mehr auf der Karte, kein störender Leerraum, übriges Layout identisch. Bestehende Tests, die alte Sternanzahl oder alten Semantik-Text festschreiben, werden auf die neue Darstellung angepasst.

**8. Prüfbarkeit**
- AK1 [test]: per Widget-Test prüfbar (Finden nach Typ und Symbol, erwartet nichts). Passt.
- AK2 [test]: per Semantik-Auslesung im Widget-Test prüfbar; Semantics muss im Test eingeschaltet sein. Passt.
- AK3 [test]: reiner Modell-Test. Passt.
- AK4 [schritt:…]: `flutter analyze`, `flutter test --exclude-tags langsam`, `flutter test --tags langsam` laufen als Schritte der Factory; das Neu-Erzeugen der Goldens ist Prozess, das Grünsein der Golden-Tests wird über die Schritte belegt. Passt.
- AK5 [manuell]: optische Beurteilung (Leerraum, Verständlichkeit) nur von Hand – über die neu erzeugten Goldens bzw. auf dem Gerät. Passt.
Alle Kriterien haben eine passende Prüfart; kein Kriterium scheitert erst im Test an fehlender Prüfbarkeit.

**9. Zuordnung zu den Arbeitspaketen**
AP1 (einziges Paket):
- ändert `lib/ui/widgets/minigame_karte.dart` (Schritte 1–3 des Auftrags),
- legt die neue Abnahmetest-Datei in `test/abnahme/` an,
- passt betroffene Tests und Goldens in `test/ui` und `test/langsam` an.
Reihenfolge bleibt wie in der Spezifikation: 1. fehlgeschlagener Test, 2. Änderung, 3. `flutter analyze` und `flutter test`, 4. Goldens neu erzeugen und ansehen.

**10. Risiken**
- Lag `_sterne()` in einer Row mit Trennabstand, könnte ein verbleibender Abstand als Leerraum wirken – die Abstandsregel aus Abschnitt 4 greift, die Goldens zeigen es sofort.
- Ein Semantik-Test ohne eingeschaltete Semantics findet keinen Text und wäre trügerisch grün – `ensureSemantics` ist im Test verpflichtend.
- Golden-Tests in `test/langsam` laufen nur mit Tag `langsam` und fehlen im schnellen Lauf – im langsamen Lauf mitprüfen und Goldens dort ebenfalls neu erzeugen.
- Bestehende Tests, die eine feste Sternanzahl prüfen, könnten nach dem Entfallen breiter werden als nötig – anpassen, nicht löschen oder abschwächen.
- Kein Risiko für Modell, andere Karten oder Screens; diese bleiben unangetastet.
