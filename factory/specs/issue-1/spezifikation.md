**Ziel**
Im Handy-Querformat (891×411 dp) verdeckt der Startknopf „Los geht's!“ die Begrüßung, weil die Rakete fest 180 hoch ist und der Bildschirm kein Kompaktlayout kennt. Der Startbildschirm bekommt im Zweig ohne Charaktererstellung ein Kompaktlayout über `SpielGeruest.istKompakt(context)`, das Begrüßung, Rakete und Knopf getrennt und vollständig im Bild hält — auf Tablets bleibt alles wie bisher.

**Umfang**
- `lib/ui/screens/start_screen.dart`, nur der Zweig ohne Charaktererstellung: Kompaktzweig einführen, Column aus Rakete und Begrüßung in `FittedBox(fit: BoxFit.scaleDown)` mit `mainAxisSize: MainAxisSize.min`.
- Neuer Layout-Test in `test/abnahme/`.
- Goldens nur dort neu erzeugen, wo sie das alte (überlappende) Verhalten festschreiben.

**Nicht im Umfang**
- Der Zweig mit Charaktererstellung.
- Änderungen an `Rakete`-Widget, `SpielGeruest` oder anderen Screens.
- Neue Pakete, Material-Icons, Zeichnungen im Code.

**Anforderungen**
1. Vorher `factory/KONVENTIONEN.md` lesen. Geändert werden ausschließlich: `lib/ui/screens/start_screen.dart` (nur Zweig ohne Charaktererstellung), der neue Test in `test/abnahme/` sowie Golden-Dateien, die das alte Verhalten festschreiben. Keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, Werte nur aus `lib/ui/theme.dart`.
2. Im Zweig ohne Charaktererstellung wird `final kompakt = SpielGeruest.istKompakt(context);` eingeführt.
3. Die Column aus Rakete und Begrüßungstext wird in `FittedBox(fit: BoxFit.scaleDown)` gelegt und mit `mainAxisSize: MainAxisSize.min` versehen. Der Startknopf bleibt außerhalb der FittedBox.
4. Im Kompaktzweig: `Rakete(size: 180)` wird 96, der Abstand `AppSpacing.s24` wird `AppSpacing.s8`, die kleine Kopf-Rakete 74 wird 48.
5. Im Tablet-Zweig (nicht kompakt) bleibt das Layout unverändert: Rakete 180, Abstand `AppSpacing.s24`, Kopf-Rakete 74.
6. Reihenfolge der Umsetzung: 1. Layout-Test in `test/abnahme/` schreiben, der mit dem heutigen Code fehlschlägt. 2. Änderung umsetzen. 3. `flutter analyze` und `flutter test` ausführen. 4. Betroffene Goldens mit `flutter test --update-goldens test/ui` bzw. `test/langsam` neu erzeugen und ansehen.
7. Bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben; nie abschwächen.
8. **Aufbau des Layout-Tests** (Datei z. B. `test/abnahme/start_screen_kompakt_test.dart`):
   - `tester.view.physicalSize = const Size(891, 411)` und `tester.view.devicePixelRatio = 1.0` (damit 891×411 dp), mit `addTearDown` zum Zurücksetzen.
   - Schriften der App per `FontLoader` laden (wie in der Stack-Anleitung), damit der Begrüßungstext realistisch misst.
   - Startbildschirm im Zweig ohne Charaktererstellung pumpen (über den im Projekt üblichen Test-Wrapper); kein zusätzliches Padding — die 24/24 kommen aus dem Screen selbst.
   - Rechtecke ermitteln: Knopf über `tester.getRect(find.byKey(const Key('start_button')))`, Begrüßungstext über `find.textContaining('Schön, dass du')`, große Rakete über `find.byType(Rakete)` (bei mehreren Treffern das Exemplar mit der größten Fläche, nicht die kleine Kopf-Rakete).
   - Asserts: paarweise `overlaps == false` für (Begrüßung, Knopf), (Rakete, Knopf), (Begrüßung, Rakete); alle Rechtecke vollständig innerhalb von `Rect.fromLTWH(0, 0, 891, 411)`; `tester.takeException()` ist null (kein Layout-Overflow).

**Akzeptanzkriterien**
1. Bei 891×411 dp (Padding 24/24) überlappen sich Begrüßung, Rakete und Startknopf nicht und liegen vollständig im Bild. [test]
2. Auf Tablets (1280×800) bleibt das Startbild unverändert; die bestehenden Tablet-Goldens bestehen ohne Neu-Erzeugung. [schritt:flutter test --exclude-tags langsam, schritt:flutter test --tags langsam]
3. Der neue Layout-Test in `test/abnahme/` schlägt fehl, wenn die Kompakt-Änderung in `start_screen.dart` fehlt, und besteht mit ihr. [test]
4. `flutter analyze` läuft ohne Befunde. [schritt:flutter analyze]
5. Die Testsuite `flutter test --exclude-tags langsam` läuft grün, inklusive der Abnahmetests in `test/abnahme/`. [schritt:flutter test --exclude-tags langsam]

**Annahmen**
- Der Startknopf trägt bereits den Key `start_button` (das Issue nennt ihn so); fehlt er, wird er in `start_screen.dart` ergänzt — das ist die einzige zusätzliche Änderung in dieser Datei.
- `AppSpacing.s8` existiert in `lib/ui/theme.dart`; fehlt die Konstante, darf sie als einzige Ergänzung in `theme.dart` hinzugefügt werden, da das Issue den Wert 8 ausdrücklich verlangt.
- Die Raketen-Größen 96 und 48 sind Parameter des `Rakete`-Widgets; „Werte nur aus theme.dart“ betrifft Abstände und Farben, für die Raketen-Größen gibt es dort keine Konstante.
- Der Begrüßungstext im Zweig ohne Charaktererstellung beginnt in allen Varianten mit „Schön, dass du“; sonst passt der Finder auf den tatsächlich gerenderten Text.
- Kompakt-Goldens, die das alte überlappende Bild zeigen, dürfen neu erzeugt werden; Tablet-Goldens nicht.

**Offene Punkte** (blockieren nicht)
- Der Zweig mit Charaktererstellung hat vermutlich dasselbe Problem im Handy-Querformat; das Issue nennt ausdrücklich nur den anderen Zweig.
- Very kleine Höhen unter 411 dp sind nicht separat spezifiziert; die FittedBox skaliert dort weiter herunter.

**Arbeitspakete**
- **AP1 – Startbildschirm kompakt: Begrüßung, Rakete und Knopf ohne Überlappung**
  - Ziel: Im Handy-Querformat (891×411 dp) zeigt der Startbildschirm Begrüßung, Rakete und Startknopf getrennt und vollständig im Bild, auf Tablets bleibt alles wie bisher.
  - Kriterien: 1, 2, 3, 4, 5
  - Braucht: keine
