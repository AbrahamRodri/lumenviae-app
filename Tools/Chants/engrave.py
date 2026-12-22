#!/usr/bin/env python3
"""Engrave a score the library's source does not write out in full.

Verbum Gloriae's page of the plain Magnificat has the notes of the first
two verses alone, the rest being sung to the same tone. The whole
canticle is written here instead, engraved/<file>.gabc, and drawn with
Gregorio in the look of the other scores (same staff, same EB Garamond,
same ink and red), its verses running on from row to row as theirs do.

Where the notes come from: psalm tone II for the Magnificat, the
intonation in every verse, pointed with the Psalm Tone Tool of jgabc
(github.com/bbloomf/jgabc, public domain, from the Liber Usualis);
verses 1 and 2 are note for note the source's own
(chant-o-sapientia-magnificat-2). Every half verse was compared with the
recording's pitches.

Usage:
    python3 engrave.py chant-magnificat-tone-ii

writes out/Scores/<file>.lvscore (the copy on the server is kept beside
its source, since another Gregorio draws other bytes) and its rows in
Tools/ChantLines/places/systems.json, and prints the part as full.json's
"scores" names it, with the row each half verse begins on ("rows" in
chants.json's `plain`): a verse begins at its red number, its second half
after its red star. A timed line that holds a whole verse takes one row, not
two: the Magnificat's first line is all of verse 1, so its second printed row
is left out of chants.json. The last row is drawn to its closing bar.

Requires lualatex with gregoriotex 6 and pdftocairo
(apt: texlive-music texlive-luatex texlive-latex-extra poppler-utils).
"""

import json
import re
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

import generate as g

SOURCES = g.TOOL / "engraved"
FONTS = g.ROOT / "app/Resources/Fonts"
WIDTH = 576  # every score's width, in its own units
SVG = "{http://www.w3.org/2000/svg}"
HREF = "{http://www.w3.org/1999/xlink}href"
NUMBER = r"-?[\d.]+(?:e-?\d+)?"

TEX = r"""\documentclass{article}
\usepackage{fontspec}
\usepackage[autocompile]{gregoriotex}
\setmainfont{EBGaramond-Regular.ttf}[Path=./,ItalicFont=EBGaramond-Italic.ttf,BoldFont=EBGaramond-SemiBold.ttf]
\usepackage[paperwidth=133mm,paperheight=600mm,margin=0mm,top=2mm]{geometry}
\pagestyle{empty}
\gresetinitiallines{0}
\grechangestaffsize{17}
\grechangedim{spacelinestext}{0.42cm}{scalable}
\grechangedim{intersyllablespacenotes}{0.10cm}{scalable}
\grechangedim{interwordspacenotes}{0.24cm plus 0.05cm minus 0.05cm}{scalable}
\grechangedim{maximumspacewithoutdash}{0.05cm}{scalable}
\begin{document}
\fontsize{12.3pt}{15pt}\selectfont
\gregorioscore{score}
\end{document}
"""


def draw(source: Path) -> ET.Element:
    """The engraving as cairo's SVG: glyph outlines, placed by `use`."""
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        for face in ("Regular", "Italic", "SemiBold"):
            shutil.copy(FONTS / f"EBGaramond-{face}.ttf", work)
        shutil.copy(source, work / "score.gabc")
        (work / "score.tex").write_text(TEX, "utf-8")
        run = subprocess.run(["lualatex", "-interaction=nonstopmode", "-shell-escape", "score.tex"],
                             cwd=work, capture_output=True, text=True)
        if "\n! " in run.stdout or not (work / "score.pdf").exists():
            sys.exit(f"{source.name}: lualatex failed\n{run.stdout[-2000:]}")
        subprocess.run(["pdftocairo", "-svg", "score.pdf", "score.svg"], cwd=work, check=True)
        return ET.parse(work / "score.svg").getroot()


def number(hundredths: int) -> str:
    text = f"{hundredths / 100:.2f}".rstrip("0").rstrip(".")
    if text.startswith(("0.", "-0.")):
        text = text.replace("0.", ".", 1)
    return "0" if text in ("", "-0") else text


def outline(data: str, matrix: list) -> tuple:
    """Path data moved into the score's units, its curves written
    relative, and its box."""
    a, b, c, d, e, f = matrix
    tokens = re.findall(rf"[A-Za-z]|{NUMBER}", data)
    out, xs, ys = [], [], []
    current = start = (0, 0)
    i = 0
    while i < len(tokens):
        command = tokens[i]
        i += 1
        if command in "Zz":
            out.append("Z")
            current = start
            continue
        points = []
        for _ in range({"M": 1, "L": 1, "C": 3}[command]):
            x, y = float(tokens[i]), float(tokens[i + 1])
            i += 2
            x, y = a * x + c * y + e, b * x + d * y + f
            xs.append(x)
            ys.append(y)
            points += [round(100 * x), round(100 * y)]
        if command == "M":
            out.append("M" + " ".join(map(number, points)))
            start = tuple(points[-2:])
        else:
            out.append(command.lower() + " ".join(number(v - current[k % 2]) for k, v in enumerate(points)))
        out[-1] = out[-1].replace(" -", "-")
        current = tuple(points[-2:])
    return "".join(out), (min(xs), min(ys), max(xs), max(ys))


def matrix_of(node: ET.Element) -> list:
    found = re.search(r"matrix\((.*)\)", node.get("transform") or "")
    return [float(v) for v in found[1].split(",")] if found else [1, 0, 0, 1, 0, 0]


def ink_of(fill: str) -> str:
    red, green, _ = (float(v) for v in re.findall(r"([\d.]+)%", fill))
    return "W" if green > 95 else "R" if red > 50 and green < 40 else "I"


def engrave(name: str) -> dict:
    root = draw(SOURCES / f"{name}.gabc")
    scale = WIDTH / float(root.get("width"))
    glyphs = {n.get("id"): " ".join(p.get("d") for p in n.iter(f"{SVG}path"))
              for defs in root.iter(f"{SVG}defs") for n in defs.iter(f"{SVG}g") if n.get("id")}

    def placed(m: list, down: float) -> list:
        return [scale * m[0], scale * m[1], scale * m[2], scale * m[3], scale * m[4], scale * m[5] - down]

    def staff_y(path: ET.Element) -> float:
        m = matrix_of(path)
        return scale * (m[3] * float(re.findall(NUMBER, path.get("d"))[1]) + m[5])

    lines = sorted(staff_y(p) for p in root.iter(f"{SVG}path") if p.get("fill") == "none")
    if not lines or len(lines) % 4:
        sys.exit(f"{name}: {len(lines)} staff lines, which is no whole number of rows")
    down = lines[0] - 4.35  # the top line where the source's scores have it
    tops = [y - down for y in lines[::4]]

    shapes = []  # (ink, path, box, is a staff line)

    def walk(node: ET.Element, ink: str):
        for child in node:
            tag = child.tag.replace(SVG, "")
            if tag == "defs":
                continue
            fill = child.get("fill") or ""
            mine = ink_of(fill) if fill.startswith("rgb") else ink
            if tag == "g":
                walk(child, mine)
            elif tag == "use":
                data = glyphs[child.get(HREF)[1:]]
                x, y = float(child.get("x")), float(child.get("y"))
                if data.strip():
                    shapes.append((mine, *outline(data, placed([1, 0, 0, 1, x, y], down)), False))
            elif tag == "path" and child.get("fill") == "none":
                y = staff_y(child) - down
                shapes.append(("I", "", (0, y, 0, y), True))
            elif tag == "path":
                shapes.append((mine, *outline(child.get("d"), placed(matrix_of(child), down)), False))
            else:
                sys.exit(f"{name}: a {tag}, which this script does not draw")

    walk(root, "I")
    boxes = [(ink, box) for ink, _, box, staff in shapes if not staff]
    # The last staff ends at its bar, the rightmost ink standing on it
    bars = [WIDTH] * (len(tops) - 1) + [max(b[2] for ink, b in boxes if ink == "I" and b[1] > tops[-1] - 3
                                            and b[3] < tops[-1] + 42)]
    if max(b[2] for _, b in boxes) > WIDTH + 1:
        sys.exit(f"{name}: a row runs past the page")

    ops = []
    for ink, data, box, staff in shapes:
        if staff:
            width = bars[max(i for i, top in enumerate(tops) if top <= box[1] + 0.1)]
            data = f"M0,{box[1] - 0.4:.2f}h{width:.2f}v0.8h-{width:.2f}Z"
        if ops and ops[-1][0] == ink:
            ops[-1][1].append(data)
        else:
            ops.append((ink, [data]))
    height = round(max(b[3] for _, b in boxes) + 2, 2)

    # A row ends midway between its lowest ink and the next row's highest
    ends = []
    for this, following in zip(tops, tops[1:]):
        low = max(b[3] for _, b in boxes if this - 15 < b[1] < following - 16)
        high = min([b[1] for _, b in boxes if following - 16 <= b[1] < following + 40] + [following])
        if high <= low:
            sys.exit(f"{name}: two rows touch")
        ends.append(round((low + high) / 2 / height, 4))
    ends.append(1.0)

    # The words' marks in reading order, the red ones gathered into a
    # verse's number and its star by turns
    marks = sorted((row, box[0], box[2], ink) for ink, box in boxes
                   for row in [max(i for i, top in enumerate(tops) if top - 16 <= box[1])]
                   if box[1] > tops[row] + 40)
    halves, last, wanted = [], None, False
    for row, left, right, ink in marks:
        if ink == "R":
            if last is None or last[0] != row or left - last[1] > 8:
                star = bool(last) and not last[2]
                if star:
                    wanted = True
                else:
                    halves.append(row)
                last = (row, right, star)
            else:
                last = (row, right, last[2])
        elif wanted:
            halves.append(row)
            wanted = False

    g.write_score(name, f"LVSCORE 1\n0 0 {WIDTH} {height:g}\n"
                  + "\n".join(f"{ink} " + "|".join(paths) for ink, paths in ops) + "\n")
    path = g.PLACES_DIR / "systems.json"
    systems = json.loads(path.read_text("utf-8"))
    systems[name] = ends
    path.write_text(json.dumps(systems, indent=0, sort_keys=True) + "\n", "utf-8")
    print(f"{name}: {len(tops)} rows; the half verses begin on {halves}")
    return {"file": name, "aspect_ratio": round(WIDTH / height, 4),
            **g.asset_of(g.SCORES_OUT / f"{name}.lvscore")}


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    print(json.dumps(engrave(sys.argv[1]), indent=2))
