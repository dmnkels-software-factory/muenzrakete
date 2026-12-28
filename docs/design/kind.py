import sys
def shade(hexc,f):
    h=hexc.lstrip('#'); r,g,b=[int(h[i:i+2],16) for i in (0,2,4)]
    if f<0: r,g,b=[int(c*(1+f)) for c in (r,g,b)]
    else: r,g,b=[int(c+(255-c)*f) for c in (r,g,b)]
    return f'#{r:02X}{g:02X}{b:02X}'
def kind(frisur='kurz',gesicht='rund',haar='#6B4226',anzug='#FF7A45',outfit=(),uid='a'):
    hd,hl=shade(haar,-.35),shade(haar,.35); ad,al=shade(anzug,-.3),shade(anzug,.45)
    haut,hautd='#F7D2B4','#E9AE8A'
    d=f'''<radialGradient id="sk{uid}" cx="40%" cy="35%" r="70%"><stop offset="0" stop-color="#FFE6D3"/><stop offset=".7" stop-color="{haut}"/><stop offset="1" stop-color="{hautd}"/></radialGradient>
<linearGradient id="su{uid}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{al}"/><stop offset=".5" stop-color="{anzug}"/><stop offset="1" stop-color="{ad}"/></linearGradient>
<linearGradient id="ha{uid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{hl}"/><stop offset=".6" stop-color="{haar}"/><stop offset="1" stop-color="{hd}"/></linearGradient>
<radialGradient id="ck{uid}" r="50%"><stop offset="0" stop-color="#FF7F9E" stop-opacity=".55"/><stop offset="1" stop-color="#FF7F9E" stop-opacity="0"/></radialGradient>
<radialGradient id="co{uid}" cx="35%" cy="30%" r="80%"><stop offset="0" stop-color="#FFF4B8"/><stop offset=".5" stop-color="#FFCB3D"/><stop offset="1" stop-color="#E89A00"/></radialGradient>'''
    kopf={'rund':'<ellipse cx="150" cy="128" rx="78" ry="76"/>','oval':'<ellipse cx="150" cy="130" rx="70" ry="84"/>',
          'eckig':'<rect x="74" y="56" width="152" height="148" rx="46"/>'}[gesicht]
    hinten={'kurz':'','lang':f'<path d="M66 120c-6 70 6 130 30 150h108c24-20 36-80 30-150z" fill="url(#ha{uid})"/>',
            'locken':''.join(f'<circle cx="{x}" cy="{y}" r="22" fill="url(#ha{uid})"/>' for x,y in [(76,150),(70,190),(224,150),(230,190),(86,226),(214,226)]),
            'zipfel':f'<path d="M70 118c-34 6-48 40-40 74 18-8 30-28 44-50z" fill="url(#ha{uid})"/><path d="M230 118c34 6 48 40 40 74-18-8-30-28-44-50z" fill="url(#ha{uid})"/><circle cx="60" cy="126" r="9" fill="{anzug}"/><circle cx="240" cy="126" r="9" fill="{anzug}"/>'}[frisur]
    vorn={'kurz':f'<path d="M72 128c-4-52 30-84 78-84s84 30 80 82c-14-20-34-34-60-36 6 10 8 18 6 26-22-18-52-28-80-24-10 10-18 22-24 36z" fill="url(#ha{uid})"/>',
          'lang':f'<path d="M70 132c-6-56 28-92 80-92s88 36 80 92c-18-30-44-48-80-50-36 2-62 20-80 50z" fill="url(#ha{uid})"/>',
          'locken':''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="url(#ha{uid})"/>' for x,y,r in [(90,90,26),(122,66,28),(158,58,30),(194,70,28),(218,98,24),(80,122,20),(222,128,20)]),
          'zipfel':f'<path d="M72 126c-4-50 30-82 78-82s82 32 78 82c-20-22-46-34-78-34s-58 12-78 34z" fill="url(#ha{uid})"/>'}[frisur]
    out=''
    if 'hut' in outfit: out+=f'<path d="M98 62 150-12l52 74q-52-16-104 0z" fill="#8B6CFF"/><path d="M98 62 150-12l14 60q-34-2-66 14z" fill="#B49CFF"/><circle cx="150" cy="-12" r="12" fill="#FFC23D"/><g fill="#FFE27A"><circle cx="138" cy="34" r="5"/><circle cx="166" cy="14" r="4"/><circle cx="172" cy="44" r="3.5"/></g><path d="M82 62q68-24 136 0l-2 12q-66-22-132 0z" fill="#6A4CFF"/>'
    if 'kappe' in outfit: out+=f'<path d="M76 92c4-40 36-60 74-60s70 20 74 60z" fill="#3D74C4"/><path d="M150 32v60" stroke="#2A57A0" stroke-width="3"/><path d="M78 90q72 18 144 0-4 12-22 16-50 8-100 0-18-4-22-16z" fill="#2A57A0"/><circle cx="150" cy="32" r="7" fill="#2A57A0"/>'
    brille='' if 'brille' not in outfit else '<g stroke="#2B1A4A" stroke-width="4" stroke-linejoin="round" fill="rgba(255,214,80,.45)"><polygon points="122.0,112.0 130.8,129.9 150.5,132.7 136.3,146.6 139.6,166.3 122.0,157.0 104.4,166.3 107.7,146.6 93.5,132.7 113.2,129.9"/><polygon points="178.0,112.0 186.8,129.9 206.5,132.7 192.3,146.6 195.6,166.3 178.0,157.0 160.4,166.3 163.7,146.6 149.5,132.7 169.2,129.9"/><path d="M140 136q10-6 20 0" fill="none"/></g>'
    g=f'''
<ellipse cx="150" cy="384" rx="86" ry="10" fill="rgba(43,26,74,.18)"/>
{hinten}
<!-- Beine/Stiefel -->
<rect x="104" y="318" width="38" height="58" rx="16" fill="url(#su{uid})"/><rect x="158" y="318" width="38" height="58" rx="16" fill="url(#su{uid})"/>
<path d="M98 360h50v14a10 10 0 0 1-10 10h-34a10 10 0 0 1-6-6z" fill="#F2F0FA"/><path d="M152 360h50v18a6 6 0 0 1-6 6h-34a10 10 0 0 1-10-10z" fill="#F2F0FA"/>
<!-- Arme -->
<path d="M90 236c-26 14-36 48-30 74" stroke="url(#su{uid})" stroke-width="30" stroke-linecap="round" fill="none"/>
<path d="M210 236c26 14 36 48 30 74" stroke="url(#su{uid})" stroke-width="30" stroke-linecap="round" fill="none"/>
<circle cx="60" cy="314" r="17" fill="#F2F0FA"/><circle cx="240" cy="314" r="17" fill="#F2F0FA"/>
<!-- Körper -->
<path d="M96 230c0-12 24-22 54-22s54 10 54 22l6 82c0 14-26 22-60 22s-60-8-60-22z" fill="url(#su{uid})"/>
<path d="M118 216h64l-6 16h-52z" fill="#F2F0FA"/>
<rect x="104" y="296" width="92" height="12" rx="6" fill="{ad}"/>
<circle cx="150" cy="262" r="20" fill="#fff" opacity=".9"/><circle cx="150" cy="262" r="15" fill="url(#co{uid})"/><text x="150" y="268" text-anchor="middle" font-family="Poppins" font-weight="700" font-size="16" fill="#A86800">€</text>
<path d="M108 244c2-10 10-18 18-20" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".45"/>
<!-- Hals/Kopf -->
<rect x="134" y="196" width="32" height="20" fill="{hautd}"/>
<g fill="url(#sk{uid})">{kopf}</g>
<ellipse cx="74" cy="138" rx="12" ry="16" fill="{hautd}"/><ellipse cx="226" cy="138" rx="12" ry="16" fill="{hautd}"/>
{vorn}
<!-- Gesicht -->
<ellipse cx="122" cy="142" rx="13" ry="16" fill="#2B1A4A"/><ellipse cx="178" cy="142" rx="13" ry="16" fill="#2B1A4A"/>
<ellipse cx="122" cy="146" rx="9" ry="10" fill="#5A3A8A"/><ellipse cx="178" cy="146" rx="9" ry="10" fill="#5A3A8A"/>
<circle cx="127" cy="135" r="5.5" fill="#fff"/><circle cx="183" cy="135" r="5.5" fill="#fff"/><circle cx="117" cy="150" r="2.4" fill="#fff"/><circle cx="173" cy="150" r="2.4" fill="#fff"/>
<path d="M106 118q14-8 28-2M166 116q14-6 28 2" stroke="{hd}" stroke-width="5" stroke-linecap="round" fill="none"/>
<ellipse cx="104" cy="170" rx="16" ry="10" fill="url(#ck{uid})"/><ellipse cx="196" cy="170" rx="16" ry="10" fill="url(#ck{uid})"/>
<path d="M146 160q4 4 8 0" stroke="{hautd}" stroke-width="4" stroke-linecap="round" fill="none"/>
<path d="M132 176q18 18 36 0q-18 6-36 0z" fill="#C2405E"/><path d="M140 182q10 6 20 0" stroke="#FF8FA8" stroke-width="4" stroke-linecap="round"/>
{brille}{out}'''
    return d,g
if __name__=='__main__':
    varianten=[('kurz','rund','#6B4226','#FF7A45',()),('zipfel','oval','#E7C86E','#9C7BD8',('hut',)),
               ('locken','rund','#3B3B46','#4FC3F7',('kappe',)),('lang','eckig','#C1553B','#66BB6A',('brille',))]
    defs=''; body=''
    for i,(f,ge,h,a,o) in enumerate(varianten):
        d,g=kind(f,ge,h,a,o,uid=str(i)); defs+=d; body+=f'<g transform="translate({i*300} 40)">{g}</g>'
    print(f'<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="440" viewBox="0 0 1200 440"><rect width="1200" height="440" fill="#F4F1FF"/><defs>{defs}</defs>{body}</svg>')
