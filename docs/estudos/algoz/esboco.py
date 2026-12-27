"""Folha de esboço da classe Algoz. Gera esboco.svg; o Chrome sem janela faz o PNG."""
import os
P=[]
def path(d,fill,stroke="#050506",w=2.2,extra=""): return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'
def line(d,c="#9aa0a8",w=1.6,o=.8): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'
GOLD="#8f7440"
def leg():
    o=path("M6 520 L74 520 C82 610 84 690 76 770 L70 800 L22 800 C14 720 6 640 6 560Z","url(#cloth)")
    o+=line("M30 560 C36 640 34 700 40 780",w=1.2,o=.4)+line("M56 560 C62 640 60 700 58 780",w=1.2,o=.35)
    # greva e bota
    o+=path("M18 742 C30 728 64 728 78 742 L80 800 C84 860 78 900 74 930 L26 930 C20 880 14 820 18 742Z","url(#plate)")
    o+=line("M30 748 C28 810 32 870 34 922",w=2.4,o=.75)+line("M20 790 L80 790 M22 845 L80 845",GOLD,2,.7)
    o+=path("M24 926 L76 926 C88 946 96 962 96 976 L20 976 C18 958 20 940 24 926Z","url(#plate)")+line("M30 950 C50 940 70 942 84 956",o=.6)
    return o
def coat_front():
    o=path("M8 470 L86 452 C104 560 134 700 158 872 L146 860 L140 890 L126 868 L116 898 L104 872 L92 890 C80 760 44 620 8 500Z","url(#coat)")
    o+=path("M8 500 C44 620 80 760 92 890 L82 884 C66 750 34 620 6 530Z","#3a0e12",w=1.4)
    for d in ("M40 480 C60 600 92 740 112 868","M62 474 C84 600 116 730 134 860","M80 470 C100 590 130 720 148 850"): o+=line(d,w=2.2,o=.45)
    o+=line("M26 490 C52 600 82 730 98 872",w=3,o=.65)
    return o
def coat_back():
    o=path("M0 452 L86 452 C104 560 134 700 160 880 L146 862 L138 896 L122 868 L108 902 L92 872 L76 900 L58 870 L40 894 L22 866 L8 886 L4 700 L0 600Z","url(#coat)")
    for a,b in ((14,16),(30,50),(48,84),(66,118),(80,146)): o+=line(f"M{a} 470 C{a+6} 600 {b-8} 740 {b} 862",w=2.4,o=.45)
    o+=line("M4 610 L6 880","#000",4,1)
    return o
def arm():
    o=path("M112 218 C150 226 168 262 176 312 C184 346 190 368 194 392 L150 404 C142 366 128 330 116 300Z","url(#coat)")
    for y in (256,284,314,346): o+=line(f"M{124+(y-256)*.25:.0f} {y+8} C{140+(y-256)*.2:.0f} {y+2} {156+(y-256)*.2:.0f} {y} {168+(y-256)*.2:.0f} {y-4}",w=2,o=.5)
    # ombreira em três lâminas
    for i,(dy,g) in enumerate(((44,0),(22,0),(0,1))):
        o+=path(f"M{92-i*4} {196+dy} C{118} {180+dy} {152-i*4} {190+dy} {170-i*7} {236+dy} C{150-i*4} {226+dy} {122} {224+dy} {96} {238+dy}Z","url(#plate)")
        o+=line(f"M{100} {200+dy} C{122} {190+dy} {146-i*4} {198+dy} {160-i*7} {224+dy}",w=2,o=.7)
    # manopla
    o+=path("M146 382 L200 370 C212 410 222 446 226 476 L176 490 C166 452 154 418 146 382Z","url(#plate)")
    o+=line("M168 384 C178 416 188 450 194 478",w=2.6,o=.8)+line("M150 394 L203 382 M172 476 L223 464",GOLD,2.6,.9)
    o+=path("M178 486 L226 474 C240 492 244 516 238 540 C230 562 206 566 192 552 C180 536 176 510 178 486Z","url(#plate)")
    for x,y in ((192,520),(207,518),(222,514)): o+=f'<circle cx="{x}" cy="{y}" r="7.5" fill="url(#stud)" stroke="#000"/>'
    o+=line("M194 540 C206 550 224 548 234 532",w=1.6,o=.6)
    return o
def chest():
    o=path("M0 176 L52 168 C92 176 120 196 124 226 C128 280 112 330 98 372 L92 462 L0 474Z","url(#coat)")
    for i,y in enumerate((206,252,298,342,384)):
        w=(98,106,100,92,86)[i]
        o+=path(f"M0 {y} C{w*.5:.0f} {y-6} {w*.85:.0f} {y-12} {w} {y-18} L{w-3} {y+34} C{w*.8:.0f} {y+42} {w*.4:.0f} {y+50} 0 {y+52}Z","url(#plate)")
        o+=line(f"M8 {y+6} C{w*.5:.0f} {y} {w*.8:.0f} {y-5} {w-8} {y-10}",w=2.4,o=.75)
        o+=f'<circle cx="{w-12}" cy="{y+16}" r="3" fill="{GOLD}"/>'
    return o
def back():
    o=path("M0 170 L52 168 C92 176 120 196 124 226 C128 280 112 330 98 372 L92 462 L0 474Z","url(#coat)")
    for a,b in ((36,22),(64,40),(92,66)): o+=line(f"M{a} 210 C{a+4} 300 {b+4} 380 {b} 450",w=2.2,o=.45)
    o+=path("M0 196 C40 196 70 200 92 212 C80 262 40 300 0 318Z","url(#plate)")+line("M10 206 C44 206 66 210 80 218",w=2.2,o=.7)
    return o
def belt():
    return path("M0 446 L94 432 L97 462 L0 480Z","#1d1512")+line("M4 452 L92 438",GOLD,1.8,.8)+f'<circle cx="60" cy="456" r="4" fill="{GOLD}"/>'
def head(front):
    o=path("M0 128 L44 122 C60 140 68 160 70 184 C44 200 20 206 0 208Z","url(#plate)")+line("M6 140 C26 138 40 136 48 136 M4 200 C26 198 48 192 64 182",GOLD,2.4,.9)
    o+=path("M0 26 C30 26 46 50 47 84 C48 112 40 136 26 150 L0 160Z","url(#helm)")
    if front:
        o+=line("M14 34 C32 46 38 66 38 92",w=3.4,o=.75)
        o+=path("M0 82 L34 74 L36 81 L6 92 L5 140 L0 142Z","#020202",w=1)
        o+=line("M0 74 L42 66",GOLD,3,.95)
        o+="".join(f'<circle cx="{x}" cy="{y}" r="2" fill="#000"/>' for x,y in ((16,112),(24,109),(16,122),(23,119),(15,132)))
    else:
        o+=line("M18 34 C36 50 40 80 34 120",w=2.6,o=.55)+line("M0 84 L46 78",GOLD,3,.9)
    return o
def both(s): return s+f'<g transform="scale(-1,1)">{s}</g>'
def figure(front):
    o='<ellipse cx="0" cy="978" rx="190" ry="20" fill="#000" opacity=".5"/>'
    if front:
        o+=f'<path d="M-84 470 L84 470 L146 870 L-146 870Z" fill="#0a0a0c"/>'
        o+=both(leg())+both(coat_front())+both(arm())+both(chest())+both(belt())
        o+=path("M-16 440 L16 440 L20 482 L0 498 L-20 482Z","url(#gold)")+line("M-8 452 L8 452 M0 452 L0 484","#2a1f0c",3,1)
        o+=line("M-60 474 C-40 520 -14 520 -6 492","#6f747c",5,.9)
    else:
        o+=both(leg())+both(coat_back())+both(arm())+both(back())+both(belt())
    return o+both(head(front))
def man(pts,x,y,extra=""):
    """boneco de gesto: listas de pontos com espessura"""
    o=f'<g transform="translate({x},{y})" stroke="#0b0b0d" fill="none" stroke-linecap="round" stroke-linejoin="round">'
    for w,d in pts:o+=f'<path d="{d}" stroke-width="{w}"/>'
    return o+extra+'</g>'
def helm(x,y):return f'<ellipse cx="{x}" cy="{y}" rx="13" ry="16" fill="#0b0b0d"/><path d="M{x-9} {y-3} L{x+10} {y-4}" stroke="{GOLD}" stroke-width="2.5"/>'
RED='stroke="#7c1a1f"'
foe=lambda x,y,r=0:f'<g transform="translate({x},{y}) rotate({r})" stroke="#85807a" stroke-width="10"><circle cx="0" cy="-62" r="9" fill="#85807a" stroke="none"/><path d="M0 -48 L0 -10 M0 -10 L-10 34 M0 -10 L12 34 M0 -44 L-20 -26 M0 -44 L20 -30"/></g>'
coat=lambda d:f'<path d="{d}" fill="#0b0b0d" stroke="none"/>'
S=[
("1","Passo Ausente","Some no lugar e reaparece atrás do alvo com um direto pesado.",
 man([(30,"M0 -58 L-6 -6"),(15,"M4 -56 L42 -56 L78 -58"),(14,"M-4 -56 L-28 -42 L-10 -28"),(17,"M-4 0 L30 22 L32 66"),(17,"M-8 0 L-34 30 L-62 66")],150,100,coat("M-18 -14 L10 -10 L16 30 L-50 52 L-78 30Z")+helm(6,-88)+foe(118,30,18)+f'<path d="M-130 -60 L-96 -60 M-140 -30 L-100 -30 M-130 0 L-98 0" {RED} stroke-width="4" stroke-dasharray="8 8"/>')),
("2","Portões Abertos","Base baixa e as duas palmas para os lados: joga longe quem cerca.",
 man([(32,"M0 -44 L0 4"),(15,"M0 -44 L46 -44 L86 -46"),(15,"M0 -44 L-46 -44 L-86 -46"),(18,"M4 6 L46 20 L50 66"),(18,"M-4 6 L-46 20 L-50 66")],150,100,coat("M-18 -6 L18 -6 L62 44 L30 34 L0 48 L-30 34 L-62 44Z")+helm(0,-74)+foe(124,26,26)+foe(-124,26,-26))),
("3","Ida e Volta","Gancho que ergue o alvo; ele surge do outro lado e o soca no ar.",
 man([(30,"M0 -56 L-4 -6"),(15,"M4 -54 L34 -66 L52 -98"),(14,"M-4 -54 L-26 -38 L-8 -26"),(17,"M-2 0 L24 28 L22 66"),(17,"M-8 0 L-30 30 L-46 66")],110,100,coat("M-18 -12 L12 -10 L18 34 L-42 48 L-60 26Z")+helm(4,-86)+foe(120,-34,60)+f'<path d="M60 -110 C90 -130 130 -120 150 -80 M150 -80 L136 -90 M150 -80 L154 -98" {RED} stroke-width="4"/>')),
("4","Sentença (ultimate)","Desaparece no céu e cai com o punho: cratera, onda de choque e raio.",
 man([(32,"M0 -20 L-10 22"),(16,"M8 -20 L34 10 L38 60"),(15,"M-8 -20 L-44 -40 L-66 -66"),(18,"M-10 26 L-40 38 L-34 66"),(18,"M-4 26 L22 38 L4 66")],150,100,coat("M-24 10 L6 14 L-20 50 L-80 6 L-66 -20Z")+helm(14,-46)+f'<path d="M40 66 L70 52 M40 66 L92 70 M40 66 L-10 78 M40 66 L64 86" stroke="#0b0b0d" stroke-width="4"/><path d="M44 50 L60 0 L46 -4 L66 -110" {RED} stroke-width="5"/>')),
]
o='''<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1180" viewBox="0 0 1920 1180"><defs>
<linearGradient id="coat" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#2c2d31"/><stop offset=".45" stop-color="#141417"/><stop offset="1" stop-color="#070708"/></linearGradient>
<linearGradient id="cloth" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#17171a"/><stop offset=".5" stop-color="#26272b"/><stop offset="1" stop-color="#0c0c0e"/></linearGradient>
<linearGradient id="plate" x1="0" y1="0" x2=".7" y2="1"><stop offset="0" stop-color="#5b6068"/><stop offset=".3" stop-color="#2b2d32"/><stop offset="1" stop-color="#0c0c0f"/></linearGradient>
<linearGradient id="helm" x1="0" y1="0" x2="1" y2=".6"><stop offset="0" stop-color="#4b5058"/><stop offset=".55" stop-color="#222428"/><stop offset="1" stop-color="#0a0a0c"/></linearGradient>
<radialGradient id="stud" cx=".35" cy=".3"><stop offset="0" stop-color="#a5abb4"/><stop offset="1" stop-color="#17181b"/></radialGradient>
<linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#c4a15a"/><stop offset="1" stop-color="#5a4420"/></linearGradient>
<radialGradient id="paper" cx=".35" cy=".4" r=".9"><stop offset="0" stop-color="#cfc8ba"/><stop offset="1" stop-color="#948b7b"/></radialGradient>
<filter id="hand" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency=".03" numOctaves="3" seed="4"/><feDisplacementMap in="SourceGraphic" scale="5"/></filter>
<filter id="grain"><feTurbulence type="fractalNoise" baseFrequency=".8" numOctaves="2"/><feColorMatrix values="0 0 0 0 .1  0 0 0 0 .09  0 0 0 0 .08  0 0 0 .35 -.08"/></filter></defs>
<rect width="1920" height="1180" fill="url(#paper)"/><rect width="1920" height="1180" filter="url(#grain)"/>'''
T=lambda x,y,s,t,w=400,c="#1a1714":f'<text x="{x}" y="{y}" font-family="Georgia" font-size="{s}" font-weight="{w}" fill="{c}">{t}</text>'
o+=T(60,84,58,"ALGOZ",700)+T(62,120,24,"classe corpo a corpo, sem arma: punho, presença e silêncio")
o+=f'<g filter="url(#hand)"><g transform="translate(330,160) scale(.98)">{figure(True)}</g><g transform="translate(890,160) scale(.98)">{figure(False)}</g></g>'
o+=T(300,1160,22,"frente")+T(862,1160,22,"costas")
def note(x,y,x2,y2,t):return f'<path d="M{x} {y} L{x2} {y2}" stroke="#5a1418" stroke-width="2"/>'+T(x2+6 if x2>x else x2,y2+6,20,t,400,"#5a1418")
o+=note(372,236,470,196,"elmo fechado, visor em T")+note(425,470,500,392,"couraça em lâminas")+note(548,700,566,752,"manopla")+note(425,960,520,1078,"forro vinho")
for i,(n,name,txt,g) in enumerate(S):
    y=60+i*272
    o+=f'<rect x="1180" y="{y}" width="700" height="250" fill="#e2dccf" opacity=".55" stroke="#5a5146"/><g filter="url(#hand)" transform="translate(1190,{y+58}) scale(1)">{g}</g>'
    o+=T(1545,y+60,28,f"{n}. {name}",700)
    ws=txt.split();ln="";k=0
    for w in ws+[None]:
        if w is None or len(ln)+len(w)>27:
            o+=T(1545,y+98+k*28,21,ln.strip());ln="";k+=1
        if w:ln+=" "+w
o+="</svg>"
d=os.path.dirname(os.path.abspath(__file__))
open(d+"/esboco.svg","w",encoding="utf-8").write(o)
