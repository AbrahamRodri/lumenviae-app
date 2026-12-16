#!/usr/bin/env python3
"""Stages what placing a chant's lines on its score needs.

    python3 prepare.py <chant_library.json> <work dir> [chant id ...]

For each chant: `<work>/<id>/lines.txt` (its timed lines, numbered from
0), and for each score part N `partN.words.json` and `partN.png` (the
part with every engraved word numbered; see words.py). The scores are
fetched from the URLs the library names. Needs node with playwright.
"""
import json
import subprocess
import sys
import urllib.request
import zlib
from pathlib import Path

HERE = Path(__file__).parent


def main(library, work, only):
    chants = json.load(open(library))["chants"]
    for chant in chants:
        if only and chant["id"] not in only:
            continue
        folder = Path(work) / chant["id"]
        folder.mkdir(parents=True, exist_ok=True)
        lines = [f"{i}\t{line['latin']}" for i, line in enumerate(chant["lines"])]
        (folder / "lines.txt").write_text("\n".join(lines) + "\n")
        captions = []
        for n, part in enumerate(chant["score"]):
            captions.append(f"part {n}: {part['caption']}")
            out = folder / f"part{n}.words.json"
            if out.exists():
                continue
            packed = urllib.request.urlopen(part["url"]).read()
            ops = folder / f"part{n}.txt"
            ops.write_text(zlib.decompress(packed, -15).decode("utf-8"))
            boxes, render = folder / f"part{n}.boxes.json", folder / f"part{n}.render.png"
            subprocess.run(["node", str(HERE / "boxes.js"), str(ops), str(boxes), str(render)], check=True)
            result = subprocess.run(
                [sys.executable, str(HERE / "words.py"), str(boxes), str(render), str(out), str(folder / f"part{n}.png")],
                check=True, capture_output=True, text=True)
            print(chant["id"], n, result.stdout.strip())
            for scrap in (ops, boxes, render):
                scrap.unlink()
        (folder / "parts.txt").write_text("\n".join(captions) + "\n")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], set(sys.argv[3:]))
