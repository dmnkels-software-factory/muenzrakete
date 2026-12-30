**[Spezifikation]** Spezifikation erstellt, keine Abweichung vom Stack. Eine Präzisierung gegenüber dem Intake: Die Bedingung beim Laden ist wörtlich `sparzielUngefeiert == false` (bereits gefeiert), siehe Annahme 1.

**1. Ziel**
Nach der Feier zum erreichten Sparziel bleibt das Ziel heute für immer gleich; die Bank zeigt dauerhaft „11,40 € / 5,00 €“. Künftig steigt das Ziel nach jeder Feier in Schritten von 5 € über den Stand, die Anzeige zeigt nie mehr als das Ziel, und bestehende Spielstände über dem Ziel werden beim Laden sauber angehoben.

**2. Umfang**
- `lib/core/state/game_state.dart`: Konstante `_sparzielSchrittCent`, Anhebung in `sparzielGefeiert()`, Anhebung beim Laden.
- `bank.dart`: linker Betrag der Sparziel-Zeile.
- Neuer Abnahmetest in `test/abnahme/`; betroffene Goldens in `test/ui` und `test/langsam`; bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben.

**Nicht im Umfang**
- Änderungen an der SparzielFeier selbst (Ablauf, Texte, Aussehen), insbesondere ein Hinweis auf das neue Ziel innerhalb der Feier.
- Andere Anzeigen oder Bildschirme, neue Pakete, Material-Icons, Zeichnungen im Code, UI-Werte außerhalb von `lib/ui/theme.dart`.
- Build, Signierung, Fehlerberichte.

**3. Anforderungen**
1. In `lib/core/state/game_state.dart` wird die Konstante `_sparzielSchrittCent = 500` eingeführt.
2. `sparzielGefeiert()` hebt nach der Feier das Ziel an: `while (sparzielCent <= sparschweinCent) sparzielCent += _sparzielSchrittCent;` und speichert danach. Das Ziel liegt damit immer über dem Stand.
3. Beim Laden: Ist `sparschweinCent >= sparzielCent` und `sparzielUngefeiert == false` (bereits gefeiert), wird das Ziel mit derselben Schleife angehoben und gespeichert. Bei `sparzielUngefeiert == true` (Feier steht aus) bleibt das Ziel unverändert, damit die Feier erhalten bleibt.
4. In `bank.dart` zeigt die Sparziel-Zeile links `min(gespart, ziel)`, solange die Feier offen ist (`sparzielUngefeiert == true`). Rechter Betrag und Balken bleiben unverändert.
5. Geändert werden nur die genannten Stellen: `game_state.dart`, `bank.dart`, der neue Test in `test/abnahme/`, betroffene Goldens in `test/ui` und `test/langsam` sowie bestehende Tests, die das alte Verhalten festschreiben. Keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, UI-Werte nur aus `lib/ui/theme.dart`. Vorher `factory/KONVENTIONEN.md` lesen.
6. Reihenfolge je Paket: roter Abnahmetest in `test/abnahme/` → Änderung → `flutter analyze` und `flutter test` → betroffene Goldens in `test/ui` und `test/langsam` mit `flutter test --update-goldens` neu erzeugen und ansehen. Bestehende Tests nie abschwächen.
7. Testwerte aus dem Issue: 1140 Cent bei Ziel 500 ergeben nach dem Laden Ziel 1500; nach der Feier ist das Ziel höher als der Stand; das nächste Erreichen feiert wieder.

**4. Akzeptanzkriterien**
K1–K3 und K6–K8 setzen die vier Kriterien des Issues um; K1–K10 die sechs des Intakes, wobei K6 den Intake-Wortlaut präzisiert (Annahme 1).
- K1: Nach der Feier ist das Sparziel höher als der Stand, angehoben in 500-Cent-Schritten: Aus 11,40 € bei 5,00 € Ziel wird 15,00 €; die Bank zeigt „11,40 € / 15,00 €“. [test]
- K2: Das angehobene Ziel ist gespeichert: Nach einem Neuladen ist es weiterhin 15,00 €. [test]
- K3: Wird das neue Ziel erreicht, erscheint die Feier wieder; danach liegt das Ziel erneut über dem Stand. [test]
- K4: Ein Abnahmetest in `test/abnahme/` deckt den Ablauf „Feier → höheres Ziel → erneutes Erreichen feiert“ ab; `flutter test test/abnahme` läuft grün. [schritt:flutter test test/abnahme]
- K5: `flutter analyze` ist ohne Befunde, `flutter test --exclude-tags langsam` läuft grün. [schritt:flutter analyze, schritt:flutter test --exclude-tags langsam]
- K6: Ein Spielstand mit 11,40 €, Ziel 5,00 € und bereits gefeiertem Ziel (`sparzielUngefeiert == false`) hat nach dem Laden Ziel 15,00 €; die Bank zeigt „11,40 € / 15,00 €“, auch nach erneutem Laden. [test]
- K7: Ein Spielstand mit 11,40 €, Ziel 5,00 € und noch ungefeiertem Ziel (`sparzielUngefeiert == true`) wird beim Laden nicht angehoben: Ziel bleibt 5,00 €, die Feier erscheint wie gewohnt, danach ist das Ziel 15,00 €. [test]
- K8: Ist der Stand höher als das Ziel und die Feier noch offen, zeigt die Sparziel-Zeile links höchstens das Ziel: „5,00 € / 5,00 €“ statt „11,40 € / 5,00 €“. [test]
- K9: Alle Goldens in `test/ui` und `test/langsam`, die das Sparziel oder seine Anzeige zeigen, sind mit dem neuen Verhalten neu erzeugt; `flutter test --exclude-tags langsam` und `flutter test --tags langsam` laufen grün. [schritt:flutter test --exclude-tags langsam, schritt:flutter test --tags langsam]
- K10: Die neu erzeugten Goldens sind angesehen: Sparziel-Zeile lesbar, Beträge und Balken stimmig, nichts abgeschnitten. [manuell]

**5. Annahmen**
1. Die Bedingung beim Laden ist wörtlich `sparzielUngefeiert == false` (bereits gefeiert), so wie der Owner es in Schritt 3 schreibt. Die Intake-Zusammenfassung „und ungefeiertem Ziel“ ist ein Versehen: Bei ungefeiertem Ziel muss die ausstehende Feier erhalten bleiben, und der Testfall 1140/500 → 1500 beschreibt genau den Zustand nach der ersten Feier (Ziel hängt bei 5,00 €, Feier bereits gesehen). K7 sichert den anderen Fall.
2. „Genauso anheben“ beim Laden schließt das Speichern aus Schritt 2 ein. Die Anhebung ist idempotent (die Schleife läuft nur, solange das Ziel nicht über dem Stand liegt); erneutes Laden ändert nichts mehr.
3. „Solange die Feier noch offen ist“ heißt `sparzielUngefeiert == true`. Die Klemme gilt nur in diesem Fenster; nach der Feier liegt das Ziel per Konstruktion über dem Stand.
4. Geklemmt wird nur der linke Betrag der Sparziel-Zeile; der Balken ist in diesem Zustand bereits voll und bleibt unverändert.
5. `_sparzielSchrittCent` ist Spiellogik und liegt laut Owner in `game_state.dart`; „Werte nur aus `lib/ui/theme.dart`“ meint UI-Werte.
6. Die Beispielspielstände (11,40 € / 5,00 €) stammen aus dem Issue; weitere Testwerte wählt die Entwicklung nach `factory/KONVENTIONEN.md`.

**6. Offene Punkte** (blockieren die Umsetzung nicht)
- Soll die Feier künftig das neue Ziel nennen (z. B. „Neues Ziel: 15,00 €“)? Nicht beauftragt; eigenes Issue.
- Soll der Schritt von 5 € später vom Alter oder vom Ziel abhängen? Nicht beauftragt.

**7. Arbeitspakete**

**AP1 – Nach der Feier startet ein neues, höheres Sparziel**
- Ziel: Nach der Feier liegt das Sparziel in 500-Cent-Schritten über dem Stand, ist gespeichert, und das nächste Erreichen feiert wieder.
- Kriterien: K1, K2, K3, K4, K5
- Braucht: keine

**AP2 – Alte Spielstände über dem Ziel werden beim Laden angehoben**
- Ziel: Ein bereits gefeierter Spielstand über dem Ziel bekommt beim Laden ein Ziel über dem Stand; ein ungefeiertes Ziel bleibt für die Feier erhalten.
- Kriterien: K6, K7
- Braucht: AP1

**AP3 – Bank-Anzeige zeigt nie mehr als das Ziel**
- Ziel: Solange die Feier offen ist, zeigt die Sparziel-Zeile links höchstens das Ziel; die Goldens zeigen das neue Verhalten.
- Kriterien: K8, K9, K10
- Braucht: AP1
