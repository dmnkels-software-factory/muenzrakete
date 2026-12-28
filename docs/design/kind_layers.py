#!/usr/bin/env python3
"""Zerlegt den Astronauten (kind.py) in PNG-Ebenen für die Flutter-App.
Aufruf: python3 kind_layers.py <Ausgabeverzeichnis>
Ebenen (alle 300x420, Blickfenster '0 -20 300 420', gleiche Position):
  hinten_<frisur>_<haar>, koerper_<anzug>, knoepfe_<anzug>, kopf_<gesicht>,
  vorn_<frisur>_<haar>, gesicht, hut, kappe, brille
"""
import sys, os, subprocess
sys.path.insert(0, os.path.join(os.path.dirname(__file__), 'assets'))
from kind import kind, shade

HAAR = ['#3B3B46', '#6B4226', '#8D5A2B', '#E7C86E', '#C1553B', '#B5659E']
ANZUG = ['#FF7A45', '#4FC3F7', '#66BB6A', '#FFD447', '#9C7BD8', '#FF8FAB']
FRIS = ['kurz', 'lang', 'locken', 'zipfel']
GES = ['rund', 'oval', 'eckig']


def svg(defs, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -20 300 420" width="300" height="420"><defs>{defs}</defs>{body}</svg>'


def between(g, a, b):
    i = g.index(a); j = g.index(b, i)
    return g[i:j]


def make(out):
    os.makedirs(out, exist_ok=True)
    layers = {}
    for fr in FRIS:
        for hi, h in enumerate(HAAR):
            d, g = kind(fr, 'rund', h, ANZUG[0], (), uid='x')
            hinten = between(g, '<ellipse cx="150" cy="384"', '<!-- Beine') .replace('<ellipse cx="150" cy="384" rx="86" ry="10" fill="rgba(43,26,74,.18)"/>', '')
            hinten = hinten.replace(f'<circle cx="60" cy="126" r="9" fill="{ANZUG[0]}"/><circle cx="240" cy="126" r="9" fill="{ANZUG[0]}"/>', '')
            vorn = between(g, '<ellipse cx="74" cy="138"', '<!-- Gesicht -->')
            vorn = vorn.split('/>', 2)[2] if vorn.startswith('<ellipse') else vorn  # Ohren überspringen
            layers[f'hinten_{fr}_{hi}'] = svg(d, hinten) if hinten.strip() else None
            layers[f'vorn_{fr}_{hi}'] = svg(d, vorn)
    for ai, a in enumerate(ANZUG):
        d, g = kind('kurz', 'rund', HAAR[1], a, (), uid='x')
        koerper = g[g.index('<ellipse cx="150" cy="384"'):g.index('<!-- Hals/Kopf -->')]
        koerper = koerper.replace(between(g, '<path d="M66 120', '<!-- Beine') if False else '', '')
        # Hinten-Haare (lang) liegen vor <!-- Beine --> und sind nicht Teil des Körpers
        k0 = g.index('<!-- Beine')
        koerper = g[g.index('<ellipse cx="150" cy="384"'):g.index('<!-- Hals/Kopf -->')]
        s_end = koerper.index('/>') + 2
        koerper = koerper[:s_end] + koerper[koerper.index('<!-- Beine'):]
        layers[f'koerper_{ai}'] = svg(d, koerper)
        layers[f'knoepfe_{ai}'] = svg('', f'<circle cx="60" cy="126" r="9" fill="{a}"/><circle cx="240" cy="126" r="9" fill="{a}"/>')
    for ge in GES:
        d, g = kind('kurz', ge, HAAR[1], ANZUG[0], (), uid='x')
        kopf = g[g.index('<!-- Hals/Kopf -->'):g.index('<path d="M72 128')]
        kopf = kopf.split('<ellipse cx="74"')[0] + '<ellipse cx="74"' + kopf.split('<ellipse cx="74"')[1].split('/>')[0] + '/>' + '<ellipse cx="226"' + kopf.split('<ellipse cx="226"')[1].split('/>')[0] + '/>'
        layers[f'kopf_{ge}'] = svg(d, kopf)
    d, g = kind('kurz', 'rund', HAAR[1], ANZUG[0], (), uid='x')
    gesicht = g[g.index('<!-- Gesicht -->'):]
    layers['gesicht'] = svg(d, gesicht)
    for o in ('hut', 'kappe', 'brille'):
        d, g = kind('kurz', 'rund', HAAR[1], ANZUG[0], (o,), uid='x')
        _, g0 = kind('kurz', 'rund', HAAR[1], ANZUG[0], (), uid='x')
        layers[o] = svg(d, g[len(g0):])
    for name, s in layers.items():
        if s is None: continue
        p = os.path.join(out, name + '.svg'); open(p, 'w').write(s)
        subprocess.run(['rsvg-convert', '-z', '2', '-o', os.path.join(out, name + '.png'), p], check=True)
        os.remove(p)
    print(len(layers), 'Ebenen')

if __name__ == '__main__':
    make(sys.argv[1])
