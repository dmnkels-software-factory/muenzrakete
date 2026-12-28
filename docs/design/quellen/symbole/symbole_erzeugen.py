#!/usr/bin/env python3
"""Erzeugt die SVG-Quellen der Symbole (ersetzen die Material-Icons). Danach: ../assets_bauen.py"""
import os
DEFS='''<defs>
 <linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFE48A"/><stop offset="1" stop-color="#FFB21E"/></linearGradient>
 <linearGradient id="koralle" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FF9A86"/><stop offset="1" stop-color="#F0584A"/></linearGradient>
 <linearGradient id="violett" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#A994FF"/><stop offset="1" stop-color="#6A4CFF"/></linearGradient>
 <linearGradient id="blau" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#7FA2FF"/><stop offset="1" stop-color="#3A6BFF"/></linearGradient>
 <linearGradient id="mint" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9CF3CF"/><stop offset="1" stop-color="#3FCF8E"/></linearGradient>
 <linearGradient id="weiss" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#E6E0FA"/></linearGradient>
 <linearGradient id="holz" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#E7B27A"/><stop offset="1" stop-color="#B8723A"/></linearGradient>
 <linearGradient id="haut" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFE2BF"/><stop offset="1" stop-color="#F5B27A"/></linearGradient>
 <linearGradient id="rosa" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFA8CB"/><stop offset="1" stop-color="#F26A9E"/></linearGradient>
 <linearGradient id="silber" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#F2F0FA"/><stop offset="1" stop-color="#AFA8C8"/></linearGradient>
</defs>'''
D={'gold':'#D98A00','koralle':'#C9433A','violett':'#4B2FD0','blau':'#2A4FCC','mint':'#2A9E6A','weiss':'#B9B0DA','holz':'#8E5426','rosa':'#C94A7E','silber':'#8A82A8','haut':'#D48A55'}
GL='stroke="#fff" stroke-linecap="round" fill="none" opacity=".6"'
def dick(path, farbe, dy=2.5):
    """Form mit Materialdicke: dunkle Kopie darunter, Verlauf obenauf."""
    return f'<path d="{path}" fill="{D[farbe]}" transform="translate(0 {dy})"/><path d="{path}" fill="url(#{farbe})"/>'
STERN='M32 6.5l7.6 15.4 17 2.5-12.3 12 2.9 16.9L32 45.3l-15.2 8 2.9-16.9-12.3-12 17-2.5z'
PFEIL_R='M10 27h26V17.5c0-2.6 3.1-3.9 5-2.1l15.2 14.6c1.2 1.1 1.2 3 0 4.1L41 48.6c-1.9 1.8-5 .5-5-2.1V37H10c-2.8 0-5-2.2-5-5s2.2-5 5-5z'
S={}
S['stern']=dick(STERN,'gold')+f'<path d="M24 20l5-7" stroke-width="3.5" {GL}/>'
S['stern_leer']=f'<path d="{STERN}" fill="#8F86B8" fill-opacity=".45" transform="translate(0 2)"/><path d="{STERN}" fill="#C9C1E8" fill-opacity=".75"/>'
S['haus']=('<rect x="14" y="7" width="7" height="14" rx="2" fill="#C9433A"/>'
  +dick('M15 30h34v20a4 4 0 0 1-4 4H19a4 4 0 0 1-4-4z','weiss')
  +dick('M8.5 31.5 29.4 11.6a3.8 3.8 0 0 1 5.2 0l20.9 19.9c1.6 1.5.5 4.2-1.7 4.2H10.2c-2.2 0-3.3-2.7-1.7-4.2z','koralle')
  +'<path d="M27 54V44a5 5 0 0 1 10 0v10z" fill="url(#violett)"/><rect x="40" y="39" width="6" height="6" rx="1.5" fill="url(#gold)"/>'
  +f'<path d="M16 28l14-13" stroke-width="3" {GL}/>')
S['kleidung']=(dick('M22 8c2 5 6 7 10 7s8-2 10-7l13 6c1.6.8 2.2 2.7 1.4 4.3l-4 8c-.7 1.4-2.4 2-3.8 1.4L46 26v24a4 4 0 0 1-4 4H22a4 4 0 0 1-4-4V26l-2.6 1.7c-1.4.6-3.1 0-3.8-1.4l-4-8c-.8-1.6-.2-3.5 1.4-4.3z','violett')
  +'<path d="M32 30l2.6 5.3 5.8.8-4.2 4.1 1 5.8-5.2-2.7-5.2 2.7 1-5.8-4.2-4.1 5.8-.8z" fill="url(#gold)"/>'
  +f'<path d="M23 31v14" stroke-width="3" {GL}/>')
S['rakete']=('<g transform="rotate(40 32 32)">'
  +'<path d="M26 46c0 8 3 13 6 15 3-2 6-7 6-15z" fill="url(#gold)"/>'
  +dick('M19 40l-6 8c-1 1.4 0 3.2 1.7 3H22zM45 40l6 8c1 1.4 0 3.2-1.7 3H42z','koralle',1.5)
  +dick('M32 4c9 6 13 17 13 29v12a4 4 0 0 1-4 4H23a4 4 0 0 1-4-4V33c0-12 4-23 13-29z','weiss')
  +'<circle cx="32" cy="26" r="7" fill="#C9433A"/><circle cx="32" cy="26" r="5" fill="url(#blau)"/>'
  +f'<path d="M24 22c1-5 3-9 6-12" stroke-width="3" {GL}/></g>')
S['schloss']=('<path d="M20 30V21a12 12 0 0 1 24 0v9" fill="none" stroke="url(#silber)" stroke-width="7" stroke-linecap="round"/>'
  +dick('M14 32a4 4 0 0 1 4-4h28a4 4 0 0 1 4 4v18a4 4 0 0 1-4 4H18a4 4 0 0 1-4-4z','gold')
  +'<circle cx="32" cy="39" r="4.2" fill="#8A5A00"/><path d="M30.2 41h3.6l1 6h-5.6z" fill="#8A5A00"/>'
  +f'<path d="M19 33v12" stroke-width="3" {GL}/>')
S['haken']=(dick('M32 6a26 26 0 1 1 0 52 26 26 0 0 1 0-52z','mint')
  +'<path d="M19.5 32.5l8.5 8.5 16.5-17" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>'
  +f'<path d="M14 26c2-6 6-10 11-12" stroke-width="3" {GL}/>')
S['schere']=('<path d="M20 10l24 30M44 10 20 40" stroke="url(#silber)" stroke-width="7" stroke-linecap="round"/>'
  +'<path d="M20 10l24 30M44 10 20 40" stroke="#fff" stroke-opacity=".5" stroke-width="2" stroke-linecap="round" transform="translate(-1 -1)"/>'
  +'<circle cx="32" cy="25" r="2.6" fill="#8A82A8"/>'
  +'<circle cx="18" cy="47" r="9" fill="none" stroke="#C9433A" stroke-width="6" transform="translate(0 1.5)"/><circle cx="18" cy="47" r="9" fill="none" stroke="url(#koralle)" stroke-width="6"/>'
  +'<circle cx="46" cy="47" r="9" fill="none" stroke="#C9433A" stroke-width="6" transform="translate(0 1.5)"/><circle cx="46" cy="47" r="9" fill="none" stroke="url(#koralle)" stroke-width="6"/>')
S['gesicht']=(dick('M32 6a26 26 0 1 1 0 52 26 26 0 0 1 0-52z','gold')
  +'<ellipse cx="23" cy="27" rx="3.6" ry="4.6" fill="#4A3200"/><ellipse cx="41" cy="27" rx="3.6" ry="4.6" fill="#4A3200"/>'
  +'<circle cx="24.2" cy="25.4" r="1.3" fill="#fff"/><circle cx="42.2" cy="25.4" r="1.3" fill="#fff"/>'
  +'<ellipse cx="17" cy="37" rx="4.5" ry="3" fill="#FF7A8A" opacity=".55"/><ellipse cx="47" cy="37" rx="4.5" ry="3" fill="#FF7A8A" opacity=".55"/>'
  +'<path d="M22 38c5 6 15 6 20 0" fill="none" stroke="#4A3200" stroke-width="3.6" stroke-linecap="round"/>'
  +f'<path d="M13 24c2-6 6-10 11-12" stroke-width="3" {GL}/>')
S['pinsel']=('<g transform="rotate(40 32 32)">'
  +dick('M28.5 30h7v22a3.5 3.5 0 0 1-7 0z','holz',1.5)
  +'<rect x="27" y="23" width="10" height="9" rx="2" fill="url(#silber)"/>'
  +'<path d="M27 24c0-8 2-15 5-19 3 4 5 11 5 19z" fill="url(#violett)"/><path d="M29.5 21c0-5 1-10 2.5-13" stroke="#fff" stroke-opacity=".55" stroke-width="2" stroke-linecap="round" fill="none"/>'
  +'</g><circle cx="15" cy="15" r="5" fill="url(#rosa)"/><circle cx="12" cy="25" r="3" fill="url(#gold)"/>')
S['laden']=(dick('M12 28h40v22a4 4 0 0 1-4 4H16a4 4 0 0 1-4-4z','weiss')
  +'<rect x="35" y="36" width="11" height="18" rx="2.5" fill="url(#blau)"/><rect x="17" y="35" width="13" height="10" rx="2.5" fill="url(#blau)"/>'
  +'<path d="M9 14a4 4 0 0 1 4-4h38a4 4 0 0 1 4 4v8H9z" fill="url(#koralle)"/><path d="M18.2 10h9.2v12h-9.2zM36.6 10h9.2v12h-9.2z" fill="#fff"/>'
  +'<path d="M9 22h9.2a4.6 4.6 0 0 1-9.2 0z" fill="#F0584A"/><path d="M18.2 22h9.2a4.6 4.6 0 0 1-9.2 0z" fill="#F2EEFF"/><path d="M27.4 22h9.2a4.6 4.6 0 0 1-9.2 0z" fill="#F0584A"/><path d="M36.6 22h9.2a4.6 4.6 0 0 1-9.2 0z" fill="#F2EEFF"/><path d="M45.8 22H55a4.6 4.6 0 0 1-9.2 0z" fill="#F0584A"/>')
S['sparschwein']=('<path d="M21 46v7M43 46v7" stroke="#C94A7E" stroke-width="7" stroke-linecap="round"/>'
  +'<path d="M54 30c3-1 5 1 4 4" fill="none" stroke="#F26A9E" stroke-width="3" stroke-linecap="round"/>'
  +dick('M32 16c13 0 22 8 22 18s-9 16-22 16-22-6-22-16c0-3 1-6 3-9l-3-9c-.5-1.6 1-3 2.5-2.3L20 18c3.5-1.3 7.6-2 12-2z','rosa')
  +'<ellipse cx="11" cy="35" rx="5" ry="6" fill="#FF8CB8"/><circle cx="9.8" cy="33.5" r="1.2" fill="#B23E6B"/><circle cx="9.8" cy="37" r="1.2" fill="#B23E6B"/>'
  +'<circle cx="20" cy="29" r="2.4" fill="#5A1E3A"/><rect x="26" y="18.5" width="13" height="4" rx="2" fill="#B23E6B"/>'
  +'<circle cx="32.5" cy="11" r="7" fill="#D98A00"/><circle cx="32.5" cy="10" r="7" fill="url(#gold)"/>'
  +f'<path d="M30 26c4-3 10-4 14-3" stroke-width="3" {GL}/>')
S['kasse']=(dick('M8 40h48v10a4 4 0 0 1-4 4H12a4 4 0 0 1-4-4z','violett')
  +'<rect x="26" y="45" width="12" height="3.5" rx="1.75" fill="#3B2B78"/>'
  +dick('M14 18a4 4 0 0 1 4-4h28a4 4 0 0 1 4 4v22H14z','violett',1.5)
  +'<rect x="19" y="18" width="26" height="9" rx="2.5" fill="url(#mint)"/>'
  +'<g fill="#C9BDFF"><rect x="19" y="31" width="7" height="5" rx="1.5"/><rect x="28.5" y="31" width="7" height="5" rx="1.5"/><rect x="38" y="31" width="7" height="5" rx="1.5"/></g>'
  +'<circle cx="49" cy="10" r="6" fill="#D98A00"/><circle cx="49" cy="9" r="6" fill="url(#gold)"/>')
S['geschenk']=(dick('M12 28h40v22a4 4 0 0 1-4 4H16a4 4 0 0 1-4-4z','koralle')
  +dick('M9 22a3 3 0 0 1 3-3h40a3 3 0 0 1 3 3v6a2 2 0 0 1-2 2H11a2 2 0 0 1-2-2z','koralle',1.5)
  +'<rect x="28" y="19" width="8" height="35" fill="url(#gold)"/>'
  +'<path d="M32 19c-4-8-14-12-15-6-1 5 8 7 15 6zM32 19c4-8 14-12 15-6 1 5-8 7-15 6z" fill="url(#gold)"/><circle cx="32" cy="18.5" r="3.4" fill="#FFB21E"/>'
  +f'<path d="M16 34v14" stroke-width="3" {GL}/>')
S['tippen']=('<circle cx="27" cy="13" r="9" fill="none" stroke="#FFB21E" stroke-width="2.6" opacity=".7"/>'
  +dick('M23.5 13a3.5 3.5 0 0 1 7 0v17h1.5v-4a3.3 3.3 0 0 1 6.5 0v4.5a3.3 3.3 0 0 1 6.5 0v3a3.3 3.3 0 0 1 6.5 0V44c0 7-5.5 13-13 13h-3c-5 0-8-2.5-10.5-6.5L16.5 41c-1.7-2.8 1.8-5.8 4.3-3.7l2.7 2.4z','haut',1.5)
  +f'<path d="M27 14v12" stroke-width="2.6" {GL}/>')
S['sortieren']=('<rect x="6" y="54" width="52" height="4" rx="2" fill="#fff" fill-opacity=".3"/>'
  +''.join(f'<circle cx="{x}" cy="{54-r}" r="{r}" fill="#D98A00" transform="translate(0 1.6)"/><circle cx="{x}" cy="{54-r}" r="{r}" fill="url(#gold)"/><circle cx="{x}" cy="{54-r}" r="{r*0.68:.1f}" fill="none" stroke="#E8A41A" stroke-width="1.6"/>' for x,r in ((10,5),(25,8),(45,11.5))))
S['kiste']=(dick('M8 26h48v24a4 4 0 0 1-4 4H12a4 4 0 0 1-4-4z','holz')
  +'<path d="M8 36h48M8 45h48" stroke="#8E5426" stroke-opacity=".5" stroke-width="2"/>'
  +dick('M6 19a4 4 0 0 1 4-4h44a4 4 0 0 1 4 4v7H6z','holz',1.5)
  +'<rect x="27" y="22" width="10" height="8" rx="2" fill="url(#gold)"/>'
  +f'<path d="M12 19h18" stroke-width="2.6" {GL}/>')
S['aufwaerts']=(dick('M8 50l14-14 9 9 15-16-6-6c-1.4-1.4-.4-3.8 1.6-3.8H57a2 2 0 0 1 2 2v16.4c0 2-2.4 3-3.8 1.6l-5.7-5.7-16.4 17.4a4 4 0 0 1-5.7.1L22 47.5l-8.3 8.3c-1.6 1.6-4.1 1.6-5.7 0s-1.6-4.2 0-5.8z','mint'))
S['frage']=(dick('M32 6a26 26 0 1 1 0 52 26 26 0 0 1 0-52z','weiss')
  +'<text x="32" y="44" text-anchor="middle" font-family="Poppins" font-weight="700" font-size="34" fill="#6A4CFF">?</text>')
S['pfeil_rechts']=dick(PFEIL_R,'blau')+f'<path d="M11 31h22" stroke-width="2.6" {GL}/>'
S['pfeil_rechts_aktion']=dick(PFEIL_R,'koralle')+f'<path d="M11 31h22" stroke-width="2.6" {GL}/>'
S['pfeil_links']='<g transform="translate(64 0) scale(-1 1)">'+dick(PFEIL_R,'blau')+'</g>'+f'<path d="M31 31h22" stroke-width="2.6" {GL}/>'
S['pfeil_runter']='<g transform="rotate(90 32 32)">'+'<path d="'+PFEIL_R+'" fill="#2A4FCC" transform="translate(-2.5 0)"/><path d="'+PFEIL_R+'" fill="url(#blau)"/></g>'
S['play']=dick('M20 11.5c0-3.1 3.4-5 6-3.4l26 16.5c2.4 1.5 2.4 5.1 0 6.6L26 47.8c-2.6 1.6-6-.3-6-3.4z','weiss')
S['lautsprecher']=(dick('M8 25a3 3 0 0 1 3-3h8l11-9c2-1.6 5-.2 5 2.4v33.2c0 2.6-3 4-5 2.4l-11-9h-8a3 3 0 0 1-3-3z','weiss')
  +'<path d="M42 23c3 2.5 4.5 5.5 4.5 9s-1.5 6.5-4.5 9M48 16c5 4.3 8 9.7 8 16s-3 11.7-8 16" fill="none" stroke="url(#gold)" stroke-width="5" stroke-linecap="round"/>')
S['nochmal']=('<path d="M50 32a18 18 0 1 1-6.3-13.7" fill="none" stroke="#B9B0DA" stroke-width="8" stroke-linecap="round" transform="translate(0 2.5)"/>'
  +'<path d="M50 32a18 18 0 1 1-6.3-13.7" fill="none" stroke="url(#weiss)" stroke-width="8" stroke-linecap="round"/>'
  +dick('M38 8.5l14.5 2.2c1.6.3 2.2 2.2 1.1 3.4L43.4 25c-1.2 1.2-3.2.6-3.5-1L37 11c-.3-1.5 1-2.8 2.5-2.5z','weiss',2))
for n,body in S.items():
    open(f'{n}.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">\n<!-- Symbol „{n}“ (ersetzt ein Material-Icon) -->\n{DEFS}\n{body}\n</svg>\n')
print(len(S))
