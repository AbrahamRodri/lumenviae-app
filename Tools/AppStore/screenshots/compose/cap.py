import re, json, sys
src = open("gen.py").read()
FONTS = re.search(r'FONTS = """(.*?)"""', src, re.S).group(1)
C = {"en": [("01a", 0.8, "LUMEN VIAE", "The Holy Rosary,", "with the saints"),
            ("02-annunciation", 6.0, "PRAYED ALOUD", "Every prayer", "said with you"),
            ("03b", 1.0, "MEDITATIONS", "Words of", "the saints"),
            ("05", 1.0, "THE PRAYER BOOK", "The prayers", "of the Church"),
            ("04", 0.6, "GREGORIAN CHANT", "Sing with", "the Church"),
            ("08", 0.3, "SUNG IN LATIN", "A Rosary", "of chant"),
            ("06a", 0.3, "MASS AND THE HOURS", "Pray with", "the whole Church")],
     "es": [("01a", 0.8, "LUMEN VIAE", "El Santo Rosario,", "con los santos"),
            ("02-annunciation", 6.0, "REZADO EN VOZ ALTA", "Cada oración", "rezada contigo"),
            ("05", 1.0, "LIBRO DE ORACIONES", "Las oraciones", "de la Iglesia"),
            ("04", 0.6, "CANTO GREGORIANO", "Canta con", "la Iglesia"),
            ("08", 0.3, "CANTADO EN LATÍN", "Un Rosario", "cantado"),
            ("06a", 0.3, "LA MISA Y LAS HORAS", "Reza con", "toda la Iglesia")]}
for lang, rows in C.items():
    for i, (clip, ss, k, a, b) in enumerate(rows):
        open(f"vid/cap_{lang}_{i}.html", "w").write(f"""<!doctype html><html><head><meta charset="utf-8"><style>{FONTS}
*{{margin:0;padding:0}} html,body{{background:transparent}} body{{width:886px;height:1920px;position:relative;overflow:hidden}}
.g{{position:absolute;left:0;right:0;bottom:0;height:820px;background:linear-gradient(180deg,rgba(5,5,9,0) 0%,rgba(5,5,9,.86) 42%,rgba(5,5,9,.97) 100%)}}
.t{{position:absolute;left:0;right:0;bottom:150px;text-align:center;color:#F6F1E4}}
.k{{display:inline-flex;align-items:center;gap:18px;font:400 24px Cinzel;letter-spacing:8px;color:#E3BC5B;padding-left:8px;white-space:nowrap}}
.k i{{display:block;width:60px;height:2px;background:linear-gradient(90deg,transparent,rgba(227,188,91,.85))}} .k i:last-child{{transform:scaleX(-1)}}
h1{{margin-top:22px;font:500 104px/1.0 Garamond;letter-spacing:-.5px;white-space:nowrap}}
h1 em{{display:block;font-style:italic;font-weight:400;background:linear-gradient(180deg,#F3D89A,#E3BC5B);-webkit-background-clip:text;color:transparent;padding:0 14px}}
.f{{position:absolute;inset:16px;border:1.5px solid rgba(227,188,91,.22);border-radius:14px}}
</style></head><body><div class="g"></div><div class="t"><div class="k"><i></i>{k}<i></i></div><h1>{a}<em>{b}</em></h1></div></body></html>""")
json.dump(C, open("vid/caps.json", "w"))
