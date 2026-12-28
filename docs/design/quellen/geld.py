#!/usr/bin/env python3
"""Spielgeld-Scheine der App (5, 10 und 20) als PNG in assets/images/.

Eigene Fantasie-Entwürfe, ausdrücklich kein Abbild von echtem Geld: Euro-Scheine dürfen nur nach den Regeln der
Zentralbank abgebildet werden (Aufdruck, Auflösung). Deshalb gibt es hier keine Bauwerke, keine Karte, keine EU-Flagge,
keinen Schriftzug „EURO“, keine Sicherheitsmerkmale und andere Farben als beim echten Schein. Die Zahl ist der Nennwert,
jeder Schein trägt den Aufdruck „SPIELGELD“.

Aufruf:

    CHROME=chromium python3 docs/design/quellen/geld.py

Die Pixelmaße bleiben fest, lib/ui/widgets/coin.dart rechnet mit dem Seitenverhältnis der Bilder.
"""
import math
import os
import re
import subprocess
import tempfile

HIER = os.path.dirname(os.path.abspath(__file__))
WURZEL = os.path.abspath(os.path.join(HIER, '..', '..', '..'))
ZIEL = os.path.join(WURZEL, 'assets', 'images')

# Nennwert: Breite, Höhe (ohne Rand), helle, mittlere und dunkle Farbe, Motiv im Medaillon
SCHEINE = {
    5: (360, 186, '#B8F5E2', '#2FCB9F', '#0C6B52', 'stern'),
    10: (381, 201, '#D5C9FF', '#7B5CFF', '#37239B', 'kosmo'),
    20: (399, 216, '#FFF0B5', '#FFC02E', '#8A5600', 'planet'),
}

PLANET = '''<svg viewBox="0 0 200 200"><defs><radialGradient id="p" cx=".36" cy=".3" r=".85"><stop offset="0" stop-color="#FFC1DA"/>
<stop offset=".55" stop-color="#FF7FAE"/><stop offset="1" stop-color="#C43E78"/></radialGradient></defs>
<g transform="rotate(-20 100 100)"><path d="M10 100A90 24 0 0 1 190 100" fill="none" stroke="#5236E0" stroke-width="10"/></g>
<circle cx="100" cy="100" r="58" fill="url(#p)"/><circle cx="78" cy="78" r="9" fill="#fff" opacity=".45"/>
<circle cx="124" cy="82" r="11" fill="#C43E78" opacity=".4"/><circle cx="92" cy="126" r="8" fill="#C43E78" opacity=".4"/>
<g transform="rotate(-20 100 100)"><path d="M10 100A90 24 0 0 0 190 100" fill="none" stroke="#8E73FF" stroke-width="10"/></g></svg>'''


def stern_pfad(cx, cy, r, n=5, innen=.5):
    p = []
    for i in range(2 * n):
        a, rr = -math.pi / 2 + i * math.pi / n, r if i % 2 == 0 else r * innen
        p.append(f'{cx + rr * math.cos(a):.1f} {cy + rr * math.sin(a):.1f}')
    return 'M' + 'L'.join(p) + 'Z'


def motiv(name, x, y, groesse, vorsatz):
    """Zeichnung der App, eingepasst in ein Quadrat."""
    if name == 'planet':
        bild = PLANET
    else:
        datei = 'kosmo.svg' if name == 'kosmo' else os.path.join('symbole', 'stern.svg')
        with open(os.path.join(HIER, datei), encoding='utf-8') as f:
            bild = f.read()
    bild = bild[bild.index('<svg'):]
    # Kennungen je Schein eindeutig machen und die eigene Größe der Quelle durch die im Schein ersetzen.
    for k in set(re.findall(r'id="([^"]+)"', bild)):
        bild = bild.replace(f'id="{k}"', f'id="{vorsatz}{k}"').replace(f'url(#{k})', f'url(#{vorsatz}{k})')
    kopf, rest = bild.split('>', 1)
    kopf = re.sub(r'\s(?:width|height|x|y)="[^"]*"', '', kopf)
    return f'{kopf} x="{x:.1f}" y="{y:.1f}" width="{groesse:.1f}" height="{groesse:.1f}">{rest}'


def streu(b, h, frei):
    """Kleine Sterne und Punkte im Hintergrund; [frei] ist das Medaillon (Mitte, Radius)."""
    o = ''
    for i in range(46):
        x, y = (i * 61.7 + 23) % b, (i * 37.3 + 17) % h
        if math.hypot(x - frei[0], y - frei[1]) < frei[2] + 8:
            continue
        o += (f'<path d="{stern_pfad(x, y, 4.2 + i % 4)}"/>' if i % 3 == 0
              else f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{1.8 + i % 3 * .7:.1f}"/>')
    return f'<g fill="#fff" opacity=".32">{o}</g>'


def schein(wert):
    b, h, hell, mittel, dunkel, bild = SCHEINE[wert]
    v, rund, kante = f's{wert}', 26, 7
    r = h * .385
    mx, my = b - r - 20, (h - kante) / 2
    platz = mx - r - 34
    groesse = min(h * .66, platz / (len(str(wert)) * .68))
    zx = 22 + platz / 2
    schrift = 'font-family="Poppins" font-weight="700" text-anchor="middle"'
    d = f'''<linearGradient id="{v}g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{hell}"/><stop offset="1" stop-color="{mittel}"/></linearGradient>
<radialGradient id="{v}m" cx=".42" cy=".36" r=".75"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="{hell}"/></radialGradient>
<clipPath id="{v}c"><rect width="{b}" height="{h - kante}" rx="{rund}"/></clipPath>'''
    g = f'''<rect x="3" y="6" width="{b}" height="{h}" rx="{rund}" fill="#1E143C" opacity=".22"/>
<rect width="{b}" height="{h}" rx="{rund}" fill="{dunkel}"/>
<g clip-path="url(#{v}c)"><rect width="{b}" height="{h}" fill="url(#{v}g)"/>
<path d="M0 {h * .74:.1f}C{b * .18:.1f} {h * .58:.1f} {b * .32:.1f} {h * .86:.1f} {b * .52:.1f} {h * .72:.1f}S{b * .84:.1f} {h * .62:.1f} {b} {h * .78:.1f}V{h}H0Z" fill="{dunkel}" opacity=".18"/>
{streu(b, h, (mx, my, r))}</g>
<rect x="9" y="9" width="{b - 18}" height="{h - kante - 18}" rx="{rund - 8}" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-dasharray=".1 9" opacity=".95"/>
<circle cx="{mx:.1f}" cy="{my + 4:.1f}" r="{r:.1f}" fill="{dunkel}" opacity=".45"/>
<circle cx="{mx:.1f}" cy="{my:.1f}" r="{r:.1f}" fill="#fff"/><circle cx="{mx:.1f}" cy="{my:.1f}" r="{r - 7:.1f}" fill="url(#{v}m)"/>
{motiv(bild, mx - r * .72, my - r * .74, r * 1.44, v)}
<text x="{zx:.1f}" y="{my + groesse * .24:.1f}" {schrift} font-size="{groesse:.1f}" fill="#fff" stroke="{dunkel}" stroke-width="{groesse * .13:.1f}" stroke-linejoin="round" paint-order="stroke">{wert}</text>
<g transform="translate({zx:.1f} {h * .795:.1f})"><rect x="{-h * .34:.1f}" y="{-h * .062:.1f}" width="{h * .68:.1f}" height="{h * .124:.1f}" rx="{h * .062:.1f}" fill="{dunkel}"/>
<text y="{h * .03:.1f}" {schrift} font-size="{h * .08:.1f}" letter-spacing="{h * .008:.1f}" fill="#fff">SPIELGELD</text></g>'''
    # Rand für den Schatten, zwei Pixel je Einheit.
    vb, vh = b + 34, h + 28
    return vb * 2, vh * 2, f'<svg xmlns="http://www.w3.org/2000/svg" width="{vb * 2}" height="{vh * 2}" viewBox="0 0 {vb} {vh}"><defs>{d}</defs><g transform="translate(14 10)">{g}</g></svg>'


def render(name, breite, hoehe, svg):
    """PNG mit durchsichtigem Hintergrund über Chrome, Schrift aus assets/fonts/."""
    schrift = os.path.join(WURZEL, 'assets', 'fonts', 'Poppins-Bold.ttf')
    with tempfile.TemporaryDirectory() as tmp:
        html = os.path.join(tmp, 'schein.html')
        with open(html, 'w', encoding='utf-8') as f:
            f.write(f'<!doctype html><meta charset="utf-8"><style>@font-face{{font-family:Poppins;font-weight:700;src:url("file://{schrift}")}}'
                    f'html,body{{margin:0;background:transparent}}svg{{display:block}}</style>{svg}')
        subprocess.run([os.environ.get('CHROME', 'google-chrome'), '--headless=new', '--no-sandbox', '--hide-scrollbars',
                        '--allow-file-access-from-files', '--force-device-scale-factor=1', '--default-background-color=00000000',
                        f'--window-size={breite},{hoehe}', '--virtual-time-budget=2000',
                        f'--screenshot={os.path.join(ZIEL, name + ".png")}', f'file://{html}'],
                       stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL, check=True)


if __name__ == '__main__':
    for wert in SCHEINE:
        render(f'schein_{wert}', *schein(wert))
