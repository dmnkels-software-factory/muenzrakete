**1. Ziel**

Der über den Knopf oben rechts geöffnete Alters-Dialog lässt sich heute nur durch eine Alterswahl schließen; ein Kind, das den Knopf versehentlich antippt, ändert so ungewollt sein Alter. Künftig lässt sich dieser Dialog auf drei Wegen gefahrlos schließen, ohne dass sich das Alter ändert — die einmalige Pflichtabfrage ohne gespeichertes Alter bleibt bestehen, und der Knopf zeigt künftig das Alter als Zahl statt einer Rakete.

**2. Umfang**

- `lib/ui/widgets/alters_dialog.dart`: neuer Parameter `final bool abbrechbar` (Standard `false`), Hüllung in `PopScope(canPop: abbrechbar)`; bei `abbrechbar: true` ein `BackCircleButton` oben in der Karte (Symbol.pfeilLinks, Key `alter_schliessen`, Label „Schließen“), Tipp ruft `Navigator.pop`.
- `lib/ui/widgets/charakterbogen.dart`: `zeigeCharakterbogen` öffnet den Dialog mit `barrierDismissible: true` und übergibt `abbrechbar: true`.
- `world_screen.dart`: der bisherige KosmoKnopf wird durch einen runden Knopf mit gleichem Key `kosmo_knopf` ersetzt, der das Alter als Zahl zeigt (`AppText.karte`, Größe mindestens `AppTouch.min`), ohne neue Grafik.
- Neue Abnahmetests in `test/abnahme/` für alle drei Schließwege und die weiterhin bestehende Pflichtabfrage; betroffene Goldens in `test/ui` und `test/langsam` neu erzeugen und ansehen.

**Nicht im Umfang**

- `start_screen.dart` und `alters_abfrage_screen.dart` (Pflichtabfrage) bleiben unverändert.
- Keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, keine neuen Grafiken; Werte ausschließlich aus `lib/ui/theme.dart`.
- Keine weiteren Stellen der App außer den genannten Dateien.

**3. Anforderungen**

1. `AltersDialog` erhält einen Konstruktor-Parameter `final bool abbrechbar` mit Standardwert `false`.
2. Der Dialog ist in `PopScope(canPop: abbrechbar)` gehüllt; bei `abbrechbar: false` schließt weder Zurück-Geste noch Tipp daneben.
3. Bei `abbrechbar: true` zeigt die Karte oben einen `BackCircleButton` mit `Symbol.pfeilLinks`, Key `alter_schliessen` und Label „Schließen“; ein Tipp darauf ruft `Navigator.pop`.
4. `zeigeCharakterbogen` öffnet den Dialog mit `barrierDismissible: true`; der Charakterbogen übergibt `abbrechbar: true`.
5. `start_screen.dart` und `alters_abfrage_screen.dart` werden nicht geändert; die einmalige Abfrage ohne gespeichertes Alter bleibt Pflicht.
6. In `world_screen.dart` ersetzt ein runder Knopf mit Key `kosmo_knopf` den bisherigen KosmoKnopf; er zeigt das gespeicherte Alter als Zahl (`AppText.karte`, mindestens `AppTouch.min`), ohne neue Grafik.
7. Ein Tipp auf den Knopf öffnet unverändert den Charakterbogen.
8. Geändert werden nur die genannten Stellen; keine neuen Pakete, keine Material-Icons, keine Zeichnungen im Code, alle Werte aus `lib/ui/theme.dart`.
9. Neue Abnahmetests in `test/abnahme/` belegen: Schließen per Knopf, per Zurück (`handlePopRoute`) und per Tipp auf den Rand — das Alter bleibt jeweils unverändert; die Pflichtabfrage schließt auf keinem dieser Wege.
10. Bestehende Tests werden nur angepasst, wo sie das alte Verhalten festschreiben, und nicht abgeschwächt; betroffene Goldens in `test/ui` und `test/langsam` werden neu erzeugt und angesehen.

**4. Akzeptanzkriterien**

1. Wird der Dialog über den Knopf oben rechts geöffnet, lässt er sich per Schließen-Knopf (Key `alter_schliessen`, Label „Schließen“) schließen; das Alter bleibt unverändert. [test]
2. Wird der Dialog über den Knopf oben rechts geöffnet, lässt er sich per Zurück-Geste (`handlePopRoute`) schließen; das Alter bleibt unverändert. [test]
3. Wird der Dialog über den Knopf oben rechts geöffnet, lässt er sich per Tipp neben den Dialog schließen; das Alter bleibt unverändert. [test]
4. Die einmalige Abfrage ohne gespeichertes Alter bleibt Pflicht: Sie zeigt keinen Schließen-Knopf und lässt sich weder per Zurück-Geste noch per Tipp daneben schließen. [test]
5. Der Knopf oben rechts ist rund, behält den Key `kosmo_knopf` und zeigt das gespeicherte Alter als Zahl (auch zweistellig, z. B. „10“) in `AppText.karte` statt der Rakete; seine Größe ist mindestens `AppTouch.min`. [test]
6. Ein Tipp auf den Knopf oben rechts öffnet weiterhin den Charakterbogen. [test]
7. Die von der Dialog-Änderung betroffenen Goldens in `test/ui` und `test/langsam` sind neu erzeugt; die Golden-Tests laufen grün. [schritt:flutter test --tags langsam]
8. Die von der Knopf-Änderung betroffenen Goldens in `test/ui` und `test/langsam` sind neu erzeugt; die Golden-Tests laufen grün. [schritt:flutter test --tags langsam]

**5. Annahmen**

- `BackCircleButton`, `Symbol.pfeilLinks`, `AppText.karte` und `AppTouch.min` existieren bereits im Projekt bzw. in `lib/ui/theme.dart` — der Auftrag nennt sie als feste Bausteine.
- „Zurück-Geste“ wird im Abnahmetest über `handlePopRoute` ausgelöst, so wie der Auftrag es benennt.
- Das Label „Schließen“ dient zugleich als Semantik-Label des Knopfs.
- Genaue Platzierung des Schließen-Knopfs in der Karte und Farbwahl des runden Knopfs entscheidet das Design innerhalb der Werte aus `lib/ui/theme.dart` (so bereits vom Intake festgehalten).

**6. Offene Punkte** (blockieren die Umsetzung nicht)

- Schriftgröße im runden Knopf so wählen, dass auch das zweistellige Alter „10“ vollständig passt; entscheidet das Design innerhalb von `theme.dart`.
- Eine eventuelle spätere Beschriftung des Knopfs (z. B. „Alter: 6“) ist nicht Teil dieses Auftrags.

**7. Arbeitspakete** (in Reihenfolge ihrer Abhängigkeiten; nach jedem Paket ist die App lauffähig)

**AP1 – Charakterbogen-Dialog schließbar machen, Pflichtabfrage bleibt**
- Ziel: Der über den Knopf geöffnete Alters-Dialog lässt sich auf drei Wegen gefahrlos schließen, ohne das Alter zu ändern, während die Pflichtabfrage unberührt weiter besteht.
- Kriterien: 1, 2, 3, 4, 7
- Abhängigkeiten: keine

**AP2 – Knopf oben rechts zeigt Alter als Zahl**
- Ziel: Der Knopf oben rechts in der Welt zeigt das gespeicherte Alter als Zahl statt einer Rakete und öffnet weiterhin den Charakterbogen.
- Kriterien: 5, 6, 8
- Abhängigkeiten: keine
