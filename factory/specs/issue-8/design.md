## Entwurf

### 1. Architektur

Bestehende Flutter-App mit Trennung von Spielzustand (`lib/core/state/game_state.dart`) und Anzeige (`bank.dart`); der Stack und der Auftrag („nur die genannten Stellen ändern“) geben die Architektur vor. Der Fehler liegt in der Spiellogik – `sparzielCent` wird nie angehoben –, deshalb wird die Anhebung zentral im Spielzustand angesiedelt, so dass beide Wege (nach der Feier und beim Laden) dieselbe Schleife nutzen. Die UI bekommt nur eine Anzeige-Klemme für das Fenster, in dem die Feier noch aussteht. Keine neuen Pakete, Icons, Zeichnungen oder Screens.

Entwurfsentscheidung: Die Anhebung wird als private Hilfsmethode in `game_state.dart` gekapselt (`void _sparzielAnheben()` mit `while (sparzielCent <= sparschweinCent) sparzielCent += _sparzielSchrittCent;`), aufgerufen in `sparzielGefeiert()` und im Ladepfad, jeweils gefolgt vom bestehenden Speichern. Verhalten identisch zur wörtlichen Umsetzung, aber ohne dieselbe Schleife an zwei Stellen zu duplizieren.

### 2. Module und Verzeichnisstruktur

- `lib/core/state/game_state.dart` – Spielzustand und -logik. Änderungen: Konstante `_sparzielSchrittCent = 500`, Anhebung in `sparzielGefeiert()`, Anhebung beim Laden.
- `bank.dart` (UI, Pfad wie im Bestand) – Bank-Screen mit Sparschwein, Balken und Sparziel-Zeile. Änderung: nur der linke Betrag der Sparziel-Zeile.
- `test/abnahme/` – neuer Abnahmetest mit eigenem Dateinamen (nichts überschreiben): Ablauf Feier → höheres Ziel → erneutes Erreichen feiert, beide Ladefälle, Anzeige-Klemme.
- `test/ui`, `test/langsam` – alle Goldens mit Sparziel-Bezug neu erzeugen.
- `factory/KONVENTIONEN.md` – vorab lesen. Alles andere bleibt unverändert.

### 3. Datenmodell und Zustand

Bestehende Felder in `GameState`, Typen unverändert: `sparschweinCent: int`, `sparzielCent: int`, `sparzielUngefeiert: bool` (true = Feier steht aus/offen). Neu: private Konstante `_sparzielSchrittCent = 500`.

Zustandsübergänge:
- Ziel erreicht (Stand ≥ Ziel, Ziel noch ungefeiert): Feier steht aus, Anzeige links geklemmt.
- `sparzielGefeiert()` (nach der Feier): Ziel anheben, dann speichern. Danach gilt immer `sparzielCent > sparschweinCent`.
- Laden: `sparschweinCent >= sparzielCent && sparzielUngefeiert == false` → gleiche Anhebung, dann speichern. Bei `sparzielUngefeiert == true` bleibt das Ziel unverändert, damit die ausstehende Feier erhalten bleibt.

Der Zustand lebt in `GameState`; geändert wird er nur durch `sparzielGefeiert()`, den Ladepfad und die bestehenden Einzahl- bzw. Feiermethoden. Die Klemme in `bank.dart` ist reine Anzeige und hält keinen Zustand. Invarianten: `_sparzielSchrittCent > 0` garantiert Terminierung; Anhebung ist idempotent; nach Anhebung liegt das Ziel stets strikt über dem Stand. Bei ausstehender Feier und Stand unter dem Ziel ist `min(Stand, Ziel)` automatisch der Stand – die Klemme ändert dort nichts.

### 4. Screens und Bedienung

Nur der Bank-Screen ist betroffen; SparzielFeier und alle anderen Screens bleiben unverändert (kein Hinweis auf das neue Ziel in der Feier – offen, eigenes Issue).

- Zweck: Fortschritt zum Sparziel zeigen. Elemente: Sparschwein, Fortschrittsbalken, Sparziel-Zeile „links / rechts“. Neu: Der linke Betrag zeigt `min(gespart, ziel)` in Cent, solange `sparzielUngefeiert == true`; rechter Betrag und Balken bleiben unverändert.
- Übergänge: Ziel erreicht → SparzielFeier (unverändert) → zurück zur Bank mit neuem Ziel, Zeile dann z. B. „11,40 € / 15,00 €“, Balken entsprechend (76 %), füllt sich beim Weitersparen Richtung 15,00 €.
- Zielgruppe Kinder (Testalter 6) auf Android-Tablets (Fire HD 10, Lenovo Tab M10 Plus): keine neuen Bedienflächen, kein neuer Text, keine neue Animation – nur der Zahlenwert links ändert sich. Rückmeldung bleibt die vorhandene Feier.

### 5. Gestaltung

Unverändert: keine neuen Farben, Schriften, Icons, Abstände oder Animationen; alle UI-Werte weiter nur aus `lib/ui/theme.dart`. Die Sparziel-Zeile nutzt die bestehende Formatfunktion für Cent-Beträge (deutsch: Komma, zwei Nachkommastellen, „€“), damit „11,40 € / 15,00 €“ und „5,00 € / 5,00 €“ wie gewohnt aussehen. Entwurfsregel: Klemme in Cent rechnen, nie auf formatierten Strings.

### 6. Leistung

Schwächste Zielhardware: Fire HD 10. Budget: 60 fps bzw. 16 ms pro Frame bei Animationen; Startzeit und Speicher unverändert zur aktuellen Version. Hält die Umsetzung ein: Die Anhebung ist eine Ganzzahlschleife, die einmalig pro Feier bzw. Laden läuft – O(Differenz / 500), bei 11,40 € zwei Iterationen, selbst bei 10 000 € nur 2000 – und liegt weit unter jedem Frame- oder Startbudget. Die Klemme ist ein `min()` pro Build der Sparziel-Zeile. Keine neuen Widgets, Assets oder Animationen.

### 7. Tests

- Logik (im neuen Abnahmetest in `test/abnahme/`, wie vom Owner verlangt; bestehende Unit-Tests nur anpassen, wo sie das alte Verhalten festschreiben): Anhebung in 500er-Schritten (1140/500 → 1500), Exakt-Treffer hebt ebenfalls an (1500/1500 → 2000), Laden mit `sparzielUngefeiert == false` hebt an und speichert (auch nach erneutem Laden 1500), Laden mit `true` hebt nicht, Idempotenz.
- Widget/Golden (`test/ui`, `test/langsam`): Sparziel-Zeile mit Klemme im Feier-Fenster („5,00 € / 5,00 €“), Sparziel-Zeile nach der Feier („11,40 € / 15,00 €“); alle Goldens mit Sparziel-Bezug neu erzeugen und ansehen.
- Empfehlung für K3: einen Fall einschließen, in dem das Ziel übersprungen wird (z. B. Münze bringt den Stand von 14,90 € auf 15,10 €), damit die erneute Feier nicht von einem exakten Treffer abhängt.

### 8. Prüfbarkeit

- K1 [test]: GameState 1140/500, `sparzielGefeiert()` → `sparzielCent == 1500`; Bank pumpen → „11,40 € / 15,00 €“. Prüfbar.
- K2 [test]: speichern, neu laden → weiterhin 1500. Prüfbar über die bestehende Speicherroutine.
- K3 [test]: Stand aufs neue Ziel bringen → Feier erscheint, danach Ziel erneut über dem Stand. Prüfbar.
- K4 [schritt:flutter test test/abnahme]: Befehl steht in der Liste. Prüfbar.
- K5 [schritt:flutter analyze, schritt:flutter test --exclude-tags langsam]: in der Liste. Prüfbar.
- K6 [test]: Spielstand 1140/500 mit `sparzielUngefeiert == false` anlegen, laden → Ziel 1500, Bank „11,40 € / 15,00 €“, auch nach erneutem Laden. Prüfbar.
- K7 [test]: Spielstand 1140/500 mit `sparzielUngefeiert == true` laden → Ziel 500, Feier erscheint, nach der Feier 1500. Prüfbar.
- K8 [test]: Zustand 1140/500 mit offener Feier → Sparziel-Zeile „5,00 € / 5,00 €“. Prüfbar.
- K9 [schritt:flutter test --exclude-tags langsam, schritt:flutter test --tags langsam]: in der Liste. Prüfbar.
- K10 [manuell]: Goldens ansehen – nur von Hand prüfbar, korrekt als manuell markiert; die Bilder liegen nach dem Erzeugen vor, kein Gerät nötig.

Alle Kriterien haben eine passende Prüfart und sind mit diesem Entwurf prüfbar; keine Rückfrage an die Spezifikation nötig.

### 9. Zuordnung zu den Arbeitspaketen

- AP1 (K1–K5, keine Abhängigkeit): legt den roten Abnahmetest in `test/abnahme/` an (Feier → höheres Ziel → erneutes Feiern), ändert `game_state.dart` (Konstante, Anhebung in `sparzielGefeiert()`, Speichern).
- AP2 (K6, K7; braucht AP1): ändert `game_state.dart` (Anhebung beim Laden inkl. Speichern), erweitert den Abnahmetest um beide Ladefälle.
- AP3 (K8–K10; braucht AP1): ändert `bank.dart` (Klemme des linken Betrags), erweitert den Abnahmetest um die Anzeige, erzeugt betroffene Goldens in `test/ui` und `test/langsam` neu.

Schnitt und Reihenfolge wie in der Spezifikation.

### 10. Risiken

- Bestehende Tests und Goldens schreiben das alte Verhalten fest („11,40 € / 5,00 €“) – müssen gefunden und präzise angepasst, nie abgeschwächt werden.
- Hängt die Feier-Auslösung im Bestand an einem exakten Treffer (== statt ≥), feiert ein übersprungenes neues Ziel nicht – durch den K3-Test mit Übersprungfall absichern. Dass die Feier heute bei 11,40 € trotz Ziel 5,00 € kam, spricht für ≥.
- Bei ausstehender Feier und Stand über dem Ziel bleibt die Anzeige so lange geklemmt („5,00 € / 5,00 €“), bis die Feier lief – gewollt (K7), aber ungewohnt, falls die Feier nicht automatisch erscheint; bestehende Auslöse-Logik im K7-Test mitprüfen.
- Formatierungsfehler, falls die Klemme auf Strings statt Cent gerechnet würde – daher die Entwurfsregel in Abschnitt 5.
