#!/usr/bin/env python3
"""Checks a chant's place.json against its numbered words.

    python3 check.py <work dir>/<chant id>

place.json is {"lines": [[part, first word, last word] or null, ...]},
one entry for each line of lines.txt, in order. Prints every line whose
letters do not match the shapes in its words, and exits 1 if any.
"""
import json
import sys
from pathlib import Path


def main(folder):
    folder = Path(folder)
    lines = [l.split("\t", 1)[1] for l in (folder / "lines.txt").read_text().splitlines()]
    places = json.load(open(folder / "place.json"))["lines"]
    if len(places) != len(lines):
        sys.exit(f"{folder.name}: {len(places)} places for {len(lines)} lines")
    parts = {}
    bad = 0
    for n, (line, place) in enumerate(zip(lines, places)):
        if place is None:
            print(f"  {n}: no place  ({line})")
            continue
        part, first, last = place
        if part not in parts:
            parts[part] = json.load(open(folder / f"part{part}.words.json"))["words"]
        words = parts[part]
        if not (0 <= first <= last < len(words)):
            print(f"  {n}: words {first}..{last} are not on part {part}")
            bad += 1
            continue
        shapes = sum(w["glyphs"] for w in words[first:last + 1])
        letters = len(line.replace(" ", ""))
        if abs(shapes - letters) > max(4, 0.3 * letters):
            print(f"  {n}: {letters} letters, {shapes} shapes in words {first}..{last} of part {part}  ({line})")
            bad += 1
    print(f"{folder.name}: {len(lines)} lines, {bad} to look at")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main(sys.argv[1])
