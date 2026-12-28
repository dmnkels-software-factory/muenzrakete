#!/usr/bin/env python3
"""Erzeugt alle MünzRakete-Entwürfe (quer 1280x800, hoch 800x1280) als HTML + PNG."""
import os, subprocess, sys
sys.path.insert(0, 'assets')
from kind import kind

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'screens')
os.makedirs(OUT, exist_ok=True)

MM = {'c1': 16.25, 'c2': 18.75, 'c5': 21.25, 'c10': 19.75, 'c20': 22.25, 'c50': 24.25, 'e1': 23.25, 'e2': 25.75}
SCHEIN_B = {5: 120, 10: 127, 20: 133, 50: 140, 100: 147, 200: 153}  # mm
SCHEIN_H = {5: 62, 10: 67, 20: 72, 50: 77, 100: 82, 200: 82}


def coin(n, k=1.0):
    d = (MM[n] * 5.2 + 12) * k
    return f'<img class="coin" src="parts/{n}.svg" style="width:{d:.0f}px;height:{d:.0f}px">'


def schein(v, w):
    h = w * (SCHEIN_H[v] * 3 + 18) / (SCHEIN_B[v] * 3 + 34)
    return f'<img class="schein" src="parts/schein{v}.svg" style="width:{w}px;height:{h:.0f}px;object-fit:contain">'


_uid = [0]


def kidsvg(frisur='kurz', gesicht='rund', haar='#6B4226', anzug='#FF7A45', outfit=(), h=360, bust=False):
    _uid[0] += 1
    d, g = kind(frisur, gesicht, haar, anzug, outfit, uid=f'k{_uid[0]}')
    vb, w = ('20 -30 260 270', h * 260 / 270) if bust else ('0 -20 300 420', h * 300 / 400)
    return (f'<svg class="kid" width="{w:.0f}" height="{h}" viewBox="{vb}" style="overflow:visible">'
            f'<defs>{d}</defs>{g}</svg>')


def img(name, h=None, w=None, cls='', style=''):
    s = ''
    if h: s += f'height:{h}px;'
    if w: s += f'width:{w}px;'
    return f'<img class="{cls}" src="parts/{name}.svg" style="{s}{style}">'


CSS = open(os.path.join(HERE, 'screens.css')).read()
STARS = ('<svg class="stars" viewBox="0 0 100 100" preserveAspectRatio="none"><g fill="#fff">' +
         ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" opacity="{o}"/>' for x, y, r, o in [
             (48, 5, .13, .8), (55, 11, .1, .6), (92, 14, .14, .7), (44, 88, .1, .5), (70, 4, .1, .6), (97, 52, .12, .6),
             (2, 90, .1, .5), (45, 38, .09, .5), (12, 30, .1, .5), (85, 70, .1, .5), (30, 8, .1, .6), (60, 95, .12, .5)]) +
         '</g></svg>')

ICO_HOME = '<svg width="24" height="24" viewBox="0 0 24 24"><path d="M3 11.5 12 4l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z" fill="#fff"/></svg>'
ICO_BACK = '<svg width="24" height="24" viewBox="0 0 24 24"><path d="M15 5l-7 7 7 7" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'
ICO_STAR = '<svg width="22" height="22" viewBox="0 0 24 24"><path d="M12 2.5l2.9 6 6.6.8-4.9 4.6 1.3 6.6L12 17.3 6.1 20.5l1.3-6.6L2.5 9.3l6.6-.8z" fill="#fff"/></svg>'
ICO_SET = '<svg width="24" height="24" viewBox="0 0 24 24"><circle cx="12" cy="12" r="3.2" fill="none" stroke="#fff" stroke-width="2.2"/><path d="M12 2.8v2.6M12 18.6v2.6M21.2 12h-2.6M5.4 12H2.8M18.5 5.5l-1.8 1.8M7.3 16.7l-1.8 1.8M18.5 18.5l-1.8-1.8M7.3 7.3 5.5 5.5" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/></svg>'
ICO_SPK = '<svg width="22" height="22" viewBox="0 0 24 24"><path d="M4 9v6h4l5 4V5L8 9zm12.5 3a4.5 4.5 0 0 0-2.5-4v8a4.5 4.5 0 0 0 2.5-4z" fill="#fff"/></svg>'
ICO_PLAY = '<svg width="28" height="28" viewBox="0 0 24 24"><path d="M7 4.5v15l12.5-7.5z" fill="currentColor"/></svg>'
ICO_LOCK = '<svg width="26" height="26" viewBox="0 0 24 24"><rect x="5" y="10.5" width="14" height="10" rx="3" fill="#fff"/><path d="M8 10.5V8a4 4 0 0 1 8 0v2.5" stroke="#fff" stroke-width="2.4" fill="none"/></svg>'
ICO_CHECK = '<svg width="26" height="26" viewBox="0 0 24 24"><path d="M5 12.5l4.5 4.5L19 7.5" stroke="#fff" stroke-width="3.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'


def hud(o, left='home', level=True, stars=24, euro='3,50 €', name=True):
    lb = ICO_HOME if left == 'home' else ICO_BACK
    lv = ('<div class="pill glass" style="padding-right:22px"><div class="ic" style="background:linear-gradient(135deg,#7CF2C8,#3DDCFF);color:#1A1250;font-size:18px">3</div>'
          '<div><div class="lv">Level 3 · 620/1000 XP</div><div class="bar"><i></i></div></div></div>') if level else ''
    av = ('<div class="pill glass avatar" style="padding-right:20px"><svg width="40" height="40" viewBox="0 0 40 40"><defs><linearGradient id="av" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFD9F0"/><stop offset="1" stop-color="#C9B8FF"/></linearGradient></defs><circle cx="20" cy="20" r="20" fill="url(#av)"/><circle cx="20" cy="18" r="8" fill="#F6C9A3"/><path d="M8 38c2-8 7-11 12-11s10 3 12 11" fill="#FF7A45"/><path d="M12 16c0-6 4-9 8-9s8 3 8 9c-3-3-6-4-8-4s-5 1-8 4z" fill="#6B3E26"/></svg>Mia</div>') if name else ''
    return (f'<div class="top"><div class="circle glass">{lb}</div>{lv}'
            f'<div class="pill glass"><div class="ic" style="background:linear-gradient(135deg,#FFE27A,#FFB21E)">{ICO_STAR}</div>{stars}</div>'
            f'<div class="pill glass eur"><div class="ic" style="background:linear-gradient(135deg,#FFE27A,#F5A400);color:#8A5A00;font-size:18px">€</div>{euro}</div>'
            f'<div style="flex:1"></div>{av}<div class="circle glass">{ICO_SET}</div></div>')


def kosmo(text, o, who='Kosmo'):
    return (f'<div class="kosmo"><img src="assets/kosmo.svg" class="kimg"><div class="bubble glass"><div class="spk">{ICO_SPK}</div>'
            f'<div><b>{who}:</b> {text}</div></div></div>')


def page(o, body, bg=''):
    W, H = (1280, 800) if o == 'L' else (800, 1280)
    return (f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}body{{width:{W}px;height:{H}px}}</style></head>'
            f'<body class="{o}" {bg}>{STARS}{body}</body></html>')


# ---------------------------------------------------------------- Bildschirme
def s_start(o):
    chips = lambda items, sel: ''.join(f'<div class="chip{" on" if i == sel else ""}">{t}</div>' for i, t in enumerate(items))
    sw = lambda cols, sel: ''.join(f'<div class="sw{" on" if i == sel else ""}" style="background:{c}"></div>' for i, c in enumerate(cols))
    kh = 430 if o == 'L' else 270
    return hud(o, 'home', level=False, stars=0, euro='0,00 €', name=False) + f'''
<div class="main row">
 <div class="stage glass"><div class="halo"></div>{kidsvg('zipfel', 'oval', '#C1553B', '#9C7BD8', (), kh, True)}<div class="plate"></div>
  <div class="sname">So siehst du aus!</div></div>
 <div class="panel glass">
  <h2>Erstelle deinen Charakter</h2>
  <div class="lbl">Frisur</div><div class="chips">{chips(['Kurz', 'Lang', 'Locken', 'Zöpfe'], 3)}</div>
  <div class="lbl">Gesicht</div><div class="chips">{chips(['Rund', 'Oval', 'Eckig'], 1)}</div>
  <div class="lbl">Haarfarbe</div><div class="sws">{sw(['#6B4226', '#E7C86E', '#C1553B', '#3B3B46', '#B8B8C8', '#E86AA6'], 2)}</div>
  <div class="lbl">Anzug</div><div class="sws">{sw(['#FF7A45', '#9C7BD8', '#4FC3F7', '#66BB6A', '#FF5E6C', '#FFC23D'], 1)}</div>
  <div class="cta">{ICO_PLAY}Los geht's</div>
 </div>
</div>''' + kosmo('Hallo! Ich bin Kosmo. Wie sollen wir dich ausstatten?', o)


def s_welt(o):
    L = o == 'L'
    hero = f'''<div class="hero">
 <img src="assets/kosmo.svg" class="hrocket">
 <div class="h1">Dein Sparziel</div><div class="h2">Neue Rakete für Kosmo</div>
 <div class="goal"><div class="row2"><span>6,20 € gespart</span><span>10,00 €</span></div><div class="track"><i style="width:62%"></i></div>
 <div class="sub">Noch 3,80 € – das schaffst du in 4 Spielen!</div></div>
 <div class="play">{ICO_PLAY}Weiterspielen</div></div>'''
    tiles = f'''<div class="tile" style="background:linear-gradient(150deg,#59B2FF,#3A6BFF)"><h3>Geldstadt</h3><p>Münzen sortieren</p>{img('stadt', cls='art', style='width:230px;border-radius:18px 0 0 0;right:0;bottom:0')}<div class="tag">Neu: Scheine</div></div>
<div class="tile" style="background:linear-gradient(150deg,#B88CFF,#7B4DFF)"><h3>Einkaufsladen</h3><p>Bezahlen lernen</p>{img('laden', cls='art', style='width:250px;border-radius:18px 0 0 0;right:0;bottom:0')}<div class="tag">Wechselgeld</div></div>
<div class="tile" style="background:linear-gradient(150deg,#FF8DBE,#FF4F93)"><h3>Bank</h3><p>Sparen &amp; Zinsen</p><img src="assets/schwein.svg" class="art" style="width:210px;right:-6px;bottom:-10px"><div class="tag">62 % gespart</div></div>
<div class="tile" style="background:linear-gradient(150deg,#46E3B0,#13B886)"><h3>Garderobe</h3><p>Neue Sachen anprobieren</p>{kidsvg('kurz', 'rund', '#6B4226', '#FF7A45', ('kappe',), 190).replace('class="kid"', 'class="kid art" style="right:20px;bottom:-4px"')}<div class="tag">3 Teile</div></div>'''
    return hud(o) + f'''<div class="main welt">{hero}<div class="sec">Orte entdecken</div><div class="places">{tiles}</div></div>''' + \
        kosmo('Super gemacht, Mia! Noch 3,80 € bis zur neuen Rakete.', o)


def ort(o, titel, sub, art, farbe, spielname, spielsub, tags):
    return hud(o, 'back') + f'''<div class="main col ort">
 <div class="szene" style="background:{farbe}"><div class="ortname">{titel}</div>{art}</div>
 <div class="startkarte glass"><div class="sk-txt"><div class="lbl">Minispiel</div><h2>{spielname}</h2><p>{spielsub}</p>
 <div class="tags">{''.join(f'<span class="tg">{t}</span>' for t in tags)}</div></div>
 <div class="cta big">{ICO_PLAY}Spielen</div></div></div>''' + kosmo(sub, o)


def s_laden(o):
    return ort(o, 'Einkaufsladen', 'Schau, was heute im Angebot ist!', img('laden', cls='fullart'),
               'linear-gradient(160deg,#B88CFF,#7B4DFF)', 'Einkaufen und bezahlen', 'Wähle eine Ware und bezahle sie passend – oder mit Wechselgeld.', ['3 Waren', 'Münzen &amp; Scheine', '5 Sterne'])


def s_stadt(o):
    return ort(o, 'Geldstadt', 'In der Geldstadt wohnen alle Münzen und Scheine!', img('stadt', cls='fullart'),
               'linear-gradient(160deg,#59B2FF,#3A6BFF)', 'Münzen und Scheine', 'Ordne jedes Geldstück in die richtige Kiste und sortiere sie nach Wert.', ['Zuordnen', 'Sortieren', '4 Sterne'])


def phasen(a, b, c):
    return ''.join(f'<div class="ph {"on" if i == a else ""}"><i>{i + 1}</i>{t}</div>' for i, t in enumerate([b, c]) if True) if False else ''


def stepper(items, aktiv):
    return '<div class="stepper glass">' + ''.join(
        f'<div class="st {"on" if i == aktiv else ("done" if i < aktiv else "")}"><i>{ICO_CHECK if i < aktiv else i + 1}</i>{t}</div>' for i, t in enumerate(items)) + '</div>'


def s_zuordnen(o):
    k = 1.0
    stuecke = [coin('e2', 1.0), schein(5, 190), coin('c10', 1.0), coin('e1', 1.0)]
    kisten = [('c10', '10 ct'), ('e1', '1 €'), ('e2', '2 €'), ('c50', '50 ct')]
    ks = ''.join(f'<div class="kiste{" voll" if i == 1 else ""}"><div class="kz">{z}</div><div class="kb">{coin(c, .9)}</div><div class="kd"></div></div>' for i, (c, z) in enumerate(kisten))
    return hud(o, 'back') + f'''<div class="main col game">
 {stepper(['Zuordnen', 'Sortieren'], 0)}
 <div class="aufgabe">Ziehe jedes Geldstück in die Kiste mit der gleichen Zahl.</div>
 <div class="ablage glass">{''.join(f'<div class="stk">{s}</div>' for s in stuecke)}</div>
 <div class="kisten">{ks}</div></div>''' + kosmo('Die 2 € Münze gehört zur Zwei. Du schaffst das!', o)


def s_sortieren(o):
    fach = [('c5', '5 ct'), ('c20', '20 ct'), ('c50', '50 ct'), ('e1', '1 €'), ('e2', '2 €')]
    fs = ''.join(f'<div class="fach {"voll" if i < 3 else ""}"><div class="fb">{coin(c, .85) if i < 3 else ""}</div><div class="fz">{z}</div></div>' for i, (c, z) in enumerate(fach))
    rest = ''.join(f'<div class="stk">{coin(c, 1.0)}</div>' for c in ['e1', 'e2'])
    return hud(o, 'back') + f'''<div class="main col game">
 {stepper(['Zuordnen', 'Sortieren'], 1)}
 <div class="aufgabe">Lege die Stücke ins Regal: zuerst der kleinste Wert, dann immer größere.</div>
 <div class="regal">{fs}<div class="regalbrett"></div></div>
 <div class="ablage glass">{rest}<div class="stk">{schein(5, 190)}</div></div></div>''' + kosmo('Schon drei richtig! Welche ist die nächstgrößere?', o)


def s_bezahlen(o):
    beutel = ''.join(f'<div class="stk">{coin(c, 1.0)}</div>' for c in ['e1', 'c50', 'c20', 'c10']) + f'<div class="stk">{schein(5, 190)}</div>'
    return hud(o, 'back') + f'''<div class="main col game">
 {stepper(['Ware wählen', 'Bezahlen', 'Wechselgeld'], 1)}
 <div class="kasse">
  <div class="ware glass">{img('apfel', 150 if o == 'L' else 130)}<div class="preis">{coin('e1', .55)}{coin('c50', .55)}{coin('c20', .55)}<b>1,70 €</b></div></div>
  <div class="kassenfeld glass"><div class="drow"><div><div class="lbl">Bezahlt</div><div class="disp">1,00 €</div></div><div><div class="lbl">Noch offen</div><div class="disp rot">0,70 €</div></div></div>
  <div class="slot">Münzen hierher ziehen</div></div></div>
 <div class="lbl" style="margin:6px 8px -4px">Dein Geldbeutel</div>
 <div class="ablage glass">{beutel}</div></div>''' + kosmo('Fast geschafft! Es fehlen noch 70 Cent.', o)


def s_spar(o):
    return hud(o, 'back') + f'''<div class="main col spar">
 <div class="sparziel glass"><div class="row2"><span>Sparziel · Neue Rakete</span><span>6,20 € / 10,00 €</span></div><div class="track"><i style="width:62%"></i></div></div>
 <div class="arena">
  <svg class="bahn" viewBox="0 0 400 300" preserveAspectRatio="none"><path d="M40 270 C140 20 260 20 330 120" stroke="#fff" stroke-width="5" stroke-dasharray="2 16" stroke-linecap="round" fill="none" opacity=".6"/></svg>
  <div class="fly">{coin('e2', 1.1)}</div>
  <img src="assets/schwein.svg" class="pig">
  <div class="fuell glass"><i style="height:62%"></i></div>
 </div>
 <div class="lbl" style="margin:0 8px -6px">Wirf die Münze in den Schlitz</div>
 <div class="ablage glass"><div class="stk">{coin('e1', 1.0)}</div><div class="stk">{coin('c50', 1.0)}</div><div class="stk">{coin('c20', 1.0)}</div><div class="stk big-no">{coin('e2', 1.25)}</div></div></div>''' + \
        kosmo('Die große Münze passt heute nicht ins Ziel. Nimm die kleinen!', o)


def s_bank(o):
    sack = ''.join(f'<div class="stk">{coin(c, 1.0)}</div>' for c in ['e2', 'e1', 'c50', 'c20']) + f'<div class="stk">{schein(10, 160)}</div>'
    return hud(o, 'back') + f'''<div class="main col bank">
 <div class="bankszene" style="background:linear-gradient(160deg,#FF8DBE,#FF4F93)"><div class="ortname">Bank</div>
  <img src="assets/schwein.svg" class="pig2"><div class="konto"><div class="lbl">Dein Kontostand</div><div class="disp">6,20 €</div>
  <div class="track"><i style="width:62%"></i></div><div class="small">Sparziel · 10,00 €</div></div></div>
 <div class="lbl" style="margin:0 8px -6px">Geldsack · zieh Geld ins Sparschwein</div>
 <div class="ablage glass">{sack}</div></div>''' + kosmo('Jeder Cent zählt! Dein Schwein freut sich.', o)


def s_ankleide(o):
    kt = lambda titel, sub, lock, on, kid: (
        f'<div class="otile {"on" if on else ""} {"lock" if lock else ""}"><div class="oimg">{kid}</div><b>{titel}</b><span>{sub}</span>'
        f'{"<div class=lk>" + ICO_LOCK + "</div>" if lock else ""}</div>')
    kh = 104
    tiles = (kt('Ohne', 'Kein Zubehör', False, False, kidsvg('zipfel', 'oval', '#C1553B', '#9C7BD8', (), kh, True)) +
             kt('Zauberhut', 'Ab Level 2', False, True, kidsvg('zipfel', 'oval', '#C1553B', '#9C7BD8', ('hut',), kh, True)) +
             kt('Kappe', 'Ab 6 Sternen', False, False, kidsvg('zipfel', 'oval', '#C1553B', '#9C7BD8', ('kappe',), kh, True)) +
             kt('Sternbrille', 'Ab 12 Sternen', True, False, kidsvg('zipfel', 'oval', '#C1553B', '#9C7BD8', ('brille',), kh, True)))
    return hud(o, 'back') + f'''<div class="main row">
 <div class="stage glass"><div class="halo"></div>{kidsvg('zipfel', 'oval', '#C1553B', '#9C7BD8', ('hut',), 440 if o == 'L' else 320)}<div class="plate"></div><div class="sname">Vorschau Zauberhut</div></div>
 <div class="panel glass"><h2>Deine Garderobe</h2><div class="lbl">Kopf</div><div class="otiles">{tiles}</div>
 <div class="cta">{ICO_CHECK}Anziehen</div></div></div>''' + kosmo('Der Zauberhut steht dir super! Sammle Sterne für mehr Teile.', o)


def s_belohnung(o):
    conf = ''.join(f'<i style="left:{x}%;top:{y}%;background:{c};transform:rotate({r}deg)"></i>' for x, y, c, r in [
        (8, 12, '#FF5E6C', 20), (22, 30, '#3FCF8E', -30), (34, 8, '#FFC23D', 40), (60, 10, '#4FA8FF', 15), (78, 24, '#FF8DBE', -20), (90, 12, '#FFE27A', 35),
        (14, 56, '#FFE27A', -40), (88, 52, '#3FCF8E', 25), (6, 80, '#4FA8FF', 10), (92, 80, '#FF5E6C', -15), (50, 6, '#FF8DBE', 30), (70, 70, '#FFC23D', -35)])
    return f'''<div class="confetti">{conf}</div>
<div class="main center">
 <div class="burst"></div>
 <div class="lvlup">LEVEL 4</div><h1>Juhu!</h1><p class="lead">Dein Sparziel ist erreicht!</p>
 <div class="trio">{img('stern', 190)}{img('pokal', 280)}{img('medaille', 190)}</div>
 <div class="rew glass"><div class="ic" style="background:linear-gradient(135deg,#FFE27A,#FFB21E)">{ICO_STAR}</div>+5 Sterne &nbsp;·&nbsp; neues Teil: Kappe</div>
 <div class="cta big">{ICO_HOME}Zurück zur Spielwelt</div></div>'''


SCREENS = [('01_charakter', s_start), ('02_welt', s_welt), ('03_ort_laden', s_laden), ('04_ort_stadt', s_stadt),
           ('05_spiel_zuordnen', s_zuordnen), ('06_spiel_sortieren', s_sortieren), ('07_spiel_bezahlen', s_bezahlen),
           ('08_spiel_sparen', s_spar), ('09_bank', s_bank), ('10_ankleide', s_ankleide), ('11_belohnung', s_belohnung)]

if __name__ == '__main__':
    only = sys.argv[1:] or None
    for name, fn in SCREENS:
        if only and not any(name.startswith(a) for a in only):
            continue
        for o, lab in (('L', 'quer'), ('P', 'hoch')):
            htmlp = os.path.join(HERE, f'{name}_{lab}.html')
            open(htmlp, 'w').write(page(o, fn(o)))
            W, H = (1280, 800) if o == 'L' else (800, 1280)
            png = os.path.join(OUT, f'{name}_{lab}.png')
            subprocess.run(['google-chrome', '--headless=new', '--no-sandbox', '--disable-gpu', '--hide-scrollbars',
                            f'--window-size={W},{H}', f'--screenshot={png}', f'file://{htmlp}'], capture_output=True)
            print('ok', png)
