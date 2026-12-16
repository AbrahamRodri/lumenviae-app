#!/usr/bin/env python3
"""Turns the placed lines into what the library serves.

    python3 build.py <work dir> <chant_library.json>

Reads each chant's place.json (see check.py) and numbered words, and
writes beside this folder:

  ../places/<chant id>.json  {"words": mark of the lines' Latin,
                              "lines": [[part, system] or null, ...]}
  ../places/systems.json     {score file: [where each system ends, ...]}

A system is one row of a score part, the staff with its words or a row
of words alone. The systems of a part tile it from top to bottom, so
each is named by where it ends, as a fraction of the part's height from
its top: the first begins at 0, the next where the one before it ended,
the last ends at 1. A line's system is the row its first word stands on.
"""
import hashlib
import json
import sys
from pathlib import Path

OUT = Path(__file__).parent.parent / "places"


def main(work, library):
    OUT.mkdir(exist_ok=True)
    chants = json.load(open(library))["chants"]
    all_systems = {}
    disagree = 0
    for chant in chants:
        folder = Path(work) / chant["id"]
        places = json.load(open(folder / "place.json"))["lines"]
        if len(places) != len(chant["lines"]):
            sys.exit(f"{chant['id']}: {len(places)} places for {len(chant['lines'])} lines")
        index = {}
        for n, part in enumerate(chant["score"]):
            data = json.load(open(folder / f"part{n}.words.json"))
            words, rows, height = data["words"], data["systems"], data["viewBox"][3]
            touched = set()
            for place in places:
                if place and place[0] == n:
                    if not (0 <= place[1] < len(words) and 0 <= place[2] < len(words)):
                        sys.exit(f"{chant['id']}: part {n} has no word {place[1]} or {place[2]}")
                    touched.update((words[place[1]]["system"], words[place[2]]["system"]))
            kept = []
            for i, row in enumerate(rows):
                mine = [w for w in words if w["system"] == i]
                wordy = sum(1 for w in mine if w["glyphs"] >= 2)
                if i in touched or (len(mine) >= 5 and wordy >= 0.8 * len(mine)):
                    kept.append(i)
            index[n] = {row: at for at, row in enumerate(kept)}
            ends = [1.0 if at == len(kept) - 1 else round(min(1.0, rows[row]["bottom"] / height), 4)
                    for at, row in enumerate(kept)]
            if part["file"] in all_systems and all_systems[part["file"]] != ends:
                # A score two chants share is one drawing with one set of rows. Each chant's
                # lines are numbered against its own reading of them, so two readings would
                # leave one chant's lines on the wrong rows
                sys.exit(f"{chant['id']}: its rows of {part['file']} differ from another chant's that shares it; "
                         "place both so that they keep the same rows")
            all_systems[part["file"]] = ends
        lines = []
        for line, place in zip(chant["lines"], places):
            if place is None:
                lines.append(None)
                continue
            part, first, _ = place
            words = json.load(open(folder / f"part{part}.words.json"))["words"]
            lines.append([part, index[part][words[first]["system"]]])
            if line["part"] is not None and line["part"] != part:
                disagree += 1
                print(f"{chant['id']}: the line \"{line['latin']}\" is on part {line['part']} in the library, placed on {part}")
        # The lines' Latin as one short mark (generate.py's words_of), so a chant whose lines
        # change afterwards is placed again rather than kept on rows that were another's
        mark = hashlib.sha256("\n".join(line["latin"] for line in chant["lines"]).encode("utf-8")).hexdigest()[:12]
        (OUT / f"{chant['id']}.json").write_text(json.dumps({"words": mark, "lines": lines}, separators=(",", ":")) + "\n")
    (OUT / "systems.json").write_text(json.dumps(all_systems, indent=0, sort_keys=True) + "\n")
    print(f"{len(chants)} chants, {len(all_systems)} score parts, {disagree} lines on another part than the library says")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
