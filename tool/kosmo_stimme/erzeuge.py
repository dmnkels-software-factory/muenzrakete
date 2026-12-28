#!/usr/bin/env python3
"""Ergänzt fehlende Kosmo-Sprachdateien (Ersatzstimme: Seraphina, edge-tts).

Die vorhandenen Aufnahmen stammen von einer anderen, natürlicheren Stimme und
werden hier NIE überschrieben: Hat ein Satz schon eine Datei, bleibt sie. Nur
neue oder geänderte Sätze aus `KosmoTexte` bekommen eine Datei mit der
Ersatzstimme, bis sie mit der richtigen Stimme neu aufgenommen sind.

Die Hinweistexte werden direkt aus `KosmoTexte` in lib/ui/widgets/companion.dart
gelesen, damit Code und Audio nie auseinanderlaufen. Erzeugt werden:

  assets/audio/kosmo/<id>.mp3                  – eine Datei je Hinweissatz
  lib/core/services/kosmo_audio_index.g.dart   – Zuordnung Text -> Datei

Aufruf (aus dem Projektwurzelverzeichnis):
  pip install edge-tts && python3 tool/kosmo_stimme/erzeuge.py
"""

import asyncio
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
QUELLE = ROOT / "lib/ui/widgets/companion.dart"
AUSGABE = ROOT / "assets/audio/kosmo"
INDEX = ROOT / "lib/core/services/kosmo_audio_index.g.dart"

STIMME = "de-DE-SeraphinaMultilingualNeural"
RATE = "-5%"
# Levelnummern, für die eine Feier-Datei vorliegt. Darüber fällt die App auf
# die Systemstimme (flutter_tts) zurück.
LEVEL_VON, LEVEL_BIS = 2, 50


def saetze_lesen() -> list[tuple[str, str]]:
    text = QUELLE.read_text(encoding="utf-8")
    start = text.index("class KosmoTexte")
    ende = text.index("/// Die Begleitfigur")
    klasse = text[start:ende]

    paare = re.findall(r"static const String (\w+) =\s*'([^']*)';", klasse)
    saetze = [(name, satz) for name, satz in paare]

    # Level-Feier: Vorlage mit $level, daraus je Level ein Satz.
    vorlage = re.search(
        r"static String levelAufstieg\(int level\) =>\s*'([^']*)';", klasse
    )
    if not vorlage:
        raise SystemExit("levelAufstieg-Vorlage nicht gefunden")
    for level in range(LEVEL_VON, LEVEL_BIS + 1):
        satz = vorlage.group(1).replace("$level", str(level))
        saetze.append((f"levelAufstieg_{level}", satz))
    return saetze


def dart_text(s: str) -> str:
    """Escaped einen Text als Dart-String in einfachen Anführungszeichen."""
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$") + "'"


def dart_lesen(s: str) -> str:
    """Umkehrung von [dart_text] ohne die äußeren Anführungszeichen."""
    return re.sub(r"\\(.)", r"\1", s)


def index_lesen() -> dict[str, str]:
    """Bisherige Zuordnung Text -> Pfad, nur mit vorhandener Datei."""
    if not INDEX.exists():
        return {}
    wert = r"'((?:[^'\\]|\\.)*)'"
    paare = re.findall(
        rf"^\s*{wert}:\s*{wert},", INDEX.read_text(encoding="utf-8"), re.M
    )
    return {
        dart_lesen(satz): dart_lesen(pfad)
        for satz, pfad in paare
        if (ROOT / "assets" / dart_lesen(pfad)).exists()
    }


async def main() -> None:
    AUSGABE.mkdir(parents=True, exist_ok=True)
    index = index_lesen()
    fehlend = [(name, satz) for name, satz in saetze_lesen() if satz not in index]

    if fehlend:
        import edge_tts  # nur nötig, wenn wirklich etwas fehlt

        for name, satz in fehlend:
            pfad = f"audio/kosmo/{name}.mp3"
            await edge_tts.Communicate(satz, STIMME, rate=RATE).save(
                str(ROOT / "assets" / pfad)
            )
            # Geänderter Text unter gleichem Namen: alten Eintrag ersetzen.
            index = {s: p for s, p in index.items() if p != pfad}
            index[satz] = pfad
            print(f"neu (Ersatzstimme)  {name}.mp3")
    zuordnung = list(index.items())

    zeilen = [
        "// GENERIERT von tool/kosmo_stimme/erzeuge.py – nicht von Hand ändern.",
        "",
        "/// Vorgerenderte Kosmo-Sätze: Text -> Asset-Pfad relativ zu assets/.",
        "const Map<String, String> kosmoAudioDateien = <String, String>{",
    ]
    for satz, pfad in zuordnung:
        zeilen.append(f"  {dart_text(satz)}: {dart_text(pfad)},")
    zeilen.append("};")
    INDEX.write_text("\n".join(zeilen) + "\n", encoding="utf-8", newline="\n")
    print(f"{len(zuordnung)} Sätze im Index, {len(fehlend)} neu")


if __name__ == "__main__":
    asyncio.run(main())
