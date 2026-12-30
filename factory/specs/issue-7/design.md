Entwurf nach Spezifikation vom 30.12. — zwei Arbeitspakete, keine offene Frage, alle Kriterien prüfbar.

**1. Architektur**
Kein struktureller Eingriff: Navigation (Start → Spielwelt → Ort → Minispiel) und alle Ziele bleiben unverändert, getauscht wird nur das Symbol an bestehenden Knöpfen. Einheitliche Regel: Ziel Spielwelt oder Start ⇒ `Symbol.haus`; jedes andere Ziel ⇒ `Symbol.pfeilLinks`.
Entwurfsentscheidung: Die Regel wird direkt an den Aufrufstellen der bestehenden Knöpfe angewandt (Symbol-Argument tauschen), nicht als neue zentrale Abbildung Ziel → Symbol. Grund: Das Issue verlangt „nur die genannten Stellen ändern“; eine neue Schicht wäre ein Refactor außerhalb des Umfangs und berührt unnötig Tests und Goldens.

**2. Module und Verzeichnisstruktur**
- `lib/ui/widgets/minigame_rahmen.dart` — gemeinsamer Rahmen der Minispiele mit dem Knopf oben links. Änderung: `symbol: Symbol.pfeilLinks` statt `Symbol.haus`; Ziel (Ort) und Semantik bleiben. Die Zurück-Geste muss dieselbe Aktion auslösen wie der Knopf (ein Callback, zwei Auslöser).
- `ort_rahmen.dart`, `bank.dart`, `ankleide_screen.dart`, `world_screen.dart` — alle Knöpfe mit `Symbol.haus` gegen ihr tatsächliches Ziel prüfen und nur bei Abweichung von der Regel anpassen; die Entwicklung lokalisiert die Pfade.
- `test/abnahme/` — neuer Abnahmetest für den Minispiel-Zurück-Knopf (zuerst geschrieben, heute fehlschlagend) sowie die Prüfung der Haus-Knöpfe je Bildschirm; Name und Aufbau nach `factory/KONVENTIONEN.md`.
- `test/ui`, `test/langsam` — betroffene Goldens neu erzeugen.
Alle Knöpfe nutzen dasselbe bestehende Knopf-Widget mit `symbol:`-Parameter und die vorhandene Symbol-Zeichnung; es kommt nichts Neues hinzu.

**3. Datenmodell und Zustand**
Zentraler Typ ist der vorhandene Enum `Symbol` (u. a. `Symbol.haus`, `Symbol.pfeilLinks`) mit seiner Zeichnung; alle Werte kommen aus `lib/ui/theme.dart`. Es gibt keinen neuen Typ und keinen neuen Zustand: Der App-Zustand (aktueller Bildschirm, Navigation) bleibt unverändert, der Minispiel-Knopf navigiert weiter zum Ort, und die Zurück-Geste läuft auf dieselbe Aktion.

**4. Screens und Bedienung**
Zielgruppe Kinder (ab 6), Zielgeräte Tablets ab Fire HD 10 / Lenovo Tab M10 Plus — gewohnte Trefferflächen und wiedererkennbare Positionen sind entscheidend; an beidem ändert sich nichts.
- **Minispiel:** Der Knopf oben links zeigt den linken Pfeil. Tippen führt zum Ort (wie bisher), die System-Zurück-Geste ebenfalls. Größe, Position und Trefferfläche bleiben unverändert (Werte aus `theme.dart`) — nur die Glyphe tauscht, damit Kinder die Position wiederfinden.
- **Ort-Rahmen, Bank, Ankleide, Spielwelt:** Leitregel je Knopf:

| Ziel des Knopfs | Symbol |
| --- | --- |
| Spielwelt oder Start | `Symbol.haus` |
| alles andere (ein Schritt zurück, z. B. Bank → Ort) | `Symbol.pfeilLinks` |

Die Entwicklung liest die tatsächlichen Ziele aus dem Code. Unverändert bleibt jeder Knopf, dessen Ziel schon Spielwelt/Start ist (z. B. Ort → Spielwelt); geändert werden nur echte Abweichungen. Ein Knopf auf der Spielwelt, der bereits zur Spielwelt führt, bleibt unverändert (offener Punkt der Spezifikation). Rückmeldung und Animation des Knopfs bleiben wie vorhanden.

**5. Gestaltung**
Keine neuen Werte: kein neues Icon, keine Farben, keine Typografie, keine Animation. Der linke Pfeil existiert bereits als `Symbol.pfeilLinks` und wird mit derselben Zeichnung, Strichstärke und Größe aus `lib/ui/theme.dart` gerendert wie alle übrigen Symbole; er muss dieselbe Box füllen wie das Haus, damit der Knopf identisch wirkt. Keine Material-Icons, keine Zeichnungen im Code.

**6. Leistung**
Kein Einfluss auf Bildrate, Startzeit oder Speicher: Es wird nur ein konstanter Parameter an bestehenden Knöpfen getauscht — keine neuen Assets, Widgets oder Painter. Die Budgets auf der Minimum-Hardware (Fire HD 10, Lenovo Tab M10 Plus) gelten unverändert und werden eingehalten, weil sich an den Rendering-Pfaden nichts ändert. Goldens werden nur für tatsächlich geänderte Bilder neu erzeugt.

**7. Tests**
- Unit-Tests: keine neuen, bestehende bleiben grün (keine Logikänderung).
- Widget-/Abnahmetests in `test/abnahme/`:
  - Neu, zuerst schreiben (heute fehlschlagend): Minispiel öffnen → Knopf zeigt `Symbol.pfeilLinks`, nicht `Symbol.haus` → Tippen → Ort sichtbar.
  - Zurück-Geste: dieselbe Tour, Geste per `tester.binding.handlePopRoute()` auslösen → ebenfalls Ort.
  - Kriterium 4: je Bildschirm (Ort-Rahmen, Bank, Ankleide, Spielwelt) alle Knöpfe mit `Symbol.haus` prüfen: Ziel ist Spielwelt/Start; Knöpfe für einen Schritt zurück zeigen `Symbol.pfeilLinks`.
- Goldens: betroffene Goldens in `test/ui` und `test/langsam` mit `flutter test --update-goldens` neu erzeugen und ansehen — es dürfen sich nur Symbol-Pixel ändern, keine Layout-Verschiebungen. Bestehende Tests nur anpassen, wo sie das alte Verhalten festgeschrieben haben (z. B. Erwartung „Haus im Minispiel“); nie abschwächen.

**8. Prüfbarkeit**

| Kriterium | Prüfart | Prübar? |
| --- | --- | --- |
| 1 Pfeil im Minispiel, Tippen → Ort | test | Ja — Symbol und Navigation im Widget-Test prüfbar. |
| 2 Zurück-Geste → Ort | test | Ja — Geste per handlePopRoute() auslösbar. |
| 3 Abnahmetest in test/abnahme, grün | schritt:flutter test test/abnahme | Ja — exakter Befehl aus der Werkzeugliste. |
| 4 Haus nur bei Ziel Spielwelt/Start | test | Ja — je Bildschirm Knöpfe und Ziele prüfbar. |
| 5 flutter analyze ohne Befunde | schritt:flutter analyze | Ja. |
| 6 flutter test --exclude-tags langsam | schritt:flutter test --exclude-tags langsam | Ja. |
| 7 Goldens neu erzeugt und grün | schritt:flutter test --tags langsam | Ja — nach Neu-Erzeugung grün; das Ansehen ist Teil des Arbeitsablaufs (AP2). |

Alle Kriterien sind mit ihrer Prüfart in diesem Entwurf prüfbar; keine Rückfrage an die Spezifikation nötig. Sofern einzelne Goldens in `test/ui` nicht mit `langsam` getaggt sind, deckt sie der Befehl aus Kriterium 6 ab — die Factory führt beide aus.

**9. Zuordnung zu den Arbeitspaketen**
- **AP1 (zuerst):** legt den neuen Abnahmetest in `test/abnahme/` an (heute fehlschlagend) und ändert `lib/ui/widgets/minigame_rahmen.dart`: Symbol `pfeilLinks`, Ziel unverändert, Zurück-Geste führt wie der Knopf zum Ort. Deckt Kriterien 1–3.
- **AP2 (danach):** ändert `ort_rahmen.dart`, `bank.dart`, `ankleide_screen.dart`, `world_screen.dart` nach der Tabelle in Abschnitt 4, passt bestehende Tests an, wo sie das alte Verhalten festschreiben, und erzeugt alle betroffenen Goldens (auch die aus AP1) in `test/ui` und `test/langsam` neu und sieht sie an. Deckt Kriterien 4–7.

Schnitt und Reihenfolge unverändert aus der Spezifikation übernommen.

**10. Risiken**
- Die Zurück-Geste verlässt das Minispiel heute möglicherweise anders als der Knopf (z. B. Route-Pop woandershin oder App-Ende); dann wird sie im Minispiel-Rahmen auf dieselbe Aktion wie der Knopf geführt — von Anforderung 3 gedeckt, Änderung bleibt in `minigame_rahmen.dart`.
- Ein Knopf, dessen Ziel weder Spielwelt/Start noch ein klarer Schritt zurück ist: Entscheidung nach der Annahme der Spezifikation (Haus nur bei Welt/Start), Fall im Pull-Request nennen, nichts erfinden.
- Golden-Diffs über das Symbol hinaus deuten auf eine unerwartete Symbolgröße; dann Box/Abstand des Pfeils prüfen, statt per Golden-Update zu kaschieren.
- Bestehende Tests, die das Haus im Minispiel festschreiben, werden auf das neue Verhalten angepasst — nur diese, ohne Abschwächung.
