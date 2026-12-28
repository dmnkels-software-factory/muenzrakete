# Erkenntnisse

Von der Factory gepflegt: Fehler, die beim Nachbessern aufgefallen sind, als dauerhafte Regeln. Kompakt halten; ähnliche Einträge werden zusammengefasst.

- **testfehler-als-ueberholt-abgetan** (×1): Rote Tests dürfen nur als überholt gelten, wenn der Lauf ohne sie nachweislich grün ist; ist er das nicht, ist die Ursache anhand der Testausgabe zu ermitteln und an der Anwendung zu beheben. <!-- fehler:testfehler-als-ueberholt-abgetan n:1 vorschlag:nein -->
- **layout-overflow-bei-maximalinhalt** (×1): Jeden geänderten Screen mit maximalem Inhalt (z. B. 123,45 €, viele Münzreihen) auf der kleinsten Quer-Prüfgröße mit Safe-Area testen; Übergabe erst bei grünem Lauf und Build. <!-- fehler:layout-overflow-bei-maximalinhalt n:1 vorschlag:nein -->
- **testlauf-ueberschreitet-zeitgrenze** (×1): flutter test test/abnahme auch auf belastetem Runner unter der Zeitgrenze halten: Laufzeit vor der Übergabe messen (unbelastet ≤ 15 min) und die Suite bei Überschreitung beschleunigen. <!-- fehler:testlauf-ueberschreitet-zeitgrenze n:1 vorschlag:nein -->
- **bereichspruefung-statt-verteilungstest** (×1, zuletzt #91, 1 Runden): Zufallswerte nicht nur per Bereichsprüfung, sondern statistisch testen: über ≥ 10 000 Werte Mittelwert, Minimum und Maximum gegen den Zielbereich prüfen (MW 0,45–0,55, Min < 0,05, Max > 0,95). <!-- fehler:bereichspruefung-statt-verteilungstest n:1 vorschlag:nein -->
