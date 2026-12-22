#!/usr/bin/env python3
"""Cut the plain chant out of a recording sung in its liturgical form.

Verbum Gloriae records many chants as they are sung in church: a song to
Mary with its versicle, "Oremus" and collect after it, a hymn of
Benediction with the priest's prayer, an "O" antiphon with the whole
Magnificat between its two singings. The library keeps the chant alone.
A chant whose entry in chants.json carries "plain" is cut here from the
full recording, never re-encoded: the AAC packets between two silences
are copied, so what is kept sounds exactly as it did.

    "plain": { "lines": [1, 13], "end": 130.73,
               "score": ["chant-salve-regina-simple"] }

  lines   the first and last line kept, counted from 1 in the full
          recording's line file, Tools/ChantLines/full/<id>.json
  end     where the cut ends, in seconds of the full recording: inside
          the silence after the last line kept, just before the next
          voice, so the room's echo dies away first
  start   where it begins (0 when left out), inside the silence before
          the first line kept
  of      the chant whose full recording this is cut from, when it is
          another's (the Magnificat, sung plain inside "O Sapientia")
  score   the score parts kept, by file name, in order
  parts   where the full recording's lines name their score part, the
          numbers of the parts kept, in the same order as "score"
  rows    the row each line kept stands on, for a score engraved here
          (the Magnificat's; engrave.py prints one
          for each half verse)
  crops   for a chant engraved on one sheet with what is cut away (the
          refrain and its psalm): a new score part cut from the sheet,
          { "<new file>": { "of": "<the sheet's file>", "height": 80 } },
          everything below "height" (in the sheet's own units) left
          out. Where the chant ends part way along a line, "end" says
          where: { "below": 95, "ink": 356, "red": 340 } drops, on the
          lines below y 95, the ink from x 356 and the red from x 340,
          and ends the staff at the ink's x

full.json names each full recording (its URL, SHA-256 and size on the
server, where a file once stored is never removed) and the score parts
it had, so a cut can always be made again or undone. The full line files stay in Tools/ChantLines/full/.

For each such chant this script:

  1. takes the full recording (cache/full/, checked against its hash);
  2. checks that both ends of the cut fall in silence, and stops if
     either does not;
  3. copies the stretch into out/<id>.m4a;
  4. writes Tools/ChantLines/<id>.json: the lines kept, timed from the
     cut's start, each on the score part it keeps, and
     Tools/ChantLines/places/<id>.json: the row each kept line stands
     on, taken from the full recording's own places
     (places/full/<id>.json), never placed anew;
  5. cuts each sheet named in "crops" into out/Scores/<new file>.lvscore,
     with its rows (the sheet's rows above the cut) in places/systems.json;
  6. writes out/chant_library.json as generate.py --text-only does, with
     each cut chant's recording, duration and score parts, and stages in
     out/ every other file the library has, which
     `mix lumen_viae.upload_chants --source <out> --from <out>/chant_library.json`
     reads.

Usage:
    python3 plain.py                    # cut, write, stage everything
    python3 plain.py --cuts-only        # no staging of the untouched files
    python3 plain.py --recordings DIR   # full recordings from DIR/<id>.m4a
    python3 plain.py --only salve_regina_simple,adoremus

Requires ffmpeg and ffprobe (brew install ffmpeg, or set FFMPEG).

A cut is the same every time for the same ffmpeg, so a rerun after the
upload finds the library's own files and changes nothing.
"""

import json
import re
import shutil
import zlib
import subprocess
import sys
from pathlib import Path

import generate as g

FULL_INDEX = g.TOOL / "full.json"
FULL_LINES = g.LINES_DIR / "full"
FULL_PLACES = g.PLACES_DIR / "full"
FULL_CACHE = g.CACHE / "full"
# How far under the recording's own mean level the 0.2 s before a cut
# must be to count as silence
QUIET_DB = 15.0
# How far a cut may sit from the lines either side of it
SLACK = 0.3


def tool(name: str) -> str:
    if not g.FFMPEG:
        sys.exit("ffmpeg not found: brew install ffmpeg, or set FFMPEG")
    if name == "ffmpeg":
        return g.FFMPEG
    beside = Path(g.FFMPEG).with_name(name)
    found = str(beside) if beside.exists() else shutil.which(name)
    if not found:
        sys.exit(f"{name} not found beside ffmpeg")
    return found


def duration_of(recording: Path) -> float:
    out = subprocess.run([tool("ffprobe"), "-v", "error", "-show_entries", "format=duration",
                          "-of", "default=nw=1:nk=1", str(recording)],
                         capture_output=True, text=True, check=True).stdout
    return float(out.strip())


def mean_level(recording: Path, start=None, length=None) -> float:
    """The mean level in dB of a recording, or of a stretch of it."""
    cmd = [tool("ffmpeg"), "-hide_banner", "-nostats"]
    if start is not None:
        cmd += ["-ss", f"{max(start, 0):.3f}", "-t", f"{length:.3f}"]
    cmd += ["-i", str(recording), "-af", "volumedetect", "-f", "null", "-"]
    log = subprocess.run(cmd, capture_output=True, text=True, check=True).stderr
    found = re.search(r"mean_volume: (-?[\d.]+) dB", log)
    if not found:
        sys.exit(f"{recording.name}: no level could be read")
    return float(found.group(1))


def full_recording(chant: str, known: dict, given) -> Path:
    """A full recording, from --recordings or the server, checked."""
    FULL_CACHE.mkdir(parents=True, exist_ok=True)
    dest = FULL_CACHE / f"{chant}-{known['sha256'][:12]}.m4a"
    if dest.exists() and g.sha256_of(dest) == known["sha256"]:
        return dest
    dest.unlink(missing_ok=True)
    if given is not None:
        src = given / f"{chant}.m4a"
        if not src.exists():
            sys.exit(f"{src}: not there")
        shutil.copyfile(src, dest)
    else:
        g.fetch(known["url"], dest)
    if g.sha256_of(dest) != known["sha256"]:
        dest.unlink()
        sys.exit(f"{chant}: the full recording does not match full.json's hash")
    return dest


def full_lines(chant: str) -> dict:
    path = FULL_LINES / f"{chant}.json"
    if not path.exists():
        sys.exit(f"{path.relative_to(g.ROOT)}: the full recording's lines are needed to cut it")
    return json.loads(path.read_text("utf-8"))


def cut(entry: dict, index: dict, given) -> dict:
    """One chant's plain cut: out/<id>.m4a and its line file."""
    chant = entry["id"]
    spec = entry["plain"]
    source = spec.get("of", chant)
    if source not in index:
        sys.exit(f"{chant}: full.json has no recording for {source}")
    recording = full_recording(source, index[source], given)
    data = full_lines(source)
    lines = data["lines"]
    first, last = spec["lines"]
    if not 1 <= first <= last <= len(lines):
        sys.exit(f"{chant}: lines {first} to {last}, but the full recording has {len(lines)}")
    start = float(spec.get("start", 0.0))
    end = float(spec["end"])
    kept = lines[first - 1:last]

    # Both ends between the lines kept and their neighbours
    if start > kept[0]["start"] + 0.001 or (first > 1 and start < lines[first - 2]["end"] - SLACK):
        sys.exit(f"{chant}: starts at {start}, not between line {first - 1} and line {first}")
    if end < kept[-1]["end"] - 0.001 or (last < len(lines) and end > lines[last]["start"] + SLACK):
        sys.exit(f"{chant}: ends at {end}, not between line {last} and line {last + 1}")
    # ... and in silence
    whole = mean_level(recording)
    for name, at in (("start", start), ("end", end)):
        if name == "start" and start == 0:
            continue
        level = mean_level(recording, at - 0.2, 0.2)
        if level > whole - QUIET_DB:
            sys.exit(f"{chant}: the {name} at {at} is not in silence "
                     f"({level:.1f} dB, the recording's mean {whole:.1f} dB)")

    dest = g.AUDIO_OUT / f"{chant}.m4a"
    dest.parent.mkdir(parents=True, exist_ok=True)
    cmd = [tool("ffmpeg"), "-hide_banner", "-loglevel", "error", "-y"]
    if start > 0:
        cmd += ["-ss", f"{start:.3f}"]
    cmd += ["-to", f"{end:.3f}", "-i", str(recording), "-vn", "-c", "copy",
            "-map_metadata", "-1", "-fflags", "+bitexact", "-movflags", "+faststart", str(dest)]
    subprocess.run(cmd, check=True)
    duration = duration_of(dest)
    if abs(duration - (end - start)) > 0.25:
        sys.exit(f"{chant}: the cut is {duration:.2f}s long, {end - start:.2f}s was asked for")

    # The score parts kept, and each kept line on its new part
    source_parts = spec.get("parts")
    default_part = data.get("part")
    written = []
    for number, line in enumerate(kept, first):
        part = line.get("part", default_part)
        new = dict(latin=line["latin"], english=line["english"],
                   start=round(max(line["start"] - start, 0.0), 2),
                   end=round(min(line["end"] - start, duration), 2))
        if part is not None:
            if source_parts is None or part not in source_parts:
                sys.exit(f"{chant}: line {number} is on score part {part}, which \"parts\" does not keep")
            new["part"] = source_parts.index(part)
        written.append(new)
    method = data.get("method", "")
    note = f"cut from the full recording{'' if source == chant else ' of ' + source}, lines {first} to {last}"
    out = {"id": chant, "part": None, "method": f"{method}; {note}" if method else note, "lines": written}
    (g.LINES_DIR / f"{chant}.json").write_text(json.dumps(out, ensure_ascii=False, indent=2) + "\n", "utf-8")
    if "rows" in spec:
        if len(spec["rows"]) != len(written):
            sys.exit(f"{chant}: {len(spec['rows'])} rows for {len(written)} lines")
        write_rows(chant, written, [[0, row] for row in spec["rows"]])
    else:
        write_places(chant, source, lines, first, last, written, source_parts)
    print(f"{chant:26} {duration:6.1f}s of {index[source]['duration']:6.1f}s  lines {first}-{last} of {len(lines)}")
    return {"duration": duration}


def write_places(chant: str, source: str, lines: list, first: int, last: int, written: list, source_parts):
    """Where the kept lines stand on the kept score parts: the full
    recording's places, the same lines of them, on the parts' new numbers."""
    path = FULL_PLACES / f"{source}.json"
    if not path.exists():
        sys.exit(f"{path.relative_to(g.ROOT)}: the full recording's places are needed to cut it")
    places = json.loads(path.read_text("utf-8"))
    if len(places["lines"]) != len(lines) or places.get("words") != g.words_of(lines):
        sys.exit(f"{source}: its full places are not of its full lines")
    kept = []
    for number, place in enumerate(places["lines"][first - 1:last], first):
        if place is not None and source_parts is not None:
            part, system = place
            if part not in source_parts:
                sys.exit(f"{chant}: line {number} stands on score part {part}, which \"parts\" does not keep")
            place = [source_parts.index(part), system]
        kept.append(place)
    write_rows(chant, written, kept)


def write_rows(chant: str, written: list, kept: list):
    out = {"words": g.words_of(written), "lines": kept}
    (g.PLACES_DIR / f"{chant}.json").write_text(json.dumps(out, separators=(",", ":")) + "\n", "utf-8")


START = re.compile(r"\s*[Mm]\s*(-?[\d.]+)[ ,]+(-?[\d.]+)")
STAFF = re.compile(r"M([\d.]+),([\d.]+)h([\d.]+)v([\d.]+)h-[\d.]+Z$")


def crop(name: str, spec: dict, sheet: dict) -> dict:
    """A score part cut from a sheet: the drawing operations that begin
    above the cut (and, on the last lines, before the chant's end), on a
    page that much shorter. Returns the part as the document names it."""
    src = g.SCORES_OUT / f"{sheet['file']}.lvscore"
    g.SCORES_OUT.mkdir(parents=True, exist_ok=True)
    g.from_library(sheet, src)
    lines = zlib.decompress(src.read_bytes(), -15).decode("utf-8").split("\n")
    if lines[0] != "LVSCORE 1":
        sys.exit(f"{sheet['file']}: not a score this script can cut")
    x0, y0, width, full_height = (float(v) for v in lines[1].split())
    height = float(spec["height"])
    if not 0 < height < full_height:
        sys.exit(f"{name}: a height of {height} on a sheet {full_height} high")
    end = spec.get("end")
    kept = [lines[0], f"{x0:g} {y0:g} {width:g} {height:g}"]
    for op in lines[2:]:
        if not op.strip():
            continue
        kind, data = op.split(" ", 1)
        paths = []
        for path in data.split("|"):
            at = START.match(path)
            if not at:
                sys.exit(f"{sheet['file']}: a path with no starting point")
            x, y = float(at.group(1)), float(at.group(2))
            if y >= height:
                continue
            if end and y >= end["below"]:
                staff = STAFF.match(path)
                # A staff line: thin, and far wider than a bar or a ledger line
                if staff and kind == "I" and float(staff.group(4)) < 2 and float(staff.group(3)) > 100:
                    sx, sy, _, thick = staff.groups()
                    reach = float(end["ink"]) - float(sx)
                    path = f"M{sx},{sy}h{reach:g}v{thick}h-{reach:g}Z"
                elif x >= float(end["red" if kind[0] in "RT" else "ink"]):
                    continue
            paths.append(path)
        if paths:
            kept.append(f"{kind} " + "|".join(paths))
    g.write_score(name, "\n".join(kept))
    crop_rows(name, sheet["file"], full_height, height)
    part = g.asset_of(g.SCORES_OUT / f"{name}.lvscore")
    return {"file": name, "caption": sheet["caption"], "aspect_ratio": round(width / height, 4), **part}


def crop_rows(name: str, sheet: str, full_height: float, height: float):
    """A cut sheet's rows in places/systems.json: the sheet's own rows
    that end above the cut, as fractions of the new height, the last
    running to the foot. generate.py stops if a line stands on a row
    the cut left out."""
    path = g.PLACES_DIR / "systems.json"
    systems = json.loads(path.read_text("utf-8"))
    if sheet not in systems:
        sys.exit(f"{name}: places/systems.json has no rows for {sheet}")
    # The rows tile the sheet, each running down to where the next
    # begins, so a cut a little below a row's end keeps only its margin
    ends = [end * full_height for end in systems[sheet]]
    kept = [end for end in ends if end <= height + 1]
    if not kept:
        sys.exit(f"{name}: a height of {height} keeps no whole row of {sheet} (rows end at "
                 f"{', '.join(f'{e:.0f}' for e in ends)})")
    systems[name] = [round(min(1.0, end / height), 4) for end in kept[:-1]] + [1.0]
    path.write_text(json.dumps(systems, indent=0, sort_keys=True) + "\n", "utf-8")


def document(manifest: dict, cuts: dict) -> dict:
    """The server's document: chants.json's words, the line files, and
    each chant's files as the library has them or as they were cut."""
    library = g.library()
    known = {c["id"]: c for c in library["chants"]}
    known_scores = {p["file"]: p for c in known.values() for p in c["score"]}
    kept_scores = json.loads(FULL_INDEX.read_text("utf-8")).get("scores", {})
    ids = [c["id"] for c in manifest["chants"]]
    new = [i for i in ids if i not in known]
    if new:
        sys.exit(f"not in the library yet, run generate.py first: {', '.join(new)}")

    scores, audio, durations = {}, {}, {}
    for e in manifest["chants"]:
        chant = e["id"]
        if "plain" in e:
            parts = []
            crops = e["plain"].get("crops", {})
            for name in e["plain"]["score"]:
                if name in crops:
                    sheet = known_scores.get(crops[name]["of"]) or kept_scores.get(crops[name]["of"])
                    if sheet is None:
                        sys.exit(f"{chant}: no sheet named {crops[name]['of']} to cut {name} from")
                    part = crop(name, crops[name], sheet)
                    had = known_scores.get(name)
                    if had and had["sha256"] == part["sha256"]:
                        part["url"] = had["url"]
                    parts.append(part)
                    continue
                part = known_scores.get(name) or kept_scores.get(name)
                if part is None:
                    sys.exit(f"{chant}: no score part named {name} in the library or full.json")
                parts.append(part)
            scores[chant] = parts
        else:
            scores[chant] = known[chant]["score"]
        if chant in cuts:
            audio[chant] = g.asset_of(g.AUDIO_OUT / f"{chant}.m4a", known[chant]["audio"])
            durations[chant] = cuts[chant]["duration"]
        else:
            audio[chant] = known[chant]["audio"]
            durations[chant] = known[chant]["duration"]

    timed = g.read_lines(set(ids), durations, {i: len(scores[i]) for i in ids})
    chants = [g.doc_chant(e, durations[e["id"]], scores[e["id"]], audio[e["id"]],
                          known[e["id"]]["source_url"], timed.get(e["id"], []))
              for e in manifest["chants"]]
    return {"groups": g.doc_groups(manifest), "chants": chants}


def stage(doc: dict):
    """Every file the upload reads that out/ does not hold yet, from the
    server."""
    g.SCORES_OUT.mkdir(parents=True, exist_ok=True)
    for chant in doc["chants"]:
        recording = g.AUDIO_OUT / f"{chant['id']}.m4a"
        if chant["audio"]["url"]:
            g.from_library(chant["audio"], recording)
        for part in chant["score"]:
            if part["url"]:
                g.from_library(part, g.SCORES_OUT / f"{part['file']}.lvscore")
    # A recording staged for a chant the document no longer cuts or holds
    names = {c["id"] for c in doc["chants"]}
    for stale in g.AUDIO_OUT.glob("*.m4a"):
        if stale.stem not in names:
            stale.unlink()


def main():
    args = sys.argv[1:]
    given = None
    only = None
    if "--recordings" in args:
        given = Path(args[args.index("--recordings") + 1]).resolve()
    if "--only" in args:
        only = set(args[args.index("--only") + 1].split(","))
    manifest = json.loads((g.TOOL / "chants.json").read_text("utf-8"))
    g.check_groups(manifest)
    index = json.loads(FULL_INDEX.read_text("utf-8"))["recordings"]

    cuts = {}
    for entry in manifest["chants"]:
        if "plain" not in entry or (only is not None and entry["id"] not in only):
            continue
        cuts[entry["id"]] = cut(entry, index, given)
    if only is not None:
        print(f"{len(cuts)} cut; the document is written by a run without --only")
        return

    doc = document(manifest, cuts)
    if "--cuts-only" not in args:
        stage(doc)
    g.write_document(doc)
    left = sum(c["duration"] for c in cuts.values())
    print(f"\n{len(cuts)} chants cut: {left / 60:.0f} min kept")


if __name__ == "__main__":
    main()
