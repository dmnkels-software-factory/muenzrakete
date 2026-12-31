## Entwurf AP1 — Münze statt Sparschwein in `belohnung_geld`

**1. Architektur**
Reiner Darstellungstausch in der UI-Schicht, keine Architekturänderung. `reward.dart` rendert im Eintrag `belohnung_geld` künftig genau das Münz-Bild, das `CoinChip` im HUD für `hud_geld` rendert; Modell und Buchungslogik bleiben unangetastet. Welcher Fall greift, klärt die Vorab-Prüfung der Buchungsstelle von `centGewinn` (Anforderung 1): Taschengeld → Münze; Sparschwein → `Symbol.sparschwein` bleibt.

*Entwurfsentscheidung — Herkunft der Münze:* Sie wird nicht neu gebaut, sondern aus der `CoinChip`-Implementierung übernommen, in dieser Rangfolge: (1) vorhandener gemeinsamer Baustein (Symbol- bzw. Asset-Konstante aus `theme.dart` oder eigenes Widget) direkt verwenden; (2) ist die Bildreferenz inline und privat in `hud.dart`, wird sie in `reward.dart` identisch gespiegelt, ohne `hud.dart` zu ändern (Umfang: nur genannte Stellen). Keine Material-Icons, keine Zeichnungen im Code, kein neues Asset, keine neuen Werte.

**2. Module und Verzeichnisstruktur**
- `lib/ui/widgets/reward.dart` — einzige geänderte Produktivdatei: Symboltausch im Eintrag `belohnung_geld` (rund um Zeile 330), Größen unverändert.
- `lib/ui/widgets/hud.dart` — nur lesen: Referenz, wie `CoinChip` die Münze rendert.
- `lib/ui/theme.dart` — nur lesen: vorhandene Werte; keine Änderung.
- Buchungslogik (wo `centGewinn` gebucht wird) — nur lesen im Rahmen der Vorab-Prüfung; keine Änderung.
- `test/abnahme/` — neuer Abnahmetest (Rohtest, Schritt 1).
- `test/ui/`, `test/langsam/` — betroffene Goldens neu erzeugen und sichten (Schritt 4).

Vorarbeit: `factory/KONVENTIONEN.md` lesen (Vorgabe aus dem Issue).

**3. Datenmodell und Zustand**
Keine Änderung; `centGewinn` wird unverändert über die bestehende Stelle gebucht. `belohnung_geld` ist reine Anzeige: Das Symbol folgt dem Buchungsort, Betragstext und Layout bleiben.

Vorab-Prüfung (vor jedem Test und jeder Änderung, Ergebnis im Lauf festhalten):
1. Buchungsstelle(n) von `centGewinn` in `lib/` suchen: Welches Feld erhält den Betrag (`taschengeldCent` oder Sparschwein)?
2. Gibt es mehrere Stellen mit unterschiedlicher Zielrichtung (Gemischtfall)?
3. Kann `reward.dart` die Zielrichtung aus seinen Eingaben (Belohnungsobjekt/Parameter) erkennen?

Entscheidungsbaum:
- **Nur Taschengeld** (erwartet laut Issue und Spezifikation): Münze wie `CoinChip`, Größen 28 kompakt / 40 sonst unverändert.
- **Nur Sparschwein:** kein Tausch, `Symbol.sparschwein` bleibt. Ein Rohtest könnte dann nicht fehlschlagen — die Entwicklung meldet das Ergebnis der Vorab-Prüfung an die Spezifikation, bevor etwas geändert wird (*Entwurfsentscheidung*).
- **Gemischt:** Symbol je Buchungsort — Münze bei Taschengeld, Sparschwein bei Sparschwein. Kann `reward.dart` die Zielrichtung nicht erkennen, würde das einen neuen Parameter außerhalb von `reward.dart` erfordern (außerhalb des Umfangs): dann nicht eigenmächtig erweitern, sondern der Spezifikation melden (Offener Punkt 6).

**4. Screens und Bedienung**
Betroffen ist nur das Belohnungsfenster (Zweck: zeigt nach einer Aktion die Gewinne). Element `belohnung_geld`: Symbol neben dem Betragstext („+0,30 €“), Position und Layout unverändert. Änderung: Münze statt Sparschwein — dasselbe Bild wie in der Geld-Anzeige oben, damit das Kind die Münze aus dem HUD wiedererkennt. Größen unverändert: 28 (kompakt) / 40 (sonst); die heutigen Größen-Ausdrücke in `reward.dart` bleiben bestehen, neue Zahlenwerte entstehen nicht. Zielgruppe: Kinder ab 6 auf Tablets (Fire HD 10, Lenovo Tab M10 Plus als Minimum, Android 9+). Die Wirkung kommt aus Vertrautheit, nicht aus Neuem: keine neuen Animationen, keine neuen Bedienflächen, Ablauf und Tippen bleiben exakt wie bisher. *Entwurfsentscheidung:* Trägt das Bild heute ein Semantik-Label (z. B. „Sparschwein“), wird es im Zuge des Tauschs angepasst, damit die Vorlesefunktion nichts Falsches sagt.

**5. Gestaltung**
Stil, Farben, Typografie und Bewegung bleiben unverändert; die Münze bringt ihre Optik aus dem vorhandenen Asset bzw. den Werten in `theme.dart` mit. Sie erscheint an derselben Position und in derselben Größe wie bisher das Sparschwein — kein Layoutsprung, keine neuen Abstände, kein neuer Text, keine Material-Icons, keine Zeichnungen im Code, kein neues Asset.

**6. Leistung**
Budget auf der Minimum-Hardware (Fire HD 10, Lenovo Tab M10 Plus): 60 fps im Belohnungsfenster, Startzeit und Speicher unverändert gegenüber 0.2.0. Einhaltung: Es wird nur die Bildquelle getauscht; die Münze ist als HUD-Bild bereits geladen, keine zusätzlichen Decodes, kein neues Widget mit Layout- oder Animationsaufwand. Zusätzlicher Aufwand: praktisch null.

**7. Tests**
- **Abnahmetest (neu, Rohtest zuerst):** Belohnung mit Geldgewinn → in `belohnung_geld` erscheint dieselbe Münze wie in `hud_geld` (HUD und Belohnungsfenster gemeinsam pumpen, Widget-Typ und Bildquelle — Asset-Pfad bzw. Symbol-Wert — vergleichen), und kein `Symbol.sparschwein`; Größe 28 kompakt / 40 sonst (beide Varianten pumpen).
- **AK2-Fall:** nur wenn die Vorab-Prüfung eine Sparschwein-Buchung findet: eigener Test, dass dieser Fall weiterhin `Symbol.sparschwein` zeigt.
- **Unit-Tests:** keine neue Logik, nichts hinzuzufügen; bestehende bleiben.
- **Goldens:** `test/ui` und `test/langsam` mit `flutter test --update-goldens` neu erzeugen, sichten, nur Diffs behalten, die den Symbolwechsel zeigen; bestehende Tests nur anpassen, wo sie das alte Verhalten fest schreiben — nie abschwächen. *Entwurfsentscheidung:* Hängt ein betroffenes Golden in der schnellen Suite, es vor Schritt 3 neu erzeugen, sonst scheitert `flutter test` an veralteten Goldens.

**8. Prüfbarkeit**
- **AK1 [test]** ✓ — Widget-Test wie in 7: Bildquelle und Größe in `belohnung_geld` gegen `hud_geld`.
- **AK2 [test]** ✓ — existiert eine Sparschwein-Buchung, prüft ein eigener Test genau diesen Fall auf `Symbol.sparschwein`; existiert keine, ist das Kriterium gegenstandslos, und der AK1-Test stellt zugleich sicher, dass in `belohnung_geld` kein Sparschwein erscheint. Beide Varianten laufen unter `flutter test test/abnahme`; die Test-Rolle entscheidet nach dem festgehaltenen Ergebnis der Vorab-Prüfung.
- **AK3 [schritt:flutter analyze, schritt:flutter test --exclude-tags langsam]** ✓ — beide Befehle exakt in den Prüfwerkzeugen des Projekts; `test/abnahme` läuft mit (`in_pruefen`).
- **AK4 [schritt:flutter test --tags langsam]** ✓ — entspricht `pruefen_release`; Goldens sind vorher neu erzeugt.
- **AK5 [manuell]** ✓ — neu erzeugte Goldens aus `test/ui` und `test/langsam` ansehen: Münze statt Sparschwein im Belohnungsfenster.

**9. Zuordnung zu den Arbeitspaketen**
AP1 (einziges Paket, keine Abhängigkeiten) umfasst alles: Vorab-Prüfung der Buchungsstelle (Anforderung 1), Rohtest in `test/abnahme/` (Anforderung 4, Schritt 1), Symboltausch in `reward.dart` (Anforderung 2 bzw. 3), `flutter analyze` und `flutter test`, Neu-Erzeugung und Sichtung der Goldens in `test/ui` und `test/langsam` (AK4, AK5). Schnitt und Reihenfolge unverändert aus der Spezifikation.

**10. Risiken**
- **Gemischtfall ohne erkennbare Zielrichtung:** Umfang würde reißen → Meldung an die Spezifikation statt Erweiterung (siehe 3).
- **Golden-Churn:** `--update-goldens` schreibt alle Goldens der Verzeichnisse neu; nur beabsichtigte Diffs behalten, unbezogene zurücksetzen.
- **Duplizierte Bildreferenz:** existiert die Münz-Quelle nur inline in `hud.dart`, wird sie in `reward.dart` gespiegelt — bewusst in Kauf genommen, da `hud.dart` nicht geändert werden darf.
- **Nur-Sparschwein-Fall:** widerspräche der Issue-Beobachtung; Abbruch mit Meldung statt erzwungenem Rohtest (siehe 3).
- **Weitere falsche Symbole außerhalb `belohnung_geld`:** außerhalb des Umfangs; wenn gesehen, im Lauf melden, nicht mitfixen.
