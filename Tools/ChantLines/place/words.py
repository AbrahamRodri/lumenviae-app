#!/usr/bin/env python3
"""The words engraved on one score part, as numbered boxes.

    python3 words.py <boxes.json> <render.png> <out.json> <out.png>

`boxes.json` and `render.png` come from boxes.js (every shape's box, and
the part drawn at 3x). Writes the systems (each staff with the row of
words under it), the other rows of words (verses printed without notes),
and every word's box, numbered in reading order; and a copy of the
render with each word's number over it, for whoever places the lines.
"""
import json
import statistics
import sys

from PIL import Image, ImageDraw, ImageFont

SCALE = 3


def main(boxes_path, render_path, out_json, out_png):
    data = json.load(open(boxes_path))
    vb, boxes = data["vb"], data["boxes"]
    staff = sorted((b for b in boxes if b["w"] > 30 and b["h"] < 1.5 and b["k"] == "I"), key=lambda b: b["y"])
    # Four lines to a staff, evenly spaced
    staves, run = [], []
    for line in staff:
        if run and (line["y"] - run[-1]["y"] > 20 or len(run) == 4):
            staves.append(run)
            run = []
        run.append(line)
    if run:
        staves.append(run)
    staves = [s for s in staves if len(s) == 4]

    def in_staff(b):
        return any(s[0]["y"] - 14 <= b["y"] + b["h"] / 2 <= s[3]["y"] + 5 for s in staves)

    glyphs = [b for b in boxes if b["w"] < 40 and b["h"] < 40 and not in_staff(b)]
    # Rows by baseline: a glyph joins the row whose baseline it stands near
    foot = lambda b: b["y"] + b["h"]
    feet = sorted(round(foot(b)) for b in glyphs)
    baselines = []
    for value in sorted(set(feet), key=lambda v: -feet.count(v)):
        if feet.count(value) < 4:
            break
        if all(abs(value - other) > 9 for other in baselines):
            baselines.append(value)
    baselines.sort()
    rows = {base: [] for base in baselines}
    for b in glyphs:
        near = [base for base in baselines if -16 <= foot(b) - base <= 6]
        if near:
            rows[min(near, key=lambda base: abs(foot(b) - base))].append(b)

    systems, words = [], []
    for base in baselines:
        row = sorted(rows[base], key=lambda b: b["x"])
        if len(row) < 2:
            continue
        height = statistics.median(b["h"] for b in row)
        # The big red initial and what hangs over it are no word
        row = [b for b in row if b["h"] < height * 2.6]
        above = [s for s in staves if 0 < base - s[3]["y"] < 45]
        top = above[-1][0]["y"] - 10 if above else min(b["y"] for b in row) - 2
        system = {"top": max(0, top), "bottom": min(vb[3], base + 6), "notes": bool(above)}
        if above:
            taken = [s for s in systems if s["notes"] and abs(s["top"] - system["top"]) < 1]
            if taken:
                system["notes"] = False
                system["top"] = min(b["y"] for b in row) - 2
        systems.append(system)
        current = None
        for b in row:
            if current and b["x"] - current["x1"] <= height * 0.42:
                current["x1"] = max(current["x1"], b["x"] + b["w"])
                current["glyphs"] += 1
            else:
                current = {"i": len(words), "system": len(systems) - 1, "x0": b["x"],
                           "x1": b["x"] + b["w"], "glyphs": 1}
                words.append(current)

    json.dump({"viewBox": vb, "systems": systems, "words": words}, open(out_json, "w"), indent=1)

    drawn = Image.open(render_path).convert("RGB")
    image = Image.new("RGB", (drawn.width, drawn.height + 40), "white")
    image.paste(drawn, (0, 0))
    draw = ImageDraw.Draw(image)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
    for w in words:
        s = systems[w["system"]]
        y = (s["bottom"] - 5) * SCALE
        x0, x1 = w["x0"] * SCALE, w["x1"] * SCALE
        draw.line([x0, y + 14, x1, y + 14], fill=(0, 110, 255), width=2)
        draw.text((x0, y + 15), str(w["i"]), fill=(0, 90, 230), font=font)
    image.save(out_png)
    print(f"{len(systems)} rows, {len(words)} words")


if __name__ == "__main__":
    main(*sys.argv[1:5])
