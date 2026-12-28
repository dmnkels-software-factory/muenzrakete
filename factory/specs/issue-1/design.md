**Abweichung vom Profil:** Der Auftrag verlangt ein Layout für Handy-Querformat, obwohl das Profil nur Android-Tablets nennt — ich folge dem Auftrag; die Kompaktwerte greifen über `SpielGeruest.istKompakt`, Tablets bleiben unverändert.

## 1. Architektur
Reine Layoutänderung im bestehenden Screen: kein neues Modul, kein Zustand. `SpielGeruest.istKompakt(context)` (vorhanden, unverändert) entscheidet kompakt/Tablet. Zwei Mechanismen ergänzen sich: feste Kompaktwerte (Rakete 96, Abstand `AppSpacing.s8`, Kopf-Rakete 48) für 891×411 dp und die `FittedBox(fit: BoxFit.scaleDown)` als Auffangnetz für kleinere Höhen oder große Systemschrift. Der Startknopf bleibt außerhalb der FittedBox, damit seine Trefferfläche nie mitskaliert. Der Tablet-Zweig behält alle Werte, das Tablet-Bild bleibt pixelgleich.

## 2. Module und Verzeichnisstruktur
- `lib/ui/screens/start_screen.dart` — nur der Zweig ohne Charaktererstellung: `kompakt`, FittedBox um die Column aus Rakete und Begrüßung, Größen und Abstände verzweigt.
- `lib/ui/theme.dart` — nur falls `AppSpacing.s8` fehlt: `s8` ergänzen (einzige Ergänzung in dieser Datei).
- `test/abnahme/start_screen_kompakt_test.dart` — neuer Layout-Test (Abschnitt 7).
- Goldens unter `test/ui` und `test/langsam` — nur Bilder neu erzeugen, die das alte überlappende Kompaktbild zeigen; Tablet-Goldens nicht.

Keine neuen Pakete, Icons, Zeichnungen; keine weitere Datei.

## 3. Datenmodell und Zustand
Kein neuer Zustand. `final kompakt = SpielGeruest.istKompakt(context)` wird bei jedem Build aus den Fenstermaßen abgeleitet und bei Größenänderung neu berechnet; nichts wird gespeichert, kein Controller, keine Listener, keine Persistenz berührt.

## 4. Screens und Bedienung
**Startbildschirm, Zweig ohne Charaktererstellung**

| | Tablet (nicht kompakt) | Kompakt (z. B. 891×411 dp) |
|---|---|---|
| Kopf-Rakete | 74 | 48 |
| Rakete | 180 | 96 |
| Abstand Rakete–Begrüßung | `AppSpacing.s24` | `AppSpacing.s8` |
| Knopf „Los geht's!“ | unverändert | unverändert (Größe, Stil, Position) |

Aufbau (schematisch; Kinder der inneren Column wie heute):

```
Screen-Column, Padding 24/24 (wie bisher)
├─ Kopfzeile mit Kopf-Rakete (kompakt ? 48 : 74)
├─ [Flexible(fit: FlexFit.loose)]        ← nur bei unbegrenzter Höhe, siehe a)
│   └─ FittedBox(fit: BoxFit.scaleDown, alignment: siehe b)
│       └─ Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: center)
│           ├─ Rakete(size: kompakt ? 96 : 180)
│           ├─ SizedBox(height: kompakt ? AppSpacing.s8 : AppSpacing.s24)
│           └─ Begrüßungstext „Schön, dass du …“
└─ StartButton, Key('start_button')      ← außerhalb der FittedBox, unverändert
```

**Entwurfsentscheidungen zum Einbauort** (die Spezifikation legt nur FittedBox und `MainAxisSize.min` fest; vom Einbauort hängt ab, ob das Tablet-Bild gleich bleibt):

a) Die FittedBox übernimmt den Platz der heutigen Column unter demselben Elternelement. Bekommt sie dort unbegrenzte Höhe (direktes Kind einer Column ohne Expanded/Flexible), kommt sie in `Flexible(fit: FlexFit.loose)` — sonst greift `scaleDown` nie (die FittedBox wäre so hoch wie ihr Inhalt, die äußere Column liefe über). Loose hält das Tablet-Bild identisch: passt der Inhalt, ist das Flexible-Kind so groß wie sein Inhalt.
b) Liegt die Column heute in einem Expanded, bleibt es und die FittedBox kommt hinein. `alignment` bildet die bisherige `mainAxisAlignment` ab: center → `Alignment.center`, start → `Alignment.topCenter`, end → `Alignment.bottomCenter`, spaceBetween/spaceEvenly → `topCenter`; das Tablet-Golden entscheidet.
c) Innerhalb der FittedBox gelten unbegrenzte Maße: kein `width: double.infinity`, kein `Expanded`, kein `CrossAxisAlignment.stretch` in der inneren Column (Layoutfehler). Der Text nimmt seine natürliche Breite an (eine Zeile, wenn sie hineinpasst — wie bisher).
d) `clipBehavior` nicht setzen (Standard `Clip.none`). Keine Animation um die FittedBox (kein AnimatedSize/AnimatedSwitcher): beim Drehen stellt das Layout sofort um, wie bisher.

Höhenrechnung kompakt: 24 + 48 (Kopfzeile) + ~16 + 96 + 8 + ~40 (Begrüßung, eine Zeile) + ~24 + ~56 (Knopf) + 24 ≈ 336 von 411 dp — passt ohne Skalierung; die FittedBox fängt größere Systemschrift und Höhen unter 411 ab. Zielgruppe Kinder ab 6 mit Fingerbedienung: Knopf bleibt ≥ 48 dp hoch und wird nie verkleinert, Textgrößen unverändert.

## 5. Gestaltung
Keine neuen Farben, Schriften oder Abstände: alles aus `lib/ui/theme.dart` (`AppSpacing.s8`, `AppSpacing.s24`, bestehende Textstile und Knopfstil). Raketen-Größen sind Widget-Parameter (96/180, 48/74), dafür gibt es in `theme.dart` keine Konstante (Annahme der Spezifikation). Bildhierarchie bleibt: Rakete als großer freundlicher Anker, Begrüßung direkt darunter, der weiße Knopf „Los geht's!“ als einzige primäre Aktion. Keine neue Bewegung; die vorhandene Raketen-Animation läuft unverändert.

## 6. Leistung
Schwächste Hardware: Fire HD 10. Budget: 60 Hz / 16 ms pro Frame, Startzeit und Speicher unverändert. Die Änderung fügt einen Render-Knoten (`RenderFittedBox`) nur beim Layout hinzu, keine Animation, Timer, Listener oder Bilder. Im Kompaktformat wird weniger Fläche gezeichnet (96² statt 180²). Bei Skalierung 1.0 zeichnet die FittedBox nur mit verschiebender Transform ohne eigene Ebene.

## 7. Tests
Unit-Tests: keine (keine Logik).

Widget-Test `test/abnahme/start_screen_kompakt_test.dart` (neu):
- `tester.view.physicalSize = const Size(891, 411)`, `devicePixelRatio = 1.0`, `addTearDown(tester.view.reset)`; Schriften per `FontLoader` laden (App-Schriften aus `pubspec.yaml`, MaterialIcons falls der Screen sie nutzt).
- Startbildschirm ohne Charaktererstellung über den projekteigenen Test-Wrapper pumpen (MaterialApp + Theme wie üblich), kein zusätzliches Padding.
- Rechtecke: Knopf `tester.getRect(find.byKey(const Key('start_button')))`, Begrüßung `tester.getRect(find.textContaining('Schön, dass du'))` (mehrere Treffer → `.first`, RichText → `findRichText: true`), große Rakete = das `Rakete`-Exemplar mit der größten Fläche: `Rect groessteRakete(WidgetTester tester)` über `find.byType(Rakete).evaluate()`, `RenderBox.localToGlobal` und `size`.
- Asserts: paarweise `overlaps == false` für (Begrüßung, Knopf), (Rakete, Knopf), (Begrüßung, Rakete); alle drei innerhalb `Rect.fromLTWH(0, 0, 891, 411)`; `tester.takeException()` ist null. Entwurfsentscheidung zusätzlich: Höhe der großen Rakete ≤ 96 (+0,5 Toleranz), damit der Test den Kompaktzweig beweist und nicht nur die FittedBox-Wirkung.

Goldens: bestehende Tests in `test/ui` und `test/langsam` laufen unverändert; neu erzeugt werden nur Goldens mit dem alten überlappenden Kompaktbild.

## 8. Prüfbarkeit
1. [test] ✓ — `flutter test test/abnahme` misst echte Rechtecke auf dem Host ohne Gerät; Überlappung und „im Bild“ werden direkt assertiert.
2. [schritt:flutter test --exclude-tags langsam, schritt:flutter test --tags langsam] ✓ — beide Schritte führen die Golden-Tests aus; Tablet-Goldens bestehen ohne Neu-Erzeugung. „Ohne Neu-Erzeugung“ ist an den unveränderten Golden-Dateien im Diff sichtbar.
3. [test] ✓ — rot: ohne die Layoutänderung in `start_screen.dart` (Testdatei bleibt) scheitert `flutter test test/abnahme/start_screen_kompakt_test.dart` an Überlappung, Bildrand oder Overflow-Exception; grün mit der Änderung. Die Rolle Test nimmt die Layoutänderung dafür kurz zurück (siehe Hinweis).
4. [schritt:flutter analyze] ✓.
5. [schritt:flutter test --exclude-tags langsam] ✓ — schließt `test/abnahme` ein (`in_pruefen`).

## 9. Zuordnung zu den Arbeitspaketen
**AP1** deckt alles: `start_screen.dart` (Kompaktzweig, FittedBox), `theme.dart` nur falls `s8` fehlt, neuer Test in `test/abnahme/`, Neu-Erzeugung betroffener Kompakt-Goldens. Reihenfolge wie vorgegeben: Test → Änderung → `flutter analyze`/`flutter test` → Goldens neu erzeugen und ansehen.

## 10. Risiken
- FittedBox mit unbegrenzter Höhe skaliert nie, die äußere Column läuft über → Einbauort nach 4a/4b.
- Unbegrenzte Breite innerhalb der FittedBox: `stretch` oder unendliche Breite im Kind werfen einen Layoutfehler → 4c.
- Tablet-Golden weicht ab, wenn die FittedBox-Ausrichtung nicht der bisherigen Position entspricht → Ausrichtung nach 4b anpassen, nicht das Golden neu erzeugen.
- Die Schwelle von `istKompakt` liegt in `SpielGeruest` (unverändert); die Zusatzassertion „Rakete ≤ 96“ macht einen falschen Zweig sichtbar.
- Der Zweig mit Charaktererstellung hat dasselbe Problem im Handy-Querformat; laut Spezifikation außerhalb des Umfangs.
