# Phone-Quer-Maßtabellen (UI-Überholung 2, Teil 3)

Ergänzung zu den Quer-Entwürfen in diesem Ordner (`05_spiel_zuordnen_quer.png`,
`06_spiel_sortieren_quer.png`, `11_belohnung_quer.png`) für echte
Phone-Quer-Höhen (390–430 dp) mit Safe-Area-Insets. Die bestehenden
Quer-Entwürfe bleiben Stilvorlage (Farben, Schriften, Grafiken unverändert);
es entstehen keine neuen Bilddateien.

## Prüfgrößen und Safe-Area-Insets

| Größe (dp) | Safe-Area-Insets (L/R / O / U) | Nutzbare Fläche (dp) | Modus (Breakpoint `< 480 dp` Höhe) |
| --- | --- | --- | --- |
| 844×390 | 47 / 24 / 34 | 750×332 | Kompakt (Phone-Quer) |
| 736×414 | 47 / 24 / 34 | 642×356 | Kompakt (Phone-Quer) |
| 926×428 | 47 / 24 / 34 | 832×370 | Kompakt (Phone-Quer) |
| 1280×800 | wie #27 (0 / 32 / 48) | 1280×720 (bzw. 1280×800) | Tablet (unverändert) |
| 1920×1200 | wie #27 (0 / 32 / 48) | 1920×1120 (bzw. 1920×1200) | Tablet (unverändert) |
| 800×1280 | wie #27 (0 / 32 / 48) | 800×1200 (bzw. 800×1280) | Tablet-Hoch (unverändert) |
| 1200×1920 | wie #27 (0 / 32 / 48) | 1200×1840 (bzw. 1200×1920) | Tablet-Hoch (unverändert) |

## „Münzen sortieren“ quer (`SpielGeruest`, `lib/ui/widgets/spiel_geruest.dart`)

Struktur im kompakten Modus (`verfuegbareHoehe < 480 dp`):
`SafeArea → Padding(12, 4, 12, 4) → Column[spiel-kopf, 8 dp, Expanded(spiel_feld), 8 dp, fusszeile (64 dp)]`.
Kein fixiertes Overlay, kein Scrollable; das Kisten-Raster endet strukturell
oberhalb der Fußzeile.

| Größe (dp) | Nutzbar nach Insets | Kopfzeile (`spiel-kopf`) | Fußzeile (`companion_flaeche`) | Spielbereich (`spiel_feld`) | Münzen (`muenze-*`) / Kisten (`kiste-*`) |
| --- | --- | --- | --- | --- | --- |
| 844×390 | 750×332 | ≥ 56 (zweizeilig: Titel 22 sp, Aufgabe 15 sp) | 64 | 726×188 | 64 dp / 4 × (144×104 dp), 12 dp Abstand |
| 736×414 | 642×356 | ≥ 56 (bei 2-zeiligem Aufgabentext bis 65) | 64 | 618×203–212 | 64 dp / 4 × (144×104 dp), 12 dp Abstand |
| 926×428 | 832×370 | ≥ 56 | 64 | 808×226 | 64 dp / 4 × (144×104 dp), 12 dp Abstand |
| 1280×800 / 1920×1200 | wie bisher | unverändert (+ Aufgabentext) | unverändert (Seitenpalte 320 dp) | unverändert | 84 dp / 144×128 dp |

### Slot-Details (Phone-Quer)

- **Kopfzeile (`spiel-kopf`):** Zurück-Knopf (`spiel_zurueck_button`, 56×56 dp),
  daneben zweizeilig: Zeile 1 Titel (`AppText.kopfTitelKompakt`, 22 sp fett,
  eine Zeile), Zeile 2 vollständiger Aufgabentext (`aufgabentext`,
  `AppText.aufgabe`, 15 sp, `maxLines: 2`, `TextOverflow.visible`, kein „…“).
- **Spielbereich (`spiel_feld`):** Münz-Reihe oben (Münzdurchmesser
  `clamp(48…64)` dp per `berechneSortierenMasse`), 12 dp Abstand, Kisten-Raster
  (`kisten-raster`) unten: bis vier Kisten in einer Reihe mit 12 dp Abstand,
  Höhe 104 dp (Fallback 96 dp bei noch kleinerer Höhe), Phase-2-Fächer ab 96 dp
  aufsteigend innerhalb der verfügbaren Höhe.
- **Fußzeile (64 dp):** Feste Zeile von links nach rechts:
  1. Fortschritts-Chip (`fortschritts-chip`, 40 dp hoch),
  2. 12 dp Abstand,
  3. Rakete (`maskottchen`, 56×64 dp mit `BoxFit.contain`),
  4. 8 dp Abstand,
  5. Hinweis-Leiste (`hinweis-leiste` / `companion_sprechblase`, `Expanded`,
     48–64 dp hoch, vertikal mittig, `AppText.hinweisLeiste` 16 sp, bis 2 Zeilen).

## Ergebnis-Dialog „Geschafft!“ (`BelohnungsOverlay`, `lib/ui/widgets/reward.dart`)

Struktur: `Positioned.fill(key: 'belohnung')` mit Konfetti und Scrim
(`AppColors.scrim`), darin `SafeArea → LayoutBuilder → Padding(8) → Center` –
kein `Scrollable`. Die reine Funktion `waehleDialogVariante(verfuegbareHoehe)`
wählt an der Schwelle `520 dp` (`ergebnisDialogKompaktSchwelle`):

| Größe (dp) | Nutzbar nach Insets | Variante (`< 520 dp`) | Dialog-Maße (`ergebnis-dialog`) | Lage der Rakete (`dialog-rakete`) |
| --- | --- | --- | --- | --- |
| 844×390 | 750×332 (innen 734×316) | `kompakt` | max. 560×≈235 dp, zentriert | links auf der Karte (108×144, `FittedBox`) |
| 736×414 | 642×356 (innen 626×340) | `kompakt` | max. 560×≈235 dp, zentriert | links auf der Karte (108×144, `FittedBox`) |
| 926×428 | 832×370 (innen 816×354) | `kompakt` | max. 560×≈235 dp, zentriert | links auf der Karte (108×144, `FittedBox`) |
| 1280×800 / 1920×1200 | 1280×720 / 1920×1120 | `aufrecht` | wie bisher (innerhalb Safe Area) | 12 dp über der `DialogKarte` (im `ergebnis-dialog`) |
| 800×1280 / 1200×1920 | 800×1200 / 1200×1840 | `aufrecht` | wie bisher (innerhalb Safe Area) | 12 dp über der `DialogKarte` (im `ergebnis-dialog`) |

### Slot-Details (`kompakt`, Phone-Quer)

- **Dialog-Karte (`ergebnis-dialog` / `belohnung_karte`):** deckende
  `DialogKarte` (Radius 24, Padding 16, max. 560 dp breit), zentriert in
  `SafeArea` + 8 dp Außenrand (obere Kante ≥ `insets.top + 8`, untere Kante ≤
  `hoehe - insets.bottom - 8`).
- **Linke Spalte (`dialog-rakete` / `belohnung_kosmo`):** statische Rakete
  (`assets/images/kosmo.png`) im Slot `108×144 dp` (`FittedBox.contain`),
  vollständig auf der Karte, 16 dp Abstand zur rechten Spalte.
- **Rechte Spalte (`Expanded`):**
  1. Titel (`belohnung_titel`, `AppText.dialogTitelKompakt` 24 sp fett; bei
     Sparabenteuer optionales Abzeichen 32×32 dp links daneben),
  2. 8 dp Abstand, Sterne-Chip (3× `belohnung_stern_0..2` à 48 dp),
  3. 8 dp Abstand, XP-/Geld-Chips (`belohnung_xp`, `belohnung_geld`, Icons
     28 dp, `AppText.karte` 20 sp fett, 12 dp Abstand),
  4. 12 dp Abstand, Knopf-Reihe (`dialog-nochmal` / `belohnung_nochmal_button`
     outlined und `dialog-weiter` / `belohnung_weiter_button` gefüllt, je
     `Expanded`, 56 dp hoch, 12 dp Abstand).

## Übrige Screens mit Kosmo-Leiste im Phone-Querformat (AP3)

Per Codesuche über alle Screens unter `lib/ui/screens/` wurden die übrigen
Screens mit Kosmo-Leiste / Overlay-Muster ermittelt und vollständig auf
`SpielGeruest` (`< 480 dp` Höhe → `Column[spiel-kopf (≥ 56 dp), 8 dp,
Expanded(spiel_feld), 8 dp, SpielGeruestFusszeile (64 dp)]`, kein `Scrollable`)
umgestellt; auf den vier Tablet-Größen (≥ 480 dp Höhe) bleiben alle Layouts
und Tablet-Goldens unverändert:

| Screen | Datei | Kopfzeile (≥ 56 dp) | Spiel-/Inhaltsbereich (618–808 × 188–226 dp) | Fußzeile (64 dp) |
| --- | --- | --- | --- | --- |
| Minispiel „Einkaufen“ | `einkaufsladen_bezahlen.dart` | Zurück (56 dp) + Titel | Phase 1: 3 kompakte Warenkarten (68-dp-Bild, ≥ 96×96 dp); Phase 2: horizontale Ware + 56-dp-Münzen links, 240-dp-Kasse rechts; Phase 3: Schublade (52-dp-Münzen) links, 240-dp-Ablage rechts | Fortschritts-Chip (40 dp) + Rakete + Hinweis-Leiste |
| Minispiel „Sparabenteuer“ | `sparabenteuer_werfen.dart` | Zurück (56 dp) + Titel | Links: 52-dp-Münzen über kompakter Sparziel-Karte; rechts: Sparschwein-Karte (`SparschweinZiel(152)`, ≥ 96×96 dp) | Fortschritts-Chip (40 dp) + Rakete + Hinweis-Leiste (bis 3 Zeilen à 16 sp / 1,15) |
| Orte Geldstadt & Einkaufsladen (`OrtRahmen`) | `ort_rahmen.dart` | Zurück (56 dp) + Ortsname | `Row`: Szene (`FittedBox.scaleDown`) links, `MinigameKarte` (96 dp hoch) rechts | Rakete + Hinweis-Leiste |
| Ort Bank (`BankRahmen`) | `bank.dart` | Zurück (56 dp) + „Bank“ + kompakte `MinigameKarte` (56 dp) | `Row`: links kompakte Sparziel-Anzeige über Geldsack (48–52-dp-Münzen, kein Verkleinern unter 48 dp); rechts Sparschwein-Karte (`SparschweinZiel(164)`) | Rakete + Hinweis-Leiste |
| Spielwelt (`WorldScreen`) | `world_screen.dart` | Zurück (48 dp) + kompakte `HudBar` + Charakter-Mini + Garderobe + Kosmo-Knopf | `Row` ohne Scrollable: Planeten-Leiste (76 dp) links, 3 Ortskacheln in einer Reihe (bei > 3 Orten 2 Zeilen) rechts; Fortschritts-Badge auf Kachel unten links | Rakete + Hinweis-Leiste |
| Garderobe (`AnkleideScreen`) | `ankleide_screen.dart` | Zurück (56 dp) + „Deine Garderobe“ | `Row` (Flex 2:5) ohne Scrollable: Figur-Vorschau links, alle 4 Kopf-Kacheln in einer Reihe rechts (≥ 100×132 dp) | Rakete + Hinweis-Leiste |


