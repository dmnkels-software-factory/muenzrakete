#!/usr/bin/env python3
"""Rendert alle Bild-Assets aus den SVG-Quellen in diesem Ordner nach assets/images.

Aufruf: python3 docs/design/quellen/assets_bauen.py
Braucht rsvg-convert, Pillow und die Schrift Poppins (assets/fonts, z. B. nach ~/.fonts kopiert).

In der App wird nichts im Code gezeichnet: Jede Grafik ist ein Asset aus dieser Liste
(Charakter-Ebenen: docs/design/kind_layers.py).
"""
import base64, os, subprocess, tempfile
from PIL import Image

HIER = os.path.dirname(os.path.abspath(__file__))
BILDER = os.path.normpath(os.path.join(HIER, '..', '..', '..', 'assets', 'images'))

# Name -> (Zoom, Format). Reihenfolge wichtig: ball vor laden (laden bettet ihn ein).
ASSETS = {
    'kosmo': (2, 'png'),
    'schwein': (2, 'png'),
    'ball': (2, 'png'),
    'pokal': (2, 'png'),
    'geldsack': (2, 'png'),
    'muenze_symbol': (3, 'png'),
    'podest': (2, 'png'),
    'konfetti_0': (3, 'png'),
    'konfetti_1': (3, 'png'),
    'konfetti_2': (3, 'png'),
    'konfetti_3': (3, 'png'),
    'konfetti_4': (3, 'png'),
    'stadt': (2, 'rgb'),
    'laden': (2, 'rgb'),
    'weltraum': (2.4, 'jpg'),
}


def daten_uri(name):
    with open(os.path.join(BILDER, name + '.png'), 'rb') as f:
        return 'data:image/png;base64,' + base64.b64encode(f.read()).decode()


def render(name, zoom, art):
    svg = open(os.path.join(HIER, name + '.svg')).read()
    for ware in ('apfel', 'buch', 'ball'):
        svg = svg.replace('{{' + ware + '}}', daten_uri(ware) if '{{' + ware + '}}' in svg else '')
    with tempfile.TemporaryDirectory() as tmp:
        quelle = os.path.join(tmp, 'q.svg')
        roh = os.path.join(tmp, 'r.png')
        open(quelle, 'w').write(svg)
        subprocess.run(['rsvg-convert', '-z', str(zoom), '-o', roh, quelle], check=True)
        bild = Image.open(roh)
        if art == 'png':
            bild.save(os.path.join(BILDER, name + '.png'), optimize=True)
        elif art == 'rgb':  # vollflächige Szene ohne Alphakanal
            bild.convert('RGB').save(os.path.join(BILDER, name + '.png'), optimize=True)
        else:
            bild.convert('RGB').save(os.path.join(BILDER, name + '.jpg'), quality=92, optimize=True)


for name, (zoom, art) in ASSETS.items():
    render(name, zoom, art)

# Symbole (ersetzen die Material-Icons): symbole/*.svg -> assets/images/symbole/*.png
SYMBOLE = os.path.join(HIER, 'symbole')
ZIEL = os.path.join(BILDER, 'symbole')
os.makedirs(ZIEL, exist_ok=True)
anzahl = 0
for datei in sorted(os.listdir(SYMBOLE)):
    if datei.endswith('.svg'):
        name = datei[:-4]
        roh = os.path.join(ZIEL, name + '.png')
        subprocess.run(['rsvg-convert', '-z', '4', '-o', roh, os.path.join(SYMBOLE, datei)], check=True)
        Image.open(roh).save(roh, optimize=True)
        anzahl += 1
print('fertig:', len(ASSETS), 'Assets,', anzahl, 'Symbole')
