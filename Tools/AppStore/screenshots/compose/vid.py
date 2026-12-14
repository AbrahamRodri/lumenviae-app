#!/usr/bin/env python3
# Cinematic header video: one HTML page whose setT(t) draws any moment; film.js steps it.
import sys, re
sys.argv = sys.argv[:1] + sys.argv[1:]
lang = sys.argv[1] if len(sys.argv) > 1 else "en"
HH = int(sys.argv[2]) if len(sys.argv) > 2 else 823
src = open("gen.py").read()
FONTS = re.search(r'FONTS = """(.*?)"""', src, re.S).group(1)
ns = {}
exec(src[src.index("STATUS ="):src.index("def banner(")], ns)   # phone(), PHONE_CSS
phone, PHONE_CSS = ns["phone"], ns["PHONE_CSS"]
T = {"en": dict(h1=("The Holy Rosary,", "with the saints"), sub="Their meditations on every mystery",
                k2="THE MYSTERIES", labs=["LUMINOUS", "JOYFUL", "SORROWFUL", "GLORIOUS"],
                k3="PRAYED ALOUD", h3=("Every prayer", "said with you"),
                k4="OR SUNG IN LATIN", h4=("Sing it", "with the Church"),
                k5="THEIR OWN WORDS", end="Light of the Way",
                names=["St. Augustine", "St. Thomas Aquinas", "Bl. Fulton J. Sheen", "St. Alphonsus Liguori", "Bl. Anne Catherine Emmerich"]),
     "es": dict(h1=("El Santo Rosario,", "con los santos"), sub="Sus meditaciones sobre cada misterio",
                k2="LOS MISTERIOS", labs=["LUMINOSOS", "GOZOSOS", "DOLOROSOS", "GLORIOSOS"],
                k3="REZADO EN VOZ ALTA", h3=("Cada oración", "rezada contigo"),
                k4="O CANTADO EN LATÍN", h4=("Cántalo", "con la Iglesia"),
                k5="SUS PROPIAS PALABRAS", end="Luz del Camino",
                names=["San Agustín", "Santo Tomás de Aquino", "Beato Fulton J. Sheen", "San Alfonso María de Ligorio", "Beata Ana Catalina Emmerick"])}[lang]
fan = [("luminous_transfiguration.jpg", "50% 15%"), ("joyful_annunciation.jpg", "100% 26%"), ("sorrowful_crucifixion.jpg", "50% 10%"), ("glorious_coronation.jpg", "50% 15%")]
core = [("augustine", "190%", "60% 9%"), ("aquinas", "150%", "50% 13%"), ("sheen", "100%", "50% 0%"), ("liguori", "128%", "42% 3%"), ("emmerich", "150%", "66% 9%")]
cards = "".join(f'<div class="mc" id="mc{i}" style="background-image:url(a/{f[0]});background-position:{f[1]}"><span>{l}</span></div>' for i, (f, l) in enumerate(zip(fan, T["labs"])))
auth = "".join(f'<div class="ac" id="ac{i}"><b style="background-image:url(a/au_{c[0]}.jpg);background-size:{c[1]};background-position:{c[2]}"></b><span>{n}</span></div>' for i, (c, n) in enumerate(zip(core, T["names"])))
beads = "".join(f'<i class="bd" id="bd{i}"></i>' for i in range(11))
W, H = 1920, HH
page = f"""<!doctype html><html><head><meta charset="utf-8"><style>{FONTS}{PHONE_CSS}
*{{margin:0;padding:0;box-sizing:border-box}}
body{{width:{W}px;height:{H}px;position:relative;overflow:hidden;background:#050509;color:#F6F1E4}}
.bg{{position:absolute;inset:-6%;background-size:cover;opacity:0;will-change:transform}}
#stage{{position:absolute;left:0;top:{(HH-823)//2}px;width:1920px;height:823px}}
#veil{{position:absolute;inset:0;background:radial-gradient(ellipse 620px 300px at 50% 50%,rgba(5,5,9,.86),rgba(5,5,9,.55) 60%,rgba(5,5,9,.15) 100%),linear-gradient(180deg,rgba(5,5,9,.3),rgba(5,5,9,0) 40%,rgba(5,5,9,.5))}}
.sc{{position:absolute;inset:0;opacity:0;perspective:1400px}}
.c{{position:absolute;left:0;right:0;text-align:center}}
.sym{{display:block;width:46px;margin:0 auto 12px;filter:drop-shadow(0 0 18px rgba(227,188,91,.6))}}
.k{{display:inline-flex;align-items:center;gap:14px;font:400 17px Cinzel;letter-spacing:6px;color:#E3BC5B;padding-left:6px;white-space:nowrap}}
.k i{{display:block;width:46px;height:1.5px;background:linear-gradient(90deg,transparent,rgba(227,188,91,.85))}}
.k i:last-child{{transform:scaleX(-1)}}
h1{{font:500 84px/1.0 Garamond;letter-spacing:-.5px;white-space:nowrap;text-shadow:0 3px 30px rgba(0,0,0,.8)}}
h1 em,h2 em{{display:block;font-style:italic;font-weight:400;background:linear-gradient(180deg,#F3D89A,#E3BC5B);-webkit-background-clip:text;color:transparent;padding:0 12px}}
h1 span,h2 span{{display:block}}
h2{{font:500 66px/1.02 Garamond;white-space:nowrap;text-shadow:0 3px 30px rgba(0,0,0,.8)}}
p.s{{font:400 25px/1.3 Garamond;color:#e4ddca;text-shadow:0 2px 14px #000}}
.mc{{position:absolute;left:960px;top:430px;width:176px;height:260px;margin:-130px 0 0 -88px;border-radius:10px;background-size:cover;overflow:hidden;
 box-shadow:0 0 0 1px rgba(243,216,154,.9),0 0 0 4px rgba(10,10,21,.9),0 0 0 5px rgba(227,188,91,.5),0 18px 40px rgba(0,0,0,.8)}}
.mc::after{{content:"";position:absolute;inset:0;background:linear-gradient(180deg,rgba(5,5,9,.6),rgba(5,5,9,0) 28%,rgba(5,5,9,0) 75%,rgba(5,5,9,.45))}}
.mc span{{position:absolute;z-index:1;left:0;right:0;top:13px;text-align:center;font:400 10.5px Cinzel;letter-spacing:3px;padding-left:3px;color:#F3D89A;text-shadow:0 1px 6px #000}}
.ac{{position:absolute;left:960px;top:438px;width:132px;height:206px;margin:-103px 0 0 -66px;border-radius:9px;overflow:hidden;
 box-shadow:0 0 0 1px rgba(243,216,154,.9),0 0 0 4px rgba(10,10,21,.9),0 0 0 5px rgba(227,188,91,.5),0 14px 30px rgba(0,0,0,.8)}}
.ac b{{position:absolute;inset:0;background-repeat:no-repeat}}
.ac::after{{content:"";position:absolute;inset:0;background:linear-gradient(180deg,rgba(5,5,9,0) 52%,rgba(5,5,9,.94) 88%)}}
.ac span{{position:absolute;z-index:1;left:6px;right:6px;bottom:10px;text-align:center;font:400 9.5px/1.25 Cinzel;letter-spacing:.5px;color:#F3D89A}}
.pw{{position:absolute;transform-style:preserve-3d}} .pw .ph{{position:relative}}
.tx{{position:absolute;top:0;bottom:0;display:flex;flex-direction:column;justify-content:center;gap:14px}}
#strand,#strand4{{position:absolute;left:1010px;top:520px;width:380px;height:40px}}
#strand4{{left:630px;top:632px}}
#strand::before,#strand4::before{{content:"";position:absolute;left:6px;right:6px;top:50%;height:1.5px;background:rgba(227,188,91,.45)}}
.bd{{position:absolute;top:50%;width:14px;height:14px;margin:-7px 0 0 -7px;border-radius:50%;background:#0F0F1C;box-shadow:inset 0 0 0 1.5px rgba(227,188,91,.75)}}
#score{{position:absolute;left:520px;top:452px;width:600px;height:150px;border-radius:14px;overflow:hidden;background:#0A0A15 url(a/r_{lang}_04.jpg) -27px -432px/660px auto no-repeat;
 box-shadow:0 0 0 1.5px rgba(227,188,91,.55),0 24px 50px rgba(0,0,0,.85)}}
#head{{position:absolute;top:8px;bottom:8px;width:2px;background:#F3D89A;box-shadow:0 0 14px 3px rgba(243,216,154,.7)}}
</style></head><body>
<div class="bg" id="b1" style="background-image:url(a/joyful_nativity.jpg);background-position:70% 12%"></div>
<div class="bg" id="b2" style="background-image:url(a/glorious_coronation.jpg);background-position:50% 22%"></div>
<div class="bg" id="b3" style="background-image:url(a/joyful_annunciation.jpg);background-position:60% 25%"></div>
<div class="bg" id="b4" style="background-image:url(a/feast_all_saints.jpg);background-position:50% 55%"></div>
<div class="bg" id="b5" style="background-image:url(a/mary_sistine_madonna.jpg);background-position:50% 18%"></div>
<div id="veil"></div>
<div id="stage"><div class="sc" id="s1"><div class="c" style="top:262px"><img class="sym" id="sy" src="a/symbol-gold.svg"><div class="k" id="k1"><i></i>LUMEN VIAE<i></i></div>
 <h1 style="margin-top:12px"><span id="h1a">{T['h1'][0]}</span><em id="h1b">{T['h1'][1]}</em></h1><p class="s" id="p1" style="margin-top:12px">{T['sub']}</p></div></div>
<div class="sc" id="s2"><div class="c" style="top:258px"><div class="k" id="k2"><i></i>{T['k2']}<i></i></div></div>{cards}</div>
<div class="sc" id="s3"><div class="pw" id="p3" style="left:640px;top:150px">{phone(f'r_{lang}_02_annunciation.jpg', 250, False)}</div>
 <div class="tx" id="t3" style="left:1000px"><div class="k" style="align-self:flex-start"><i></i>{T['k3']}</div><h2><span>{T['h3'][0]}</span><em style="padding:0">{T['h3'][1]}</em></h2></div>
 <div id="strand">{beads}</div></div>
<div class="sc" id="s4"><div class="pw" id="p4" style="left:1150px;top:150px">{phone(f'r_{lang}_04.jpg', 250, False)}</div>
 <div class="tx" id="t4" style="left:560px;justify-content:flex-start;top:252px"><div class="k" style="align-self:flex-start"><i></i>{T['k4']}</div><h2><span>{T['h4'][0]} <em style="display:inline;padding:0">{T['h4'][1]}</em></span></h2></div>
 <div id="score"><div id="head"></div></div><div class="strand" id="strand4">{beads.replace("bd","be").replace('class="be"','class="bd"')}</div></div>
<div class="sc" id="s5"><div class="c" style="top:262px"><div class="k" id="k5"><i></i>{T['k5']}<i></i></div></div>{auth}</div></div>
<script>
const D=16, $=id=>document.getElementById(id);
const cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)), eo=x=>1-Math.pow(1-cl(x),3), eio=x=>{{x=cl(x);return x<.5?4*x*x*x:1-Math.pow(-2*x+2,3)/2}};
const env=(t,a,b,fi=.5,fo=.45)=>cl((t-a)/fi)*cl((b-t)/fo);
const rise=(el,t,at,d=.7,dy=26)=>{{const p=eo((t-at)/d);el.style.opacity=p;el.style.transform=`translateY(${{(1-p)*dy}}px)`}};
function setT(t){{
 t=((t%D)+D)%D;
 // backgrounds: slow push-in, crossfading
 const bgs=[['b1',-.6,3.4],['b2',3.0,6.8],['b5',6.4,9.7],['b3',9.2,13.1],['b4',12.6,16.0]];
 for(const [id,a,b] of bgs){{const e=$(id);let o=env(t,a,b,.6,.6);if(id=='b1'&&t>15.4)o=cl((t-15.4)/.6);if(id=='b4')o=cl((t-12.6)/.6)*cl((16-t)/.6);
   const lt=(id=='b1'&&t>15.4)?t-16:t;e.style.opacity=o*.5;e.style.transform=`scale(${{1.02+.022*(lt-a)}})`;}}
 // 1 title
 $('s1').style.opacity=env(t,0,3.2,.01,.45);
 rise($('sy'),t,.15,.8,14);rise($('k1'),t,.35);rise($('h1a'),t,.6,.8);rise($('h1b'),t,.95,.8);rise($('p1'),t,1.4);
 // 2 mysteries deal out
 $('s2').style.opacity=env(t,3.1,6.7,.3,.4);rise($('k2'),t,3.3);
 const X=[-303,-101,101,303],Rz=[-7,-2.4,2.4,7],Y=[16,0,0,16];
 for(let i=0;i<4;i++){{const p=eio((t-3.3-i*.16)/1.0),d=1+.012*(t-3.3);
  $('mc'+i).style.transform=`translate(${{X[i]*p}}px,${{Y[i]*p+(1-p)*210}}px) rotateY(${{(1-p)*-75}}deg) rotateZ(${{Rz[i]*p}}deg) scale(${{(.7+.3*p)*d}})`;
  $('mc'+i).style.opacity=cl((t-3.3-i*.16)/.3);}}
 // 3 prayed aloud (after the saints)
 {{const T0=t;t=T0-2.8;$('s3').style.opacity=env(t,6.5,10.1,.35,.4);
 const p=eo((t-6.5)/1.2),l=t-6.5;$('p3').style.transform=`translateY(${{(1-p)*260}}px) rotateY(${{-30+14*p+1.2*l}}deg) rotateX(${{6*(1-p)}}deg)`;
  $('t3').style.opacity=eo((t-7.0)/.7);$('t3').style.transform=`translateX(${{(1-eo((t-7.0)/.7))*40}}px)`;
  $('strand').style.opacity=eo((t-7.4)/.5);
  for(let i=0;i<11;i++){{const b=$('bd'+i),on=cl((t-7.7-i*.19)/.18);b.style.left=(6+i*36.8)+'px';
   b.style.background=on>0?`radial-gradient(circle at 35% 30%,#FFF1C4,#E3BC5B 55%,#6b4a12)`:'#0F0F1C';
   b.style.boxShadow=on>0?`0 0 ${{14*on}}px rgba(227,188,91,${{.8*on}})`:'inset 0 0 0 1.5px rgba(227,188,91,.75)';
   b.style.transform=`scale(${{(i==0?1.5:1)*(1+.35*Math.sin(Math.PI*on))}})`;}}t=T0;}}
 // 4 chant
 {{const T0=t;t=T0-2.8;$('s4').style.opacity=env(t,9.9,13.2,.35,.4);
 const p=eo((t-9.9)/1.2),l=t-9.9;$('p4').style.transform=`translateY(${{(1-p)*260}}px) rotateY(${{30-14*p-1.2*l}}deg) rotateX(${{6*(1-p)}}deg)`;
  $('t4').style.opacity=eo((t-10.3)/.7);$('t4').style.transform=`translateX(${{(eo((t-10.3)/.7)-1)*40}}px)`;
  const q=eo((t-10.7)/.8);$('score').style.opacity=q;$('score').style.transform=`translateY(${{(1-q)*40}}px) scale(${{.96+.04*q}})`;
  $('head').style.left=(40+cl((t-11.2)/2.0)*520)+'px';$('head').style.opacity=cl((t-11.1)/.2);
  for(let i=0;i<11;i++){{const b=$('be'+i),on=cl((t-11.2-i*.18)/.18);b.style.left=(6+i*36.8)+'px';
   b.style.background=on>0?`radial-gradient(circle at 35% 30%,#FFF1C4,#E3BC5B 55%,#6b4a12)`:'#0F0F1C';
   b.style.boxShadow=on>0?`0 0 ${{14*on}}px rgba(227,188,91,${{.8*on}})`:'inset 0 0 0 1.5px rgba(227,188,91,.75)';
   b.style.transform=`scale(${{(i==0?1.5:1)*(1+.35*Math.sin(Math.PI*on))}})`;}}$('strand4').style.opacity=q;t=T0;}}
 // 5 the saints (right after the mysteries)
 {{const T0=t;t=T0+6.6;$('s5').style.opacity=env(t,13.1,16.1,.3,.45);rise($('k5'),t,13.3);
 for(let i=0;i<5;i++){{const k=i-2,p=eo((t-13.35-Math.abs(k)*.14)/.9);
  $('ac'+i).style.transform=`translate(${{k*150*p}}px,${{(1-p)*150+8*Math.abs(k)}}px) rotateZ(${{k*2.4*p}}deg) scale(${{.8+.2*p+.008*(t-13.3)}})`;
  $('ac'+i).style.opacity=cl((t-13.35-Math.abs(k)*.14)/.3);$('ac'+i).style.zIndex=5-Math.abs(k);}}t=T0;}}
}}
setT(0);
</script></body></html>"""
open(f"vid/{lang}-{HH}.html", "w").write(page)
