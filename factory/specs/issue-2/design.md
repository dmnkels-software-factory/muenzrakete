Entwurf für #13. Die zwei offenen Design-Fragen (Platzierung des Schließen-Knopfs, Farbwahl des runden Knopfs) entscheide ich als Entwurfsentscheidung innerhalb der Bausteine aus `lib/ui/theme.dart`; alles andere folgt der Spezifikation wörtlich.

## 1. Architektur

Die Änderung ist eine reine Widget-Verkabelung im bestehenden UI-Layer: ein neuer Konstruktor-Parameter `abbrechbar` am `AltersDialog` steuert `PopScope` und das Vorhandensein des Schließen-Knopfs; `zeigeCharakterbogen` ist der einzige Aufrufer mit `abbrechbar: true`. Die Pflichtabfrage (`start_screen.dart`, `alters_abfrage_screen.dart`) bleibt unverändert, weil sie den Default `false` nutzt. Kein neuer State, keine neuen Pakete – das ist die kleinste Änderung, die alle Kriterien erfüllt, und sie hält Pflichtabfrage und optionale Abfrage in genau einem Widget-Codepfad zusammen.

## 2. Module und Verzeichnisstruktur

- `lib/ui/widgets/alters_dialog.dart`: `AltersDialog` erhält `final bool abbrechbar` (Standard `false`), Hüllung in `PopScope(canPop: abbrechbar)`, bei `abbrechbar: true` zusätzlich den Schließen-Knopf. Verantwortlich für Darstellung und Schließverhalten beider Modi.
- `lib/ui/widgets/charakterbogen.dart`: `zeigeCharakterbogen` öffnet mit `barrierDismissible: true` und übergibt `abbrechbar: true`. Verantwortlich dafür, dass nur dieser Weg abbrechbar ist.
- `world_screen.dart`: ersetzt den KosmoKnopf durch den runden Alter-Knopf (gleicher Key `kosmo_knopf`, gleiche Position, gleicher Tipp-Callback).
- `test/abnahme/`: neue Abnahmetests für Kriterien 1–6.
- `test/ui`, `test/langsam`: betroffene Goldens werden neu erzeugt.
- `lib/ui/theme.dart`: wird nur gelesen (`BackCircleButton`, `Symbol.pfeilLinks`, `AppText.karte`, `AppTouch.min`), nicht geändert. Keine neuen Dateien außer den Abnahmetests.

## 3. Datenmodell und Zustand

Kein neues Datenmodell. Der einzige persistente Zustand ist das bereits lokal gespeicherte Alter; er wird weiterhin nur durch eine tatsächliche Alterswahl im Dialog geändert – niemals durch Schließen. `abbrechbar` ist ein unveränderlicher Konstruktor-Parameter (kein State): `false` = Pflichtabfrage (kein `canPop`, kein Schließen-Knopf), `true` = optionale Abfrage (canPop, Schließen-Knopf, Tipp daneben schließt). `Navigator.pop` beim Schließen-Knopf gibt nichts zurück, damit keine Auswahl als Ergebnis interpretiert werden kann.

## 4. Screens und Bedienung

Zielgruppe sind Kinder von 6 bis 10 auf Tablets (Fire HD 10, Lenovo Tab M10 Plus als Minimum). Touchflächen bleiben bei `AppTouch.min` oder größer, Rückmeldung kommt ausschließlich über das bestehende Press-Feedback der vorhandenen Knöpfe, neue Animationen gibt es nicht.

**Welt-Screen (betroffen):** Oben rechts steht künftig anstelle der Rakete ein runder Knopf mit dem gespeicherten Alter als Zahl (Key `kosmo_knopf`). Ein Tipp öffnet unverändert den Charakterbogen. Sonst ändert sich am Screen nichts.

**Alters-Dialog, abbrechbar (über den Knopf geöffnet):** Die Karte zeigt oben eine eigene, linksbündige Zeile mit dem Schließen-Knopf (`BackCircleButton`, `Symbol.pfeilLinks`, Key `alter_schliessen`, Label „Schließen“). Darunter folgt der bisherige Inhalt (Titel, Alter-Knöpfe 6–10) unverändert. Schließen erfolgt dreifach: Knopf, Zurück-Geste, Tipp neben die Karte – in allen Fällen ohne Änderung des Alters.

**Alters-Dialog, Pflicht (ohne gespeichertes Alter, unverändert):** Keine Schließen-Zeile, kein Platzhalter; Zurück und Tipp daneben bleiben wirkungslos. Die einmalige Abfrage bleibt Pflicht.

Übergänge: Dialog öffnet und schließt mit der Standard-Dialog-Animation; nach dem Schließen steht das Kind wieder auf dem Welt-Screen mit unverändertem Alter.

## 5. Gestaltung

- **Schließen-Knopf (Entwurfsentscheidung):** Eigene Zeile oben in der Karte, linksbündig, mit dem Standard-Innenabstand, den die Karte bereits für ihren Inhalt nutzt. Der Pfeil nach links gehört visuell nach links und entspricht der Lesegewohnheit der Kinder; `BackCircleButton` bringt Kreisfläche, Pfeilfarbe und Press-Feedback bereits mit und wird nicht umgestylt. Bei `abbrechbar: false` entsteht kein Leerraum – die Pflichtabfrage bleibt pixelidentisch.
- **Runder Alter-Knopf (Entwurfsentscheidung):** Durchmesser exakt `AppTouch.min` (Minimum, konsistent mit den anderen runden Knöpfen der Welt), Kreisfläche in derselben Farbe wie die Kreisfläche des `BackCircleButton`, Zahl in `AppText.karte` in derselben Farbe wie dessen Pfeilsymbol – so erbt der Knopf die bestehende runde Knopffamilie und es wird kein neuer Farbwert erfunden. Die Zahl wird zentriert und von `FittedBox(fit: BoxFit.scaleDown)` umhüllt: bis „9“ bleibt `AppText.karte` unverändert, nur „10“ schrumpft notfalls minimal, statt beschnitten zu werden.
- **Typografie:** ausschließlich `AppText.karte` für die Zahl und die bestehenden Stile für Titel und Alter-Knöpfe; keine neuen Größen.
- **Bewegung:** nur die Standard-Dialog-Transition und das bestehende Press-Feedback; keine eigenen Animationen.

## 6. Leistung

Budget auf der schwächsten Zielhardware (Fire HD 10): Bildrate unverändert zur aktuellen App (flüssige 50–60 fps im Welt-Screen), Startzeit unverändert, kein zusätzlicher Speicherbedarf. Eingehalten wird das, weil die Änderung ausschließlich zustandslose Widgets betrifft: kein Timer, kein Listener, keine neue Animation, kein Layoutaufbau pro Frame. `FittedBox` wirkt nur einmal beim Layout des Knopfs.

## 7. Tests

- **Unit-Tests:** keine neuen – es gibt keine Rechenlogik; `abbrechbar` ist reine Verkabelung.
- **Abnahmetests (`test/abnahme/`):** Dialog über `kosmo_knopf` öffnen, dann je eigener Test für Schließen per `alter_schliessen`, per `handlePopRoute` und per Tipp neben den Dialog – nach jedem Schließen Alter unverändert prüfen; Pflichtabfrage ohne gespeichertes Alter auf denselben drei Wegen als nicht schließbar prüfen und keinen Key `alter_schliessen` finden; Knopf mit Alter 6 und 10 anzeigen (Zahl sichtbar, „10“ vollständig, Stil `AppText.karte`, Größe ≥ `AppTouch.min`, Kreisform gesetzt); Tipp auf `kosmo_knopf` öffnet den Charakterbogen.
- **Goldens (`test/ui`, `test/langsam`):** betroffene Goldens mit `--update-goldens` neu erzeugen und ansehen; bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben.

## 8. Prüfbarkeit der Akzeptanzkriterien

1. Schließen per Knopf, Alter bleibt – [test]: Key `alter_schliessen` ist eindeutig findbar, Schließen und Alterprüfung im Widget-Test prüfbar. ✓
2. Schließen per `handlePopRoute` – [test]: `PopScope(canPop: true)` nur bei `abbrechbar: true`, im Test auslösbar. ✓
3. Schließen per Tipp daneben – [test]: `barrierDismissible: true` nur bei `zeigeCharakterbogen`, Tipp auf den Rand im Test simulierbar. ✓
4. Pflichtabfrage bleibt Pflicht – [test]: kein `alter_schliessen` im Baum, `handlePopRoute` und Rand-Tipp ändern nichts. ✓
5. Knopf rund, Key `kosmo_knopf`, Alter als Zahl auch „10“, `AppText.karte`, ≥ `AppTouch.min` – [test]: Key, Textinhalt, Stil und Größe über den Widget-Baum prüfbar; Rundheit über die gesetzte Kreisform. ✓
6. Tipp öffnet Charakterbogen – [test]: Tipp auf `kosmo_knopf`, Charakterbogen-Dialog im Baum prüfen. ✓
7. Goldens Dialog neu erzeugt, Golden-Tests grün – [schritt:flutter test --tags langsam]: läuft in der Factory. ✓
8. Goldens Knopf neu erzeugt, Golden-Tests grün – [schritt:flutter test --tags langsam]: läuft in der Factory. ✓

Alle Kriterien sind mit ihrer Prüfart in diesem Entwurf prüfbar; keine offene Prüfbarkeit.

## 9. Zuordnung zu den Arbeitspaketen

- **AP1 – Charakterbogen-Dialog schließbar machen, Pflichtabfrage bleibt (Kriterien 1, 2, 3, 4, 7):** ändert `lib/ui/widgets/alters_dialog.dart` (Parameter, `PopScope`, Schließen-Knopf) und `lib/ui/widgets/charakterbogen.dart` (`barrierDismissible: true`, `abbrechbar: true`); legt die Abnahmetests für die drei Schließwege und die Pflichtabfrage an; neu erzeugte Goldens für den Dialog.
- **AP2 – Knopf oben rechts zeigt Alter als Zahl (Kriterien 5, 6, 8):** ändert `world_screen.dart` (runder Knopf, Key `kosmo_knopf`); legt die Abnahmetests für Alter 6/10, Größe, Stil und das Öffnen des Charakterbogens an; neu erzeugte Goldens für den Knopf.

Reihenfolge und Schnitt wie in der Spezifikation: AP1 zuerst, AP2 danach; beide sind voneinander unabhängig, nach jedem Paket ist die App lauffähig.

## 10. Risiken

- **Golden-Verschiebungen:** Der zusätzliche Schließen-Knopf macht den abbrechbaren Dialog minimal höher. Betroffene Goldens müssen neu erzeugt und gesichtet werden (geplant); Goldens der Pflichtabfrage dürfen sich nicht ändern – deshalb kein Platzhalter bei `abbrechbar: false`.
- **Zweistelliges „10“:** Falls `AppText.karte` auf `AppTouch.min` nicht komplett passt, greift die `FittedBox`-Sicherung und verkleinert nur die Zahl, statt sie zu beschneiden; der Abnahmetest mit Alter 10 deckt das ab.
- **Ungewolltes Schließen per Rand-Tipp:** Bei `barrierDismissible: true` kann ein Kind den Dialog durch Tippen neben die Karte schließen – das ist gewollt und ungefährlich, weil das Alter dabei nie geändert wird.
- **`handlePopRoute` im Test:** Je nach Flutter-Version reagiert die Testbindung leicht unterschiedlich auf `PopScope`; die Abnahmetests werden zuerst geschrieben und zeigen sofort, ob der Simulationsweg passt – bei Abweichung wird nur der Testaufbau angepasst, nicht das Verhalten.
