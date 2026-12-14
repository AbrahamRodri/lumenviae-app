#!/usr/bin/env python3
# Preview generator for the new store art: writes one HTML page per asset.
import json, os, html, math

OUT = os.path.dirname(os.path.abspath(__file__))
FONTS = """
@font-face{font-family:Cinzel;src:url(a/Cinzel-Regular.ttf);font-weight:400}
@font-face{font-family:Cinzel;src:url(a/Cinzel-SemiBold.ttf);font-weight:600}
@font-face{font-family:Garamond;src:url(a/EBGaramond-Regular.ttf);font-weight:400}
@font-face{font-family:Garamond;src:url(a/EBGaramond-Medium.ttf);font-weight:500}
@font-face{font-family:Garamond;src:url(a/EBGaramond-Italic.ttf);font-weight:400;font-style:italic}
@font-face{font-family:Garamond;src:url(a/EBGaramond-MediumItalic.ttf);font-weight:500;font-style:italic}
*{margin:0;padding:0;box-sizing:border-box}
:root{--gold:#E3BC5B;--goldl:#F3D89A;--cream:#F6F1E4;--sec:#8B8BA5;--soft:#C9B98F;--bg:#0A0A15;--deep:#050509}
body{background:var(--deep);overflow:hidden;-webkit-font-smoothing:antialiased}
"""

STATUS = """<div class="sb"><span>9:41</span><span class="isl"></span><span class="ic">
<svg width="70" height="26" viewBox="0 0 70 26"><g fill="#fff"><rect x="0" y="16" width="8" height="10" rx="2"/><rect x="12" y="11" width="8" height="15" rx="2"/><rect x="24" y="6" width="8" height="20" rx="2"/><rect x="36" y="0" width="8" height="26" rx="2"/></g></svg>
<svg width="38" height="28" viewBox="0 0 38 28"><path fill="#fff" d="M19 26l-6-7a9 9 0 0 1 12 0zM8 14l-4-5a23 23 0 0 1 30 0l-4 5a17 17 0 0 0-22 0z"/></svg>
<svg width="60" height="28" viewBox="0 0 60 28"><rect x="1" y="1" width="50" height="26" rx="8" fill="none" stroke="#fff" stroke-opacity=".45" stroke-width="2"/><rect x="5" y="5" width="42" height="18" rx="5" fill="#fff"/><rect x="54" y="9" width="4" height="10" rx="2" fill="#fff" fill-opacity=".45"/></svg>
</span></div>"""


def phone(img, w, status, extra=""):
    """An iPhone 17 Pro Max drawn to scale, outer width w px."""
    rim = w * 0.011          # titanium band
    bez = w * 0.017          # black border round the glass
    R = w * 0.145            # outer corner
    h = w * 874 / 402 * (1 - 2 * 0.028) + 2 * (rim + bez)
    sw = w - 2 * (rim + bez)
    sh = sw * 874 / 402
    h = sh + 2 * (rim + bez)
    def btn(side, top, ln):
        x = f"left:{-w*0.006:.1f}px" if side == "l" else f"right:{-w*0.006:.1f}px"
        return f'<i class="btn" style="{x};top:{h*top:.0f}px;height:{h*ln:.0f}px;width:{w*0.012:.1f}px"></i>'
    buttons = btn("l", .165, .032) + btn("l", .225, .058) + btn("l", .30, .058) + btn("r", .26, .095)
    return f"""<div class="ph" style="width:{w}px;height:{h:.0f}px;border-radius:{R:.0f}px;--ps:{w/1000};--pw:{w}px">{buttons}{extra}
<div class="rim" style="border-radius:{R:.0f}px"></div>
<div class="bz" style="inset:{rim:.1f}px;border-radius:{R-rim:.0f}px"></div>
<div class="scr" style="left:{rim+bez:.1f}px;top:{rim+bez:.1f}px;width:{sw:.1f}px;height:{sh:.1f}px;border-radius:{R-rim-bez:.0f}px"><img src="a/{img}">{STATUS if status else ('<i class="isl2"></i>' if img.startswith('r_') else '')}
<b class="gl"></b></div></div>"""


PHONE_CSS = """
.ph{position:absolute;box-shadow:0 60px 130px rgba(0,0,0,.8),0 20px 40px rgba(0,0,0,.55),0 0 170px rgba(227,188,91,.10)}
.ph .rim{position:absolute;inset:0;background:linear-gradient(115deg,#b9b4ac 0%,#7c7872 12%,#4a4743 34%,#6f6b66 55%,#3d3b38 78%,#a9a49c 100%);
 box-shadow:inset 0 0 0 1px rgba(255,255,255,.28),inset 0 0 6px rgba(0,0,0,.6)}
.ph .bz{position:absolute;background:#050506;box-shadow:inset 0 0 0 1px rgba(255,255,255,.06)}
.ph .btn{position:absolute;border-radius:3px;background:linear-gradient(90deg,#8d8983,#4a4743);box-shadow:0 0 0 1px rgba(0,0,0,.5)}
.scr{position:absolute;overflow:hidden;background:#000}
.scr img{width:100%;height:100%;object-fit:cover;object-position:top;display:block}
.scr .isl2{position:absolute;left:50%;top:1.45%;width:30%;height:3.9%;transform:translateX(-50%);background:#000;border-radius:999px}
.scr .gl{position:absolute;inset:0;background:linear-gradient(118deg,rgba(255,255,255,.07) 0%,rgba(255,255,255,0) 26%);pointer-events:none}
.sb{position:absolute;left:0;right:0;top:0;height:6.4%;display:flex;align-items:center;justify-content:space-between;padding:0 8.5% 0 12%;
 font:600 calc(var(--pw)*0.042) -apple-system,"SF Pro Text","Helvetica Neue",Arial,sans-serif;color:#fff}
.sb .isl{position:absolute;left:50%;top:22%;width:30%;height:48%;transform:translateX(-50%);background:#000;border-radius:999px}
.sb .ic{display:flex;gap:calc(var(--pw)*0.012);align-items:center;transform:scale(var(--ps));transform-origin:right center}
"""


def shot(name, painting, pos, kicker, line1, line2, sub, screen, status, callout=None, hero=False, bright=0.5, size="cover", under="", over="", css="", tilt=None, halo=False, layout="top", pw=1010, fan=None):
    W, H = 1320, 2868
    top = 900 if not hero else 1010
    if fan:
        top = 1230
    co = ""
    if callout:
        c = callout
        co = f"""<div class="co" style="left:{c['x']}px;top:{c['y']}px;width:{c['w']}px;height:{c['h']}px">
<img src="a/{c.get('img', screen)}" style="width:{c['iw']}px;left:{-c['ix']}px;top:{-c['iy']}px"></div>"""
    if halo:
        hx, hy = W // 2, top + 620
        rays = "".join(
            f'<line x1="{hx + 560*math.cos(a):.0f}" y1="{hy + 560*math.sin(a):.0f}" x2="{hx + (730 if i % 2 else 650)*math.cos(a):.0f}" y2="{hy + (730 if i % 2 else 650)*math.sin(a):.0f}" stroke="rgba(243,216,154,{.4 if i % 2 else .22})" stroke-width="{3 if i % 2 else 2}"/>'
            for i in range(72) for a in [2*math.pi*i/72])
        glow = f"""<div style="position:absolute;left:{hx-1000}px;top:{hy-1000}px;width:2000px;height:2000px;
background:radial-gradient(circle,rgba(243,216,154,.50) 0%,rgba(227,188,91,.26) 28%,rgba(227,188,91,.09) 50%,rgba(227,188,91,0) 68%);mix-blend-mode:screen"></div>"""
        nimbus = ""
        if halo == "rays":
            N = 144
            wedges = ""
            for i in range(N):
                a = 2*math.pi*i/N
                long = i % 6 == 0
                mid = i % 2 == 0
                r1 = 640
                r2 = 1080 if long else (930 if mid else 820)
                hw = (0.0052 if long else 0.0030)   # half-width in radians at the base
                x1, y1 = hx + r1*math.cos(a-hw), hy + r1*math.sin(a-hw)
                x2, y2 = hx + r1*math.cos(a+hw), hy + r1*math.sin(a+hw)
                x3, y3 = hx + r2*math.cos(a), hy + r2*math.sin(a)
                wedges += f'<path d="M{x1:.1f} {y1:.1f} L{x3:.1f} {y3:.1f} L{x2:.1f} {y2:.1f}Z" opacity="{1 if long else (.7 if mid else .45)}"/>'
            dots = "".join(f'<circle cx="{hx+612*math.cos(2*math.pi*k/96):.1f}" cy="{hy+612*math.sin(2*math.pi*k/96):.1f}" r="4.5"/>' for k in range(96))
            nimbus = f"""<svg style="position:absolute;left:0;top:0;mix-blend-mode:screen;-webkit-mask-image:linear-gradient(180deg,transparent 960px,#000 1300px)" width="{W}" height="{H}">
<defs><radialGradient id="rg" gradientUnits="userSpaceOnUse" cx="{hx}" cy="{hy}" r="1080">
<stop offset=".58" stop-color="#F3D89A" stop-opacity=".95"/><stop offset=".78" stop-color="#E3BC5B" stop-opacity=".45"/><stop offset="1" stop-color="#E3BC5B" stop-opacity="0"/></radialGradient>
<filter id="soft"><feGaussianBlur stdDeviation="1.1"/></filter><filter id="bloom"><feGaussianBlur stdDeviation="14"/></filter></defs>
<g fill="url(#rg)" filter="url(#bloom)" opacity=".55">{wedges}</g>
<g fill="url(#rg)" filter="url(#soft)">{wedges}</g>
<g fill="none" stroke="#F3D89A"><circle cx="{hx}" cy="{hy}" r="630" stroke-width="3" opacity=".9"/><circle cx="{hx}" cy="{hy}" r="594" stroke-width="1.5" opacity=".7"/><circle cx="{hx}" cy="{hy}" r="586" stroke-width="5" opacity=".5"/></g>
<g fill="#F3D89A" opacity=".85">{dots}</g></svg>"""
        under = glow + nimbus + under
    if fan:
        cards = ""
        angs = [-27, -9.5, 9.5, 27]
        for (img, label, posn), ang in zip(fan, angs):
            cards += f"""<div class="hc" style="transform:rotate({ang}deg);background-image:url(a/{img});background-position:{posn}"><span>{label}</span></div>"""
        under += f'<div class="fan" style="left:{W//2}px;top:{top+1330}px">{cards}</div>'
        css += """.fan{position:absolute;width:0;height:0}
.hc{position:absolute;left:-270px;top:-1500px;width:540px;height:800px;transform-origin:50% 1500px;border-radius:30px;background-size:cover;
 box-shadow:0 0 0 2px rgba(243,216,154,.85),0 0 0 10px rgba(10,10,21,.85),0 0 0 12px rgba(227,188,91,.45),0 40px 90px rgba(0,0,0,.8);overflow:hidden}
.hc::after{content:"";position:absolute;inset:0;background:linear-gradient(180deg,rgba(5,5,9,.55) 0%,rgba(5,5,9,0) 30%,rgba(5,5,9,0) 70%,rgba(5,5,9,.5))}
.hc span{position:absolute;z-index:1;left:0;right:0;top:44px;text-align:center;font:400 34px Cinzel;letter-spacing:9px;padding-left:9px;color:#F3D89A;text-shadow:0 2px 12px #000}
"""
    if tilt:
        css += f".ph{{transform:perspective(3400px) rotateY({tilt*3.2}deg) rotateX(7deg) rotateZ({tilt}deg);transform-origin:50% 30%;box-shadow:{-tilt*14}px 90px 160px rgba(0,0,0,.85),0 0 200px rgba(227,188,91,.16)}}"
    if layout == "bottom":
        css += """.ph{top:-330px}.t{top:1960px}.art{top:1050px;height:1818px;-webkit-mask-image:linear-gradient(0deg,#000 0%,#000 35%,rgba(0,0,0,.6) 65%,transparent 95%)}
.veil{background:radial-gradient(ellipse 90% 30% at 50% 78%,rgba(10,10,21,.6),rgba(10,10,21,0) 70%)}"""
    mark = ""
    if hero:
        mark = """<img class="sym" src="a/symbol-gold.svg">"""
    page = f"""<!doctype html><html><head><meta charset="utf-8"><style>{FONTS}{PHONE_CSS}
body{{width:{W}px;height:{H}px;position:relative;background:linear-gradient(180deg,#0A0A15 0%,#07070f 55%,#050509 100%)}}
.art{{position:absolute;left:0;top:0;width:100%;height:1750px;background:url(a/{painting}) {pos}/{size} no-repeat;
 filter:brightness({bright}) saturate(.92) contrast(1.05);
 -webkit-mask-image:linear-gradient(180deg,#000 0%,#000 30%,rgba(0,0,0,.55) 60%,transparent 92%)}}
.veil{{position:absolute;inset:0;background:radial-gradient(ellipse 85% 55% at 50% 16%,rgba(10,10,21,.55),rgba(10,10,21,0) 70%),
 linear-gradient(180deg,rgba(5,5,9,.55) 0%,rgba(5,5,9,0) 22%)}}
.frame{{position:absolute;inset:34px;border:2px solid rgba(227,188,91,.22);border-radius:22px;pointer-events:none}}
.t{{position:absolute;left:0;right:0;top:{'250' if hero else '205'}px;text-align:center;color:var(--cream)}}
.k{{display:inline-flex;align-items:center;gap:26px;font:400 34px Cinzel;letter-spacing:11px;color:var(--gold);text-transform:uppercase;padding-left:11px}}
.k i{{display:block;width:90px;height:2px;background:linear-gradient(90deg,transparent,rgba(227,188,91,.8))}}
.k i:last-child{{transform:scaleX(-1)}}
h1{{margin-top:40px;font:500 {'150' if hero else '138'}px/1.0 Garamond;letter-spacing:-1px;text-shadow:0 4px 40px rgba(0,0,0,.6)}}
h1 em{{display:block;font-style:italic;font-weight:400;background:linear-gradient(180deg,#F3D89A,#E3BC5B);-webkit-background-clip:text;color:transparent;padding:0 20px}}
p.s{{margin:34px auto 0;font:400 46px/1.3 Garamond;color:#d9d2c0;max-width:1000px;text-shadow:0 2px 20px rgba(0,0,0,.8)}}
.sym{{display:block;width:120px;margin:0 auto 46px;filter:drop-shadow(0 0 40px rgba(227,188,91,.45))}}
.pw{{--pw:{pw}px}}
.ph{{left:{(W-pw)//2}px;top:{top}px}}
.co{{position:absolute;overflow:hidden;border-radius:26px;box-shadow:0 0 0 2px rgba(227,188,91,.45),0 40px 90px rgba(0,0,0,.8);background:#0A0A15}}
.co img{{position:absolute}}
{css}</style></head><body>
<div class="art"></div><div class="veil"></div>
<div class="t">{mark}<div class="k"><i></i>{html.escape(kicker)}<i></i></div>
<h1>{html.escape(line1)}<em>{html.escape(line2)}</em></h1><p class="s">{html.escape(sub)}</p></div>
{under}<div class="pw">{phone(screen, pw, status)}</div>{co}{over}
<div class="frame"></div>
</body></html>"""
    open(f"{OUT}/{name}.html", "w").write(page)
    return name, W, H


def before(name, line1, line2, sub, screen, status):
    """The current frame.swift layout, redrawn in HTML for comparison."""
    W, H = 1320, 2868
    page = f"""<!doctype html><html><head><meta charset="utf-8"><style>{FONTS}{PHONE_CSS}
body{{width:{W}px;height:{H}px;position:relative;background:linear-gradient(180deg,#151530 0%,#151530 17%,#0C0C1A 49%,#050509 75%,#050509)}}
.l{{position:absolute;left:0;right:0;text-align:center;font:400 152px Garamond;color:#F6F1E4;line-height:1}}
.s{{position:absolute;left:0;right:0;text-align:center;font:400 60px Garamond;color:#C9B98F;line-height:1}}
.old{{position:absolute;left:179px;top:741px;width:962px;height:2025px;border-radius:140px;padding:32px;
 background:linear-gradient(135deg,#8A898C,#4A4A4E 35%,#6E6D70 70%,#3E3E42);box-shadow:0 30px 90px rgba(0,0,0,.6)}}
.old .in{{width:100%;height:100%;border-radius:112px;overflow:hidden;background:#000;position:relative;--pw:898px;--ps:.9}}
.old img{{width:100%;display:block}}
</style></head><body>
<div class="l" style="top:{272-118}px">{html.escape(line1)}</div>
<div class="l" style="top:{445-118}px">{html.escape(line2)}</div>
<div class="s" style="top:{563-47}px">{html.escape(sub)}</div>
<div class="old"><div class="in"><img src="a/{screen}">{STATUS if status else ''}</div></div>
</body></html>"""
    open(f"{OUT}/{name}.html", "w").write(page)
    return name, W, H


def banner(name, W, H, body_css, body):
    page = f"""<!doctype html><html><head><meta charset="utf-8"><style>{FONTS}{PHONE_CSS}
body{{width:{W}px;height:{H}px;position:relative;background:#050509}}
{body_css}</style></head><body>{body}</body></html>"""
    open(f"{OUT}/{name}.html", "w").write(page)
    return name, W, H


jobs = []
# Before: the current scenes.txt words over the frame.swift layout
jobs.append(before("b01", "Pray the Rosary", "with meditations", "A short reading on each mystery", "s_homeMysteries.png", True))
jobs.append(before("b02", "Count beads", "on the screen", "Swipe down for the next bead", "c3-beads.jpg", False))
jobs.append(before("b05", "152 Catholic", "prayers", "In English and Latin", "c7-prayers.jpg", False))
jobs.append(before("b06", "Gregorian", "chant", "104 chants with sheet music", "s_top.png", True))

# After
jobs.append(shot("n01", "joyful_annunciation.jpg", "center 22%", "Lumen Viae", "The Holy Rosary,", "prayed every day",
                 "Today's mysteries, ready when you are", "s_homeMysteries.png", True, hero=True, bright=.55, halo=True))
jobs.append(shot("n01r", "joyful_annunciation.jpg", "center 22%", "Lumen Viae", "The Holy Rosary,", "prayed every day",
                 "Today's mysteries, ready when you are", "s_homeMysteries.png", True, hero=True, halo=True, pw=800, bright=.42, fan=[("joyful_visitation.jpg","JOYFUL","50% 20%"),("luminous_transfiguration.jpg","LUMINOUS","50% 15%"),("sorrowful_crucifixion.jpg","SORROWFUL","50% 10%"),("glorious_coronation.jpg","GLORIOUS","50% 15%")]))
jobs.append(shot("n02", "glorious_assumption.jpg", "center 30%", "Prayed aloud", "Every prayer", "said with you",
                 "The beads follow the voice, bead by bead", "r_en_02.jpg", False, tilt=-4))
jobs.append(shot("n04", "feast_all_saints.jpg", "center 55%", "Gregorian chant", "Sing with", "the Church",
                 "104 chants, the score following the voice", "r_en_04.jpg", False, size="auto 135%",
                 callout=dict(x=60, y=1502, w=1200, h=400, iw=1310, ix=55, iy=838)))
jobs.append(shot("n05", "feast_annunciation.jpg", "center 35%", "The Prayer Book", "The prayers", "of the Church",
                 "Over 160 prayers, in English and Latin", "r_en_05.jpg", False, layout="bottom", bright=.75, callout=dict(x=60, y=200, w=1200, h=200, iw=1200, ix=0, iy=640)))
jobs.append(shot("n07", "mary_virgin_in_prayer.jpg", "center 25%", "Learn by heart", "Learn a chant", "line by line",
                 "Listen, read along, sing along, then on your own", "r_en_07.jpg", False, tilt=4, bright=.7))

import math
# Words of the saints: a manuscript leaf with the saint's own words
leaf_css = """
.q{position:absolute;left:60px;top:2180px;width:1200px;padding:70px 90px 64px 96px;border-radius:26px;
 background:linear-gradient(180deg,#17172A,#0F0F1C);box-shadow:0 0 0 2px rgba(227,188,91,.45),0 40px 90px rgba(0,0,0,.8)}
.q .m{position:absolute;left:70px;top:-18px;font:400 260px/1 Garamond;color:#E3BC5B;opacity:.9}
.q .k2{font:400 26px Cinzel;letter-spacing:8px;color:#E3BC5B;margin-left:150px;margin-bottom:34px}
.q p{font:italic 400 58px/1.34 Garamond;color:#F6F1E4}
.q .by{margin-top:44px;display:flex;align-items:center;gap:24px;font:400 28px Cinzel;letter-spacing:7px;color:#C9B98F}
.q .by i{width:80px;height:2px;background:linear-gradient(90deg,#E3BC5B,transparent)}
"""
leaf = """<div class="q"><div class="m">&ldquo;</div><div class="k2">THE CARRYING OF THE CROSS</div>
<p>Any cross would be easy to bear if we could only tailor it to fit ourselves.</p>
<div class="by"><i></i>BLESSED FULTON J. SHEEN</div></div>"""
jobs.append(shot("n03", "sorrowful_carrying.jpg", "center 15%", "Meditations", "Words of", "the saints",
                 "A short reading for each mystery, read or heard", "r_en_03b.jpg", False, bright=.72, over=leaf, css=leaf_css))

# Mass and the Hours: the eight hours on an arc, and today's rows lifted out
hours = ["Matins", "Lauds", "Prime", "Terce", "Sext", "None", "Vespers", "Compline"]
arc = '<svg class="arc" width="1320" height="1000" viewBox="0 0 1320 1000">'
arc += '<path d="M80 890 Q660 640 1240 890" fill="none" stroke="rgba(227,188,91,.55)" stroke-width="3"/>'
for i, hname in enumerate(hours):
    t = i / 7
    x = (1-t)**2*80 + 2*(1-t)*t*660 + t*t*1240
    y = (1-t)**2*890 + 2*(1-t)*t*640 + t*t*890
    now = i == 3
    if now:
        arc += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="34" fill="rgba(227,188,91,.18)"/><circle cx="{x:.0f}" cy="{y:.0f}" r="20" fill="#F3D89A"/>'
    else:
        arc += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="12" fill="#0A0A15" stroke="#E3BC5B" stroke-width="3"/>'
    arc += f'<text x="{x:.0f}" y="{y-44:.0f}" text-anchor="middle" font-family="Cinzel" font-size="{30 if now else 25}" letter-spacing="4" fill="{"#F3D89A" if now else "#cfc3a0"}">{hname.upper()}</text>'
arc += '</svg>'
arc_css = ".arc{position:absolute;left:0;top:0;filter:drop-shadow(0 4px 14px rgba(0,0,0,.9))}"
jobs.append(shot("n06", "mass_lamb_of_god.jpg", "center 8%", "Mass and the Hours", "Pray with", "the whole Church",
                 "The 1962 Missal and the Divine Office, each day", "r_en_06a.jpg", False, bright=.62, under=arc, css=arc_css + ".lab{position:absolute;left:50%;top:2146px;transform:translateX(-50%);padding:10px 34px 10px 42px;border-radius:999px;background:#0A0A15;box-shadow:0 0 0 2px rgba(227,188,91,.6);font:400 26px Cinzel;letter-spacing:8px;color:#F3D89A;white-space:nowrap}", over='<div class="lab">TODAY&#39;S MASS</div>',
                 callout=dict(x=60, y=2170, w=1200, h=330, iw=1200, ix=0, iy=280, img='r_en_06b.jpg')))

# A Rosary of chant: a gold rosary round the phone, the sung prayers lifted out
beads = '<path d="M70 720 Q660 900 1250 720" fill="none" stroke="rgba(227,188,91,.5)" stroke-width="3"/>'
for i in range(12):
    t = i / 11
    x = (1-t)**2*70 + 2*(1-t)*t*660 + t*t*1250
    y = (1-t)**2*720 + 2*(1-t)*t*900 + t*t*720
    r = 24 if i in (0, 11) else 15
    beads += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r}" fill="url(#bd)" stroke="rgba(60,40,10,.6)" stroke-width="1.5"/>'
ros = f"""<svg class="ros" width="1320" height="1000" viewBox="0 0 1320 1000"><defs>
<radialGradient id="bd" cx="35%" cy="30%" r="75%"><stop offset="0" stop-color="#FFF1C4"/><stop offset=".45" stop-color="#E3BC5B"/><stop offset="1" stop-color="#6b4a12"/></radialGradient></defs>{beads}</svg>"""
ros_css = ".ros{position:absolute;left:0;top:0;filter:drop-shadow(0 0 22px rgba(227,188,91,.4)) drop-shadow(0 8px 16px rgba(0,0,0,.8))}"
sung_css = ros_css + """
.sg{position:absolute;left:60px;top:2090px;width:1200px;padding:64px 76px 60px;border-radius:30px;
 background:linear-gradient(180deg,#1B1B30,#0F0F1C);box-shadow:0 0 0 2px rgba(227,188,91,.5),0 40px 90px rgba(0,0,0,.85),0 0 120px rgba(227,188,91,.12)}
.sg .top{display:flex;align-items:center;gap:44px}
.sg .pl{flex:none;width:150px;height:150px;border-radius:50%;background:linear-gradient(160deg,#F3D89A,#E3BC5B);display:flex;align-items:center;justify-content:center;
 box-shadow:0 0 60px rgba(227,188,91,.5)}
.sg .pl::after{content:"";margin-left:12px;border-left:46px solid #15151f;border-top:30px solid transparent;border-bottom:30px solid transparent}
.sg .kk{font:400 26px Cinzel;letter-spacing:8px;color:#E3BC5B}
.sg .ti{margin-top:10px;font:400 84px/1.05 Cinzel;color:#F6F1E4;letter-spacing:2px}
.sg .su{margin-top:8px;font:italic 400 46px Garamond;color:#C9B98F}
.sg .bd{margin-top:54px;display:flex;align-items:center;justify-content:space-between;position:relative}
.sg .bd::before{content:"";position:absolute;left:10px;right:10px;top:50%;height:2px;background:rgba(227,188,91,.4)}
.sg .bd span{position:relative;width:34px;height:34px;border-radius:50%;background:#0F0F1C;box-shadow:inset 0 0 0 3px rgba(227,188,91,.7)}
.sg .bd span.big{width:54px;height:54px}
.sg .bd span.on{background:radial-gradient(circle at 35% 30%,#FFF1C4,#E3BC5B 50%,#6b4a12);box-shadow:0 0 26px rgba(227,188,91,.7)}
"""
sung = """<div class="sg"><div class="top"><div class="pl"></div><div><div class="kk">NOW SINGING</div>
<div class="ti">Ave Maria</div><div class="su">Hail Mary, sung in Latin</div></div></div>
<div class="bd"><span class="on big"></span><span class="on"></span><span class="on"></span><span class="on"></span><span class=""></span><span class=""></span><span class=""></span><span class=""></span><span class=""></span><span class=""></span><span class=""></span></div></div>"""
jobs.append(shot("n08", "feast_our_lady_of_the_rosary.jpg", "center 30%", "Sung in Latin", "A Rosary", "of chant",
                 "Every prayer of the Rosary, sung", "r_en_08.jpg", False, bright=.6, size="auto 120%", under=ros, over=sung, css=sung_css))

# The hero without a phone: the mysteries fanned out, the authors beneath
AU = [("St. Augustine", "augustine", "280%", "57% 13%"), ("St. John Chrysostom", "chrysostom", "250%", "27% 64%"),
      ("St. Thomas Aquinas", "aquinas", "220%", "50% 22%"), ("St. Ignatius of Loyola", "ignatius", "290%", "34% 5%"),
      ("Ven. Mary of Agreda", "agreda", "270%", "60% 6%"), ("St. Alphonsus Liguori", "liguori", "165%", "40% 6%"),
      ("Bl. Anne Catherine Emmerich", "emmerich", "230%", "60% 14%"), ("Dom Prosper Gu&eacute;ranger", "gueranger", "175%", "50% 28%"),
      ("Fr. Frederick Faber", "faber", "185%", "50% 22%"), ("St. John Henry Newman", "newman", "290%", "50% 9%"),
      ("Bl. Fulton J. Sheen", "sheen", "125%", "30% 10%")]


def hero_cards(name, variant, lang_words, labs=None, names=None):
    W, H = 1320, 2868
    kicker, l1, l2, sub = lang_words
    fan = [("luminous_transfiguration.jpg", "LUMINOUS", "50% 15%"), ("joyful_annunciation.jpg", "JOYFUL", "100% 26%"),
           ("sorrowful_crucifixion.jpg", "SORROWFUL", "50% 10%"), ("glorious_coronation.jpg", "GLORIOUS", "50% 15%")]
    if labs: fan = [(f[0], l, f[2]) for f, l in zip(fan, labs)]
    cards = "".join(f'<div class="hc" style="transform:rotate({a}deg);background-image:url(a/{img});background-position:{p}"><span>{lab}</span></div>'
                    for (img, lab, p), a in zip(fan, [-25.5, -8.8, 7.8, 25]))
    def face(a, extra=""):
        return f'<b style="background-image:url(a/au_{a[1]}.jpg);background-size:{a[2]};background-position:{a[3]};{extra}"></b>'
    if variant == "rows":
        au = '<div class="au"><div class="row">' + "".join(f'<div class="md">{face(a)}<span>{a[0]}</span></div>' for a in AU) + '</div></div>'
    elif variant == "arc":
        au = '<div class="arcw">'
        n = len(AU)
        for k, a in enumerate(AU):
            t = (k - (n-1)/2) / ((n-1)/2)          # -1..1
            x = 660 + t*520
            y = 2130 + 210*(t*t)                   # the middle highest, like the fan
            big = 188
            au += f'<div class="am" style="left:{x-big/2:.0f}px;top:{y:.0f}px;width:{big:.0f}px;height:{big:.0f}px;z-index:{k}">{face(a)}</div>'
        au += '</div>'
    else:
        core = [("St. Augustine", "augustine", "190%", "60% 9%"), ("St. Thomas Aquinas", "aquinas", "150%", "50% 13%"),
                ("Bl. Fulton J. Sheen", "sheen", "100%", "50% 0%"), ("St. Alphonsus Liguori", "liguori", "128%", "42% 3%"),
                ("Bl. Anne Catherine Emmerich", "emmerich", "150%", "66% 9%")]
        if names: core = [(n,)+c[1:] for n, c in zip(names, core)]
        au = '<div class="shelf">'
        for k, a in enumerate(core):
            t = k - 2
            x = 660 + t*250
            y = 2075 + 22*abs(t)**1.5
            au += f'<div class="pc" style="left:{x-131:.0f}px;top:{y:.0f}px;transform:rotate({t*3}deg);z-index:{5-abs(t)}">{face(a)}<span>{a[0]}</span></div>'
        au += '</div>'
    page = f"""<!doctype html><html><head><meta charset="utf-8"><style>{FONTS}
body{{width:{W}px;height:{H}px;position:relative;background:linear-gradient(180deg,#0A0A15 0%,#07070f 55%,#050509 100%)}}
.art{{position:absolute;left:0;top:0;width:100%;height:1750px;background:url(a/joyful_nativity.jpg) center 55%/cover no-repeat;filter:brightness(.6) saturate(.9);
 -webkit-mask-image:linear-gradient(180deg,#000 0%,#000 30%,rgba(0,0,0,.55) 60%,transparent 92%)}}
.glow{{position:absolute;left:-340px;top:560px;width:2000px;height:2000px;background:radial-gradient(circle,rgba(243,216,154,.42) 0%,rgba(227,188,91,.2) 30%,rgba(227,188,91,.06) 52%,rgba(227,188,91,0) 68%);mix-blend-mode:screen}}
.glow2{{position:absolute;left:-340px;top:1500px;width:2000px;height:1500px;background:radial-gradient(ellipse,rgba(227,188,91,.16) 0%,rgba(227,188,91,0) 62%);mix-blend-mode:screen}}
.frame{{position:absolute;inset:34px;border:2px solid rgba(227,188,91,.22);border-radius:22px}}
.t{{position:absolute;left:0;right:0;top:215px;text-align:center;color:var(--cream)}}
.sym{{display:block;width:112px;margin:0 auto 40px;filter:drop-shadow(0 0 40px rgba(227,188,91,.45))}}
.k{{display:inline-flex;align-items:center;gap:26px;font:400 34px Cinzel;letter-spacing:11px;color:var(--gold);padding-left:11px}}
.k i{{display:block;width:90px;height:2px;background:linear-gradient(90deg,transparent,rgba(227,188,91,.8))}}
.k i:last-child{{transform:scaleX(-1)}}
h1{{margin-top:36px;font:500 146px/1.0 Garamond;letter-spacing:-1px;text-shadow:0 4px 40px rgba(0,0,0,.6)}}
h1 em{{display:block;font-style:italic;font-weight:400;background:linear-gradient(180deg,#F3D89A,#E3BC5B);-webkit-background-clip:text;color:transparent;padding:0 20px}}
p.s{{margin:30px auto 0;font:400 46px/1.3 Garamond;color:#d9d2c0}}
.fan{{position:absolute;left:660px;top:2640px;width:0;height:0}}
.hc{{position:absolute;left:-300px;top:-1660px;width:600px;height:890px;transform-origin:50% 1660px;border-radius:32px;background-size:cover;
 box-shadow:0 0 0 2px rgba(243,216,154,.9),0 0 0 11px rgba(10,10,21,.9),0 0 0 13px rgba(227,188,91,.5),0 40px 90px rgba(0,0,0,.8);overflow:hidden}}
.hc::after{{content:"";position:absolute;inset:0;background:linear-gradient(180deg,rgba(5,5,9,.6) 0%,rgba(5,5,9,0) 28%,rgba(5,5,9,0) 72%,rgba(5,5,9,.5))}}
.hc span{{position:absolute;z-index:1;left:0;right:0;top:46px;text-align:center;font:400 36px Cinzel;letter-spacing:10px;padding-left:10px;color:#F3D89A;text-shadow:0 2px 12px #000}}
.base{{position:absolute;left:0;right:0;top:1720px;bottom:0;background:linear-gradient(180deg,rgba(5,5,9,0) 0%,rgba(5,5,9,.93) 16%,#050509 30%)}}
b{{display:block;background-repeat:no-repeat}}
.au{{position:absolute;left:0;right:0;top:2000px;text-align:center}}
.row{{margin:0 auto;display:flex;flex-wrap:wrap;justify-content:center;gap:56px 10px;width:1240px}}
.md{{width:198px;text-align:center}}
.md b{{width:176px;height:176px;margin:0 auto;border-radius:50%;
 box-shadow:0 0 0 3px #E3BC5B,0 0 0 9px #0A0A15,0 0 0 11px rgba(227,188,91,.45),0 20px 40px rgba(0,0,0,.7),0 0 60px rgba(227,188,91,.18)}}
.md span{{display:block;margin-top:24px;font:400 21px/1.3 Cinzel;letter-spacing:2px;color:#d9d2c0}}
.am{{position:absolute}}
.am b{{width:100%;height:100%;border-radius:50%;box-shadow:0 0 0 3px #E3BC5B,0 0 0 10px #07070f,0 0 0 12px rgba(227,188,91,.5),0 24px 50px rgba(0,0,0,.8),0 0 70px rgba(227,188,91,.22)}}
.pc{{position:absolute;width:262px;height:420px;border-radius:22px;overflow:hidden;
 box-shadow:0 0 0 2px rgba(243,216,154,.9),0 0 0 7px rgba(10,10,21,.9),0 0 0 9px rgba(227,188,91,.5),0 24px 50px rgba(0,0,0,.8)}}
.pc b{{position:absolute;inset:0}}
.pc::after{{content:"";position:absolute;inset:0;background:linear-gradient(180deg,rgba(5,5,9,0) 50%,rgba(5,5,9,.92) 88%)}}
.pc span{{position:absolute;z-index:1;left:16px;right:16px;bottom:24px;text-align:center;font:400 19px/1.25 Cinzel;letter-spacing:1px;color:#F3D89A}}
</style></head><body>
<div class="art"></div><div class="glow"></div>
<div class="t"><img class="sym" src="a/symbol-gold.svg"><div class="k"><i></i>{kicker}<i></i></div>
<h1>{l1}<em>{l2}</em></h1><p class="s">{sub}</p></div>
<div class="fan">{cards}</div><div class="base"></div><div class="glow2"></div>{au}
<div class="frame"></div></body></html>"""
    open(f"{OUT}/{name}.html", "w").write(page)
    return name, W, H


HW = ("LUMEN VIAE", "The Holy Rosary,", "with the saints", "Their meditations on every mystery")
jobs.append(hero_cards("h1-rows", "rows", HW))
jobs.append(hero_cards("h2-arc", "arc", HW))
jobs.append(hero_cards("h3-cards", "cards", HW))

# Play Store feature graphic 1024x500
fg_css = """
.art{position:absolute;inset:0;background:url(a/joyful_annunciation.jpg) 100% 25%/122% auto;filter:brightness(.88) saturate(.95)}
.glow{position:absolute;inset:0;background:linear-gradient(90deg,rgba(5,5,9,.95) 0%,rgba(5,5,9,.82) 28%,rgba(5,5,9,.3) 55%,rgba(5,5,9,0) 75%),
 linear-gradient(0deg,rgba(5,5,9,.5),transparent 30%)}
.t{position:absolute;left:40px;width:560px;top:0;bottom:0;display:flex;flex-direction:column;justify-content:center;align-items:center;text-align:center}
.sym{width:78px;margin-bottom:22px;filter:drop-shadow(0 0 24px rgba(227,188,91,.5))}
.w{font:400 58px Cinzel;letter-spacing:10px;padding-left:10px;color:#F3D89A;line-height:1;white-space:nowrap}
.r{display:flex;align-items:center;gap:16px;margin-top:20px;font:italic 400 32px Garamond;color:#F6F1E4}
.r i{width:64px;height:2px;background:linear-gradient(90deg,transparent,#E3BC5B)}
.r i:last-child{transform:scaleX(-1)}
.s{margin-top:20px;font:400 24px/1.35 Garamond;color:#cfc8b6}
.ph{right:56px;top:32px;transform:rotate(4deg)}
"""
def fg(w):
    return f"""<div class="art"></div><div class="glow"></div>
<div class="t"><img class="sym" src="a/symbol-gold.svg"><div class="w">LUMEN VIAE</div>
<div class="r"><i></i>Light of the Way<i></i></div><div class="s">The Rosary, chant and the prayers<br>of the Church, prayed every day</div></div>
<div style="--pw:{w}px">{phone('c1-player.jpg', w, False)}</div>"""

fg_body = fg(200)
jobs.append(banner("feature-1024x500", 1024, 500, fg_css, fg_body))

# App Store promotional / In-App Event art 1920x1080
pr_css = """
.art{position:absolute;inset:0;background:url(a/feast_annunciation.jpg) 50% 40%/cover;filter:brightness(.42) saturate(.9);}
.veil{position:absolute;inset:0;background:linear-gradient(90deg,rgba(5,5,9,.92) 0%,rgba(5,5,9,.6) 42%,rgba(5,5,9,.1) 75%),
 radial-gradient(ellipse 60% 60% at 75% 55%,rgba(227,188,91,.12),transparent 70%)}
.frame{position:absolute;inset:28px;border:2px solid rgba(227,188,91,.25);border-radius:18px}
.t{position:absolute;left:90px;top:0;bottom:0;display:flex;flex-direction:column;justify-content:center;align-items:center;text-align:center;width:1020px}
.sym{width:130px;margin-bottom:40px;filter:drop-shadow(0 0 30px rgba(227,188,91,.5))}
.w{font:400 96px Cinzel;letter-spacing:16px;padding-left:16px;white-space:nowrap;color:#F3D89A;line-height:1}
.r{display:flex;align-items:center;gap:24px;margin-top:34px;font:italic 400 58px Garamond;color:#F6F1E4}
.r i{width:110px;height:2px;background:linear-gradient(90deg,transparent,#E3BC5B)}
.r i:last-child{transform:scaleX(-1)}
.s{margin-top:40px;font:400 40px/1.4 Garamond;color:#d6cfbd}
.p1{position:absolute;left:1150px;top:150px;--pw:390px}
.p2{position:absolute;left:1440px;top:250px;--pw:390px}
.p1 .ph,.p2 .ph{position:relative}
"""
pr_body = f"""<div class="art"></div><div class="veil"></div><div class="frame"></div>
<div class="t"><img class="sym" src="a/symbol-gold.svg"><div class="w">LUMEN VIAE</div>
<div class="r"><i></i>Light of the Way<i></i></div><div class="s">Pray the Rosary with the saints,<br>sing the Church's chant, keep the Hours.</div></div>
<div class="p1">{phone('s_homeMysteries.png', 390, True)}</div><div class="p2">{phone('c1-player.jpg', 390, False)}</div>"""
jobs.append(banner("promo-1920x1080", 1920, 1080, pr_css, pr_body))

# Website / social share card 1200x630
og_css = fg_css.replace("width:640px", "width:760px").replace("left:40px;width:560px", "left:50px;width:640px") + ".ph{right:70px;top:40px}"
og_body = fg(252)
jobs.append(banner("og-1200x630", 1200, 630, og_css, og_body))

# ---- Spanish set ----
jobs.append(hero_cards("e01", "cards", ("LUMEN VIAE", "El Santo Rosario,", "con los santos", "Sus meditaciones sobre cada misterio"),
    labs=["LUMINOSOS", "GOZOSOS", "DOLOROSOS", "GLORIOSOS"],
    names=["San Agust&iacute;n", "Santo Tom&aacute;s de Aquino", "Beato Fulton J. Sheen", "San Alfonso Mar&iacute;a de Ligorio", "Beata Ana Catalina Emmerick"]))
jobs.append(shot("e02", "glorious_assumption.jpg", "center 30%", "Rezado en voz alta", "Cada oración", "rezada contigo",
                 "Las cuentas siguen la voz, una a una", "r_es_02.jpg", False, tilt=-4))
jobs.append(shot("e03", "sorrowful_carrying.jpg", "center 15%", "Meditaciones", "Palabras de", "los santos",
                 "Una lectura breve para cada misterio", "r_es_03a.jpg", False, bright=.72))
jobs.append(shot("e04", "feast_all_saints.jpg", "center 55%", "Canto gregoriano", "Canta con", "la Iglesia",
                 "104 cantos, con la partitura que sigue la voz", "r_es_04.jpg", False, size="auto 135%",
                 callout=dict(x=60, y=1502, w=1200, h=400, iw=1310, ix=55, iy=838)))
jobs.append(shot("e05", "feast_annunciation.jpg", "center 35%", "Libro de oraciones", "Las oraciones", "de la Iglesia",
                 "Más de 160 oraciones, en español y latín", "r_es_05.jpg", False, layout="bottom", bright=.75, callout=dict(x=60, y=200, w=1200, h=200, iw=1200, ix=0, iy=640)))
arc_es = arc
for a, b in zip(hours, ["Maitines", "Laudes", "Prima", "Tercia", "Sexta", "Nona", "Vísperas", "Completas"]):
    arc_es = arc_es.replace(">" + a.upper() + "<", ">" + b.upper().replace("&IACUTE;", "Í") + "<")
jobs.append(shot("e06", "mass_lamb_of_god.jpg", "center 8%", "La Misa y las Horas", "Reza con", "toda la Iglesia",
                 "El Misal de 1962 y el Oficio Divino, cada día", "r_es_06a.jpg", False, bright=.62, under=arc_es, css=arc_css))
jobs.append(shot("e07", "mary_virgin_in_prayer.jpg", "center 25%", "Aprender de memoria", "Aprende un canto", "línea por línea",
                 "Escucha, lee y canta a la par, y luego por tu cuenta", "r_es_07.jpg", False, tilt=4, bright=.7))
sung_es = sung.replace("NOW SINGING", "CANTANDO AHORA").replace("Hail Mary, sung in Latin", "El Avemaría, cantada en latín")
jobs.append(shot("e08", "feast_our_lady_of_the_rosary.jpg", "center 30%", "Cantado en latín", "Un Rosario", "cantado",
                 "Todas las oraciones del Rosario, cantadas", "r_es_08.jpg", False, bright=.6, size="auto 120%", under=ros, over=sung_es, css=sung_css))

# ---- App Store creative assets (iOS 27): product page header, search results, universal ----
def creative(name, W, H, sx, sy, sw, sh, words, labs, screen, guide=False):
    """One lockup (card fan, headline, phone), the same proportions of the width on every asset, centred on Apple's safe area."""
    kicker, l1, l2, sub = words
    cx, cy = sx + sw/2, sy + sh/2
    u = 0.0335*W/168                                   # headline 3.35% of the width
    pw = 0.150*W; ph_h = pw*2.12
    cw = 0.142*W; ch = cw*1.48; R = cw*2.6
    off = 0.315*W                                      # fan and phone the same distance from the centre
    fx, px = cx - off, cx + off
    fy = cy - ch*0.47
    fan = [("luminous_transfiguration.jpg", "50% 15%"), ("joyful_annunciation.jpg", "100% 26%"),
           ("sorrowful_crucifixion.jpg", "50% 10%"), ("glorious_coronation.jpg", "50% 15%")]
    cards = "".join(f'<div class="hc" style="transform:rotate({a}deg);background-image:url(a/{f[0]});background-position:{f[1]}"><span>{l}</span></div>'
                    for f, l, a in zip(fan, labs, [-14.5, -4.9, 4.7, 14.3]))
    # the painting full-bleed: the angels of the Nativity over the headline
    bw = 1.18*W; bh = bw*1600/1054
    by = cy - 0.150*bh                                 # the angels' band (15% down the painting) on the lockup's centre line
    by = min(0, max(H - bh, by))
    css = f"""
.art{{position:absolute;left:{W-bw:.0f}px;top:{by:.0f}px;width:{bw:.0f}px;height:{bh:.0f}px;background:url(a/joyful_nativity.jpg) 0 0/100% 100%;filter:brightness(.55) saturate(.95)}}
.veil{{position:absolute;inset:0;background:radial-gradient(ellipse {0.24*W:.0f}px {0.15*W:.0f}px at {cx:.0f}px {cy:.0f}px,rgba(5,5,9,.93) 0%,rgba(5,5,9,.78) 55%,rgba(5,5,9,0) 100%),
 linear-gradient(180deg,rgba(5,5,9,.25),rgba(5,5,9,.05) 35%,rgba(5,5,9,.55))}}
.t{{position:absolute;left:{cx-0.14*W:.0f}px;top:{cy-0.1*W:.0f}px;width:{0.28*W:.0f}px;height:{0.2*W:.0f}px;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;color:#F6F1E4}}
.sym{{width:{84*u:.0f}px;margin-bottom:{22*u:.0f}px;filter:drop-shadow(0 0 {30*u:.0f}px rgba(227,188,91,.5))}}
.k{{display:inline-flex;align-items:center;gap:{26*u:.0f}px;font:400 {34*u:.0f}px Cinzel;letter-spacing:{11*u:.0f}px;color:#E3BC5B;padding-left:{11*u:.0f}px}}
.k i{{display:block;width:{90*u:.0f}px;height:{max(2,2*u):.0f}px;background:linear-gradient(90deg,transparent,rgba(227,188,91,.8))}}
.k i:last-child{{transform:scaleX(-1)}}
h1{{margin-top:{20*u:.0f}px;font:500 {168*u:.0f}px/1.0 Garamond;letter-spacing:-1px;white-space:nowrap;text-shadow:0 4px 40px rgba(0,0,0,.8)}}
h1 em{{display:block;font-style:italic;font-weight:400;background:linear-gradient(180deg,#F3D89A,#E3BC5B);-webkit-background-clip:text;color:transparent;padding:0 20px}}
p.s{{margin-top:{24*u:.0f}px;font:400 {50*u:.0f}px/1.3 Garamond;color:#e4ddca;white-space:nowrap;text-shadow:0 2px 20px rgba(0,0,0,.9)}}
.fan{{position:absolute;left:{fx:.0f}px;top:{fy+R:.0f}px;width:0;height:0}}
.hc{{position:absolute;left:{-cw/2:.0f}px;top:{-R:.0f}px;width:{cw:.0f}px;height:{ch:.0f}px;transform-origin:50% {R:.0f}px;border-radius:{cw*.053:.0f}px;background-size:cover;
 box-shadow:0 0 0 {cw*.004:.1f}px rgba(243,216,154,.9),0 0 0 {cw*.018:.1f}px rgba(10,10,21,.9),0 0 0 {cw*.022:.1f}px rgba(227,188,91,.5),0 {cw*.07:.0f}px {cw*.15:.0f}px rgba(0,0,0,.8);overflow:hidden}}
.hc::after{{content:"";position:absolute;inset:0;background:linear-gradient(180deg,rgba(5,5,9,.6) 0%,rgba(5,5,9,0) 28%,rgba(5,5,9,0) 72%,rgba(5,5,9,.5))}}
.hc span{{position:absolute;z-index:1;left:0;right:0;top:{cw*.075:.0f}px;text-align:center;font:400 {cw*.058:.0f}px Cinzel;letter-spacing:{cw*.016:.0f}px;color:#F3D89A;text-shadow:0 2px 12px #000}}
.pp{{position:absolute;left:{px-pw/2:.0f}px;top:{cy-ph_h/2:.0f}px}}
.pp .ph{{position:relative}}
.g{{position:absolute;left:{sx}px;top:{sy}px;width:{sw}px;height:{sh}px;outline:{max(4,W/600):.0f}px dashed #ff3bd4;background:rgba(255,59,212,.06)}}
"""
    body = f"""<div class="art"></div><div class="veil"></div>
<div class="fan">{cards}</div><div class="pp">{phone(screen, round(pw), False)}</div>
<div class="t"><img class="sym" src="a/symbol-gold.svg"><div class="k"><i></i>{kicker}<i></i></div><h1>{l1}<em>{l2}</em></h1><p class="s">{sub}</p></div>
{'<div class="g"></div>' if guide else ''}"""
    return banner(name, W, H, css, body)

CW = {"en": (("LUMEN VIAE", "The Holy Rosary,", "with the saints", "Their meditations on every mystery"), ["LUMINOUS", "JOYFUL", "SORROWFUL", "GLORIOUS"], "r_en_02_annunciation.jpg"),
      "es": (("LUMEN VIAE", "El Santo Rosario,", "con los santos", "Sus meditaciones sobre cada misterio"), ["LUMINOSOS", "GOZOSOS", "DOLOROSOS", "GLORIOSOS"], "r_es_02_annunciation.jpg")}
for lang, (w_, labs_, scr_) in CW.items():
    for g in (False, True):
        sfx = "-guide" if g else ""
        jobs.append(creative(f"ca-header-{lang}{sfx}", 3840, 1646, 1097, 493, 1646, 661, w_, labs_, scr_, g))
        jobs.append(creative(f"ca-search-{lang}{sfx}", 3840, 2560, 836, 765, 2168, 1030, w_, labs_, scr_, g))
        jobs.append(creative(f"ca-universal-{lang}{sfx}", 5244, 2950, 1921, 660, 1402, 962, w_, labs_, scr_, g))

json.dump(jobs, open(f"{OUT}/jobs.json", "w"))
print(len(jobs), "pages")
