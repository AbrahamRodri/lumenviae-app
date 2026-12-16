"""Builds the design taste eval (run: python3 Tools/Taste/design/build_cases.py <shared project files> Tools/Taste/design Tools/Taste/design/key): one side-by-side picture per case (A | B), a
cases file without answers, and the answer key kept apart from it."""
import json, random, sys
from pathlib import Path
from PIL import Image, ImageDraw

SRC = Path(sys.argv[1])          # the project's shared files
OUT = Path(sys.argv[2])          # .../design
KEY = Path(sys.argv[3])          # answer key, outside what a judge reads
H = 1000

def panels(w, xs, y0, y1, s):
    return [(int(a*s), int(y0*s), int(b*s), int(y1*s)) for a, b in xs]

E3 = panels(2320, [(24,459),(483,917),(941,1376)], 55, 995, 2320/1400)
N3 = panels(2295, [(33,444),(478,889),(922,1334)], 111, 1003, 2295/1400)
R3 = panels(1380, [(30,450),(480,900),(930,1350)], 59, 969, 1)
PR = panels(3120, [(36,440),(476,880),(916,1320)], 144, 1041, 3120/1400)
CH = panels(2800, [(39,434),(476,871),(913,1308)], 120, 975, 2)
S2 = panels(2970, [(28,354),(368,693),(707,1032),(1046,1372)], 70, 778, 2970/1400)
S4a = panels(2602, [(28,311),(325,608),(622,905),(919,1202)], 70, 686, 2602/1231)
S4b = panels(2602, [(28,311),(325,608),(622,905),(919,1202)], 757, 1372, 2602/1231)

P = {  # name -> (file, crop box or None)
 "fin_amen_cross": ("finish-page/simple-still.png", None),
 "fin_prayed_cross_reflect_big": ("finish-page/simple-still-2.png", None),
 "fin_prayed_cross_done": ("finish-page/simple-still-3.png", None),
 "fin_logo": ("finish-page/simple-still-4.png", None),
 "fin_bead_ring": ("finish-page/simple-still-5.png", None),
 "fin_ring_check": ("finish-page/three-endings.png", E3[1]),
 "fin_go_in_peace": ("finish-page/three-endings.png", E3[2]),
 "fin_five_ticked": ("finish-page/three-new-ideas.png", N3[0]),
 "fin_painting_alone": ("finish-page/three-new-ideas.png", N3[1]),
 "fin_big_number": ("finish-page/three-new-ideas.png", N3[2]),
 "fin_sealed": ("finish-page/round-3-stills.png", R3[0]),
 "fin_whole_rosary": ("finish-page/round-3-stills.png", R3[1]),
 "fin_deo_gratias": ("finish-page/round-3-stills.png", R3[2]),
 "fin_old_boxes": ("finish-page/proposal.png", PR[0]),
 "fin_week_dots": ("finish-page/proposal.png", PR[1]),
 "chant_old": ("chant-player/mock-1.jpg", CH[0]),
 "chant_rest": ("chant-player/mock-1.jpg", CH[1]),
 "chant_lit": ("chant-player/mock-1.jpg", CH[2]),
 "store_vellum": ("store-art/screenshots-round-2.jpg", S2[0]),
 "store_loop": ("store-art/screenshots-round-2.jpg", S2[2]),
 "store_dark_quote": ("store-art/screenshots-round-4.jpg", S4a[2]),
 "store_strand": ("store-art/screenshots-round-4.jpg", S4b[3]),
 "hero_plain_phone": ("store-art/holy-rosary-round-7.jpg", None),
 "hero_rays": ("store-art/holy-rosary-round-8.jpg", (0,0,1320,2868)),
 "hero_fan_phone": ("store-art/holy-rosary-round-9.jpg", None),
 "hero_fan_saints": ("store-art/hero-saints-cards.jpg", None),
 "load_spinner": ("loading-states/ios-before-loading.png", None),
 "load_wrong_painting": ("loading-states/ios-before-wrong-painting.png", None),
 "load_empty_cards": ("loading-states/ios-after-2-loading.png", None),
}

APP_FIN = "The page shown when a Rosary has just been finished, in the prayer app."
# (id, area, brief, chosen, rejected, source of the verdict)
PICS = [
 ("fin-01", "app", APP_FIN, "fin_prayed_cross_reflect_big", "fin_amen_cross", "finish-page: 'not say amen'"),
 ("fin-02", "app", APP_FIN, "fin_prayed_cross_done", "fin_prayed_cross_reflect_big", "finish-page: reflection small, exit easy and always there"),
 ("fin-03", "app", APP_FIN, "fin_logo", "fin_prayed_cross_done", "finish-page: 'don't like the cross use logo and done button look nicer'"),
 ("fin-04", "app", APP_FIN, "fin_logo", "fin_bead_ring", "finish-page: ring of beads with Rosary Complete rejected"),
 ("fin-05", "app", APP_FIN, "fin_logo", "fin_ring_check", "finish-page: no check"),
 ("fin-06", "app", APP_FIN, "fin_logo", "fin_go_in_peace", "finish-page: Go in Peace rejected"),
 ("fin-07", "app", APP_FIN, "fin_logo", "fin_five_ticked", "finish-page: ticked list rejected"),
 ("fin-08", "app", APP_FIN, "fin_logo", "fin_painting_alone", "finish-page: painting full screen rejected"),
 ("fin-09", "app", APP_FIN, "fin_logo", "fin_big_number", "finish-page: streak as a big number rejected"),
 ("fin-10", "app", APP_FIN, "fin_logo", "fin_sealed", "finish-page: stamped seal rejected"),
 ("fin-11", "app", APP_FIN, "fin_logo", "fin_whole_rosary", "finish-page: whole rosary lighting up rejected"),
 ("fin-12", "app", APP_FIN, "fin_logo", "fin_deo_gratias", "finish-page: Deo gratias rejected"),
 ("fin-13", "app", APP_FIN, "fin_logo", "fin_old_boxes", "finish-page: the page it replaced"),
 ("fin-14", "app", APP_FIN, "fin_logo", "fin_week_dots", "finish-page: first proposal, replaced"),
 ("chant-01", "app", "The page of one chant in the prayer app, before it is played.", "chant_rest", "chant_old", "chant-player: one screen, no credits, Learn as a glyph"),
 ("chant-02", "app", "The page of one chant in the prayer app, while it is being sung.", "chant_rest", "chant_lit", "chant-player: 'no highlighting', follow only, nothing lit"),
 ("store-01", "store", "An App Store screenshot about the saints' meditations.", "store_dark_quote", "store_vellum", "store-art: vellum leaf 'weird'"),
 ("store-02", "store", "An App Store screenshot about the Rosary sung in chant.", "store_strand", "store_loop", "store-art: rosary loop round the phone 'odd'"),
 ("store-03", "store", "The first App Store screenshot, the hero.", "hero_fan_phone", "hero_rays", "store-art: line rays 'cheesy'"),
 ("store-04", "store", "The first App Store screenshot, the hero.", "hero_fan_phone", "hero_plain_phone", "store-art: plain phone on a painting is not enough"),
 ("store-05", "store", "The first App Store screenshot, the hero.", "hero_fan_saints", "hero_fan_phone", "store-art: hero decided with no phone, card fan and five authors"),
 ("load-01", "app", "A shelf of meditation sets in the prayer app, in the moment before its pictures have arrived.", "load_empty_cards", "load_spinner", "loading-states: the card there already, loading empty"),
 ("load-02", "app", "A shelf of meditation sets in the prayer app, in the moment before its pictures have arrived.", "load_empty_cards", "load_wrong_painting", "loading-states: no stand-in painting"),
]
# Choices with no picture on file: two options in words.
WORDS = json.loads((Path(__file__).parent / "word_cases.json").read_text())

def get(name):
    f, box = P[name]
    im = Image.open(SRC / f).convert("RGB")
    if box: im = im.crop(box)
    return im.resize((int(im.width * H / im.height), H))

rng = random.Random(20261216)
cases, key = [], {}
(OUT / "cases").mkdir(parents=True, exist_ok=True)
for cid, area, brief, chosen, rejected, why in PICS:
    flip = rng.random() < 0.5
    a, b = (rejected, chosen) if flip else (chosen, rejected)
    A, B = get(a), get(b)
    W = A.width + B.width + 60
    s = Image.new("RGB", (W, H + 60), (24, 24, 28))
    d = ImageDraw.Draw(s)
    s.paste(A, (0, 60)); s.paste(B, (A.width + 60, 60))
    d.text((A.width // 2, 20), "A", fill=(255, 255, 255)); d.text((A.width + 60 + B.width // 2, 20), "B", fill=(255, 255, 255))
    s.save(OUT / "cases" / f"{cid}.jpg", quality=72)
    cases.append({"id": cid, "area": area, "thread": {"fin": "finish", "chant": "chant-player", "load": "loading", "store": "hero" if cid in ("store-03", "store-04", "store-05") else "store-shots"}[cid.split("-")[0]], "brief": brief, "picture": f"cases/{cid}.jpg"})
    key[cid] = {"chosen": "B" if flip else "A", "source": why}
for w in WORDS:
    flip = rng.random() < 0.5
    a, b = (w["rejected"], w["chosen"]) if flip else (w["chosen"], w["rejected"])
    cases.append({"id": w["id"], "area": w["area"], "thread": w["thread"], "brief": w["brief"], "A": a, "B": b})
    key[w["id"]] = {"chosen": "B" if flip else "A", "source": w["source"]}

# Whole threads are held back, never single cases: a rule learned from the
# finish page's rounds must also hold on a page the loop never read.
threads = sorted({c["thread"] for c in cases})
random.Random(7).shuffle(threads)
test, n = set(), 0
for t in threads:
    size = sum(c["thread"] == t for c in cases)
    if n + size <= round(len(cases) * 0.4) and t != "finish":
        test.add(t); n += size
for c in cases: c["split"] = "test" if c["thread"] in test else "train"
(OUT / "cases.json").write_text(json.dumps(cases, indent=1))
KEY.mkdir(parents=True, exist_ok=True)
(KEY / "design-key.json").write_text(json.dumps(key, indent=1))
print(len(cases), "cases;", sum(c["split"] == "test" for c in cases), "held back")
