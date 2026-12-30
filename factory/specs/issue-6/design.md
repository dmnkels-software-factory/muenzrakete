**[Design] Entwurf zu AP1 – Tipp auf ziehbare Münze zeigt Kosmo-Hinweis**

**1. Architektur**
Der Owner hat die Lösung festgelegt („bitte genau so“): kein neues Element, kein Hand-Icon, keine Zeichnung – der bestehende Kosmo-Hinweis-Mechanismus (Sprechblase + Sprachausgabe über den vorhandenen Audio-Index) übernimmt die Hilfe. Die Tipp-Erkennung wird als optionale Schicht in `GameDragItem` ergänzt; Zieh-Erkennung und Spiellogik bleiben unangetastet. Damit gilt die Änderung für jede Münze an einer Stelle, ohne neue Pakete, Icons oder Werte außerhalb von `lib/ui/theme.dart`.

**2. Module und Verzeichnisstruktur**
- `lib/ui/widgets/game_drag_item.dart` – gemeinsamer Zieh-Container. Neuer Parameter `VoidCallback? beimAntippen` (Signatur: `GameDragItem({..., this.beimAntippen})`). Ist ein Callback gesetzt, wird das Kind in `GestureDetector(behavior: HitTestBehavior.opaque, onTap: beimAntippen)` gelegt. *Entwurfsentscheidung:* Bei `beimAntippen == null` wird nicht gewickelt – Zieh-Objekte ohne Münze behalten damit exakt ihr bisheriges Verhalten.
- `lib/ui/widgets/coin.dart` – Münze. Reicht `beimAntippen` an `GameDragItem` durch. *Entwurfsentscheidung gemäß Spezifikations-Annahme:* Fehlt der Callback, löst `Coin` ihn zum Kosmo-Hinweis mit `KosmoTexte.zieheMuenze` auf, damit auch Münz-Spiele außerhalb der Dateiliste den Hinweis bekommen.
- `lib/ui/screens/places/bank/bank.dart` – Bank-Spiel. Setzt `beimAntippen` ausdrücklich auf den Kosmo-Hinweis (Schritt 4 des Owners), auch wo der Standardwert griffe.
- `lib/ui/widgets/companion.dart` – bestehender Kosmo-Hinweis-Mechanismus (Anzeige + Sprache). Wird nur angefasst, soweit der Mechanismus den Hinweis nicht schon hergibt; `KosmoTexte.zieheMuenze` wird in der Datei ergänzt, die `KosmoTexte` definiert.
- `lib/core/services/kosmo_audio_index.g.dart` – bleibt unverändert; dient nur als Quelle für den zeichengleichen Text (generierte Datei, kein Hand-Edit, `erzeuge.py` wird nicht ausgeführt).
- Tests: `test/abnahme/` (neuer Test), `test/unit/services_test.dart` (Liste `saetze`), betroffene Goldens in `test/ui` und `test/langsam`.

Wirkkette: Tipp auf Münze → `GameDragItem.onTap` → `beimAntippen` → vorhandene Kosmo-Hinweis-Methode → Sprechblase + Audio `assets/audio/kosmo/zieheMuenze.mp3` (bereits im Index vorhanden).

**3. Datenmodell und Zustand**
Neu sind drei ergänzende Mitglieder, kein neuer Zustandstyp:
- `GameDragItem.beimAntippen` (`VoidCallback?`, Standard `null`).
- `Coin.beimAntippen` (`VoidCallback?`, Standard `null`, aufgelöst zum Kosmo-Hinweis).
- `KosmoTexte.zieheMuenze` (`static const String`), Wert exakt `Halte die Münze fest und zieh sie mit dem Finger!`, Zeichen für Zeichen aus `kosmo_audio_index.g.dart` übernommen (Umlaute und `!` eingeschlossen).

Zustand: Der Hinweiszustand lebt allein im bestehenden Kosmo-Mechanismus (companion.dart). Ein Tipp schreibt keinen Spielzustand: kein Fehlerzähler, kein Betrag, keine negative Rückmeldung (kein Fehlersound, keine Fehler-Animation). Einziger Zustandswechsler ist die vorhandene Hinweis-Methode.

**4. Screens und Bedienung**
Kein neuer Screen, kein neuer Übergang. Geändert wird nur das Verhalten bestehender Screens mit ziehbaren Münzen (Bank und alle weiteren Münz-Spiele):
- Zweck: Das Kind erkennt, dass die Münze gezogen werden muss, statt einer reaktionslosen Fläche zu begegnen.
- Elemente: Die ganze Münzfläche ist Trefffläche (`HitTestBehavior.opaque` – auch für ungenaue Kinderfinger, die neben die Grafik treffen). Bei Tipp erscheint die bestehende Kosmo-Sprechblase mit dem einen Satz; die Sprachausgabe läuft über die vorhandene Datei.
- Bedienung: Ziehen wie bisher. Tipp zeigt den Hinweis; wiederholtes Tippen verhält sich wie der bestehende Hinweis-Mechanismus es bereits vorsieht.
- Zielgruppe/Zielgeräte: Kinder (ca. 6 Jahre) auf Fire HD 10 und Lenovo Tab M10 Plus. Deshalb großer Treffbereich, kurzer gesprochener Satz in der großen Schrift der bestehenden Blase, keine zusätzliche Animation (der Owner hat die Hand-Animation ausdrücklich verworfen).

**5. Gestaltung**
Keine neuen Gestaltungswerte: Sprechblase, Farben, Typografie und Bewegung kommen unverändert aus dem bestehenden Kosmo-Hinweis und `lib/ui/theme.dart`. Keine Material-Icons, keine Zeichnungen im Code. Der Text steht genau einmal als Konstante; Screens duplizieren ihn nicht. Bewegung: ausschließlich die vorhandene Blasen-Animation des Companion, nichts darüber hinaus.

**6. Leistung**
Schwächste Zielhardware: Fire HD 10 und Lenovo Tab M10 Plus. Das Budget ändert sich nicht: kein neuer Widgetbaum pro Frame, keine Animation, kein Layoutwechsel, kein neues Asset (`zieheMuenze.mp3` ist bereits im Paket). Einziger Aufwand ist ein zusätzlicher `GestureDetector` im Hit-Test-Pfad der Münzen – vernachlässigbar. Bildrate, Startzeit und Speicher bleiben wie bisher.

**7. Tests**
- Unit (`test/unit`): `services_test.dart` – `KosmoTexte.zieheMuenze` in der Liste `saetze` (`gruppeKosmoAudio`); prüft die Zuordnung zur Audiodatei bzw. Zeichengleichheit.
- Widget-Tests: `GameDragItem` löst `beimAntippen` bei Tipp (Abheben ohne Bewegung) aus und nicht bei Ziehen; Ziehen bleibt unverändert; ohne Callback identisches Verhalten. `Coin` reicht den Callback durch bzw. liefert den Standard-Hinweis.
- Abnahme (`test/abnahme/`, neu, vor der Änderung rot): je Spiel mit ziehbaren Münzen – Tipp zeigt den Text, Betrag unverändert, kein Fehlerzustand; der Satz liegt an der Sprachausgabe an (vorhandener Test-Zugang); Ziehen verhält sich wie bisher.
- Goldens: betroffene Bilder in `test/ui` und `test/langsam` mit `flutter test --update-goldens` neu erzeugen und ansehen.

**8. Prüfbarkeit** (Kriterien 1–5 der Spezifikation)
1. Tipp → Hinweis sichtbar und gesprochen, kein Fehler, Betrag gleich – [test] ✓ (Text via `find.text`, Sprachübergabe über den vorhandenen Test-Zugang, Betrag/Fehler über den Spielzustand).
2. Ziehen wie bisher – [test] ✓ (Drag-Test je Spiel).
3. Alle Spiele mit ziehbaren Münzen, auch Bank – [test] ✓ (Test sucht alle `Coin`-/`GameDragItem`-Verwendungen; der Standardwert in `coin.dart` deckt nicht genannte Spiele ab).
4. `zieheMuenze` zeichengleich und in `saetze` aufgenommen – [schritt: flutter test test/unit] ✓.
5. analyze/test grün einschließlich neuer Goldens – [schritt: flutter analyze, flutter test --exclude-tags langsam, flutter test --tags langsam] ✓.
Kein Kriterium benötigt [manuell].

**9. Zuordnung zu den Arbeitspaketen**
AP1 – Münze antippen und Hinweis zum Ziehen bekommen: alle Module. `game_drag_item.dart` (Parameter + GestureDetector), `coin.dart` (Durchreichen + Standard-Hinweis), `bank.dart` (Callback explizit setzen), `companion.dart` bzw. die `KosmoTexte`-Datei (nur die Konstante, sonst nichts), `services_test.dart` (Liste ergänzen), neuer Abnahmetest, Goldens. Reihenfolge innerhalb AP1 wie vom Owner vorgegeben: 1. fehlschlagender Abnahmetest, 2. Änderung, 3. `flutter analyze` und `flutter test`, 4. Goldens neu erzeugen und ansehen.

**10. Risiken**
- Münz-Spiele außerhalb der Dateiliste: über den Standardwert in `coin.dart` abgedeckt. Entwicklung prüft alle `Coin`-Verwendungen; hat ein Spiel bereits eigene Tipp-Logik auf der Münze, darf der Standard sie nicht überdecken (dann dort explizit bleiben bzw. nicht ändern).
- Tipp vs. Ziehen: Ein Griff, der ohne Bewegung abgehoben wird, löst den Tipp aus – genau dann hilft der Hinweis. Die Gesture-Arena (Tap verliert bei Bewegung über den Touch-Slop) ist durch den Widget-Test abzusichern.
- Goldens können sich ändern, wo bestehende Tests bisher auf Münzen getippt haben: nur diese anpassen, nie abschwächen.
- `kosmo_audio_index.g.dart` ist generiert: nie von Hand ändern, Text nur herauskopieren, `erzeuge.py` nicht ausführen.
