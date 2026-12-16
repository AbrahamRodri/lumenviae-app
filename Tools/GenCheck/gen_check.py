#!/usr/bin/env python3
"""Checks that every generated file still matches what its generator writes.

Each generator is run in a scratch copy of the files it reads, never in the
repository: the copy keeps the repository's layout, since every generator
finds its inputs from its own location. Its outputs are then compared with
the checked-in ones. The working tree is left byte-identical, and the run
checks this (`git status --porcelain` before and after).

Offline by default. A generator that needs the network, or a cache that is
absent, is reported "skipped" and never fails the run; `--online` lets it
fetch.

Usage:
    python3 Tools/GenCheck/gen_check.py
    python3 Tools/GenCheck/gen_check.py --online
    python3 Tools/GenCheck/gen_check.py --only chants
    python3 Tools/GenCheck/gen_check.py --list

Python 3 standard library only.
"""
import argparse
import filecmp
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]


class Generator:
    def __init__(self, name, inputs, outputs, steps, regenerate,
                 needs_cache=None, offline=True, note="", skip_reason=None):
        self.name = name
        self.inputs = inputs          # paths (files or dirs, globs) copied into the scratch tree
        self.outputs = outputs        # paths compared after the run
        self.steps = steps            # commands run inside the scratch tree
        self.regenerate = regenerate  # the command a person runs to fix a stale output
        self.needs_cache = needs_cache
        self.offline = offline
        self.note = note
        self.skip_reason = skip_reason  # set when the generator cannot run on this machine


def api_library():
    """The API checkout's priv/library beside this repository, or None."""
    if os.environ.get("LUMEN_VIAE_API_DIR"):
        found = pathlib.Path(os.environ["LUMEN_VIAE_API_DIR"]) / "priv" / "library"
        return found if found.is_dir() else None
    common = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--path-format=absolute", "--git-common-dir"],
                            capture_output=True, text=True).stdout.strip()
    for base in [ROOT.parent, pathlib.Path(common).parent.parent if common else None]:
        if base and (base / "api" / "priv" / "library").is_dir():
            return base / "api" / "priv" / "library"
    return None


API_LIBRARY = api_library()

GENERATORS = [
    Generator(
        "prayer-book",
        inputs=["Tools/PrayerBook", "app/Resources/Library/prayer_book.json", "app/Data/RosaryPrayers.swift"],
        outputs=["Tools/PrayerBook/prayer_book.json"],
        steps=[["python3", "Tools/PrayerBook/export.py"]],
        regenerate="python3 Tools/PrayerBook/export.py   (then copy to the server's priv/rosary_audio/)",
        note="the words to record, from the app's copy of the Prayer Book",
    ),
    Generator(
        "chants",
        inputs=["Tools/Chants/generate.py", "Tools/Chants/chants.json", "Tools/ChantLines/*.json",
                "Tools/ChantLines/places/*.json", "app/Resources/Library/chant_library.json"],
        outputs=[],
        steps=[["python3", "Tools/Chants/generate.py", "--check"]],
        regenerate="python3 Tools/Chants/generate.py --text-only, take out/chant_library.json to the server, "
                   "then Tools/dev library-seed",
        note="chants.json and the line files against the app's copy of the library (words and lines only)",
    ),
    Generator(
        "library-seed",
        inputs=["Tools/LibrarySeed", "app/Resources/Library"],
        outputs=[],
        steps=[["python3", "Tools/LibrarySeed/seed.py", "--check", "--from", str(API_LIBRARY or "")]],
        regenerate="Tools/dev library-seed",
        note="the app's copies of the Prayer Book and chant library against the API checkout's priv/library",
        skip_reason=None if API_LIBRARY else "no API checkout with priv/library beside this one (LUMEN_VIAE_API_DIR)",
    ),
    Generator(
        "bundled-paintings",
        inputs=["Tools/BundledPaintings", "app/Assets.xcassets/*.imageset", "app/Data/BundledPaintings.swift"],
        outputs=["app/Data/BundledPaintings.swift"],
        steps=[["python3", "Tools/BundledPaintings/generate.py"]],
        regenerate="python3 Tools/BundledPaintings/generate.py",
        note="the digest of every painting the app carries, which says whether the server's is another",
    ),
    Generator(
        "true-devotion",
        inputs=["Tools/TrueDevotion/build_book.py", "Tools/TrueDevotion/verify_book.py",
                "Tools/TrueDevotion/chapters", "app/Resources/TrueDevotionBook.json",
                "Tools/TrueDevotion/VERIFICATION.md"],
        outputs=["app/Resources/TrueDevotionBook.json", "Tools/TrueDevotion/VERIFICATION.md"],
        steps=[["python3", "Tools/TrueDevotion/build_book.py"],
               ["python3", "Tools/TrueDevotion/verify_book.py"]],
        regenerate="python3 Tools/TrueDevotion/build_book.py && python3 Tools/TrueDevotion/verify_book.py",
    ),
    Generator(
        "icons",
        inputs=["Tools/IconAudit/draw.py", "app/Assets.xcassets/Icons/lv-*.imageset"],
        outputs=["app/Assets.xcassets/Icons/lv-*.imageset"],
        steps=[["python3", "Tools/IconAudit/draw.py"]],
        regenerate="python3 Tools/IconAudit/draw.py",
        note="the lv-* glyphs (lv-breviary is drawn by hand and left alone)",
    ),
    Generator(
        "sources-credits",
        inputs=["Tools/ContentSourcing/sources.py", "Tools/ContentSourcing/build_credits.py",
                "Tools/ContentSourcing/fetched.json", "app/Assets.xcassets/*.imageset",
                "Tools/ContentSourcing/licences/*.txt", "app/Data/SourcesAndCredits.swift"],
        outputs=["app/Data/SourcesAndCredits.swift"],
        steps=[["python3", "Tools/ContentSourcing/build_credits.py"]],
        regenerate="cd Tools/ContentSourcing && python3 build_credits.py",
        note="the Sources & Credits page's list, from sources.py and what fetch.py recorded "
             "(MANIFEST.md is rendered by build_manifest.py, which reads the encoded chants' sizes and is not checked here)",
    ),
    Generator(
        "scriptural-rosary",
        inputs=["Tools/ScripturalRosary/generate.py", "Tools/ScripturalRosary/cache",
                "Tools/ScripturalRosary/scriptural_rosary.json", "app/Data/ScripturalRosaryData.swift"],
        outputs=["app/Data/ScripturalRosaryData.swift", "Tools/ScripturalRosary/scriptural_rosary.json"],
        steps=[["python3", "Tools/ScripturalRosary/generate.py"]],
        regenerate="python3 Tools/ScripturalRosary/generate.py",
        needs_cache="Tools/ScripturalRosary/cache",
        note="reads the Douay-Rheims from cache/, or the network with --online",
    ),
]


def expand(pattern, base):
    if any(ch in pattern for ch in "*?["):
        return sorted(base.glob(pattern))
    path = base / pattern
    return [path] if path.exists() else []


def copy_in(gen, scratch):
    for pattern in gen.inputs:
        for src in expand(pattern, ROOT):
            dest = scratch / src.relative_to(ROOT)
            dest.parent.mkdir(parents=True, exist_ok=True)
            if src.is_dir():
                shutil.copytree(src, dest, ignore=shutil.ignore_patterns("__pycache__"))
            else:
                shutil.copy2(src, dest)


def differing(gen, scratch):
    """Outputs whose generated copy differs from the repository's."""
    stale = []
    for pattern in gen.outputs:
        real = {p.relative_to(ROOT) for p in expand(pattern, ROOT)}
        made = {p.relative_to(scratch) for p in expand(pattern, scratch)}
        for relpath in sorted(real | made):
            a, b = ROOT / relpath, scratch / relpath
            if not a.exists() or not b.exists():
                stale.append(f"{relpath} ({'missing from the repository' if not a.exists() else 'not generated'})")
            elif a.is_dir():
                cmp = filecmp.dircmp(a, b, ignore=["__pycache__", ".DS_Store"])
                stale += [f"{relpath}/{name}" for name in diff_tree(cmp)]
            elif a.read_bytes() != b.read_bytes():
                stale.append(str(relpath))
    return stale


def diff_tree(cmp, prefix=""):
    out = [prefix + n for n in cmp.diff_files + cmp.left_only + cmp.right_only]
    for name, sub in cmp.subdirs.items():
        out += diff_tree(sub, prefix + name + "/")
    # dircmp's shallow compare trusts size and mtime; check contents
    for name in cmp.same_files:
        if (pathlib.Path(cmp.left) / name).read_bytes() != (pathlib.Path(cmp.right) / name).read_bytes():
            out.append(prefix + name)
    return out


def porcelain():
    return subprocess.run(["git", "status", "--porcelain", "--untracked-files=all"], cwd=ROOT,
                          capture_output=True, text=True, check=True).stdout


def run(gen, online, verbose):
    if gen.skip_reason:
        return "skipped", gen.skip_reason, []
    if not gen.offline and not online:
        return "skipped", "needs the network (run with --online)", []
    if gen.needs_cache and not (ROOT / gen.needs_cache).exists() and not online:
        return "skipped", f"no cache ({gen.needs_cache}); run with --online to fetch", []
    with tempfile.TemporaryDirectory(prefix=f"gencheck-{gen.name}-") as tmp:
        scratch = pathlib.Path(tmp)
        copy_in(gen, scratch)
        env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1")
        for step in gen.steps:
            proc = subprocess.run(step, cwd=scratch, capture_output=True, text=True, env=env)
            if verbose and proc.stdout.strip():
                print("    " + proc.stdout.strip().replace("\n", "\n    "))
            if proc.returncode != 0:
                tail = (proc.stderr or proc.stdout).strip().splitlines()[-3:]
                return "failed", f"`{' '.join(step)}` exited {proc.returncode}: " + " / ".join(tail), []
        stale = differing(gen, scratch)
    return ("stale" if stale else "ok"), "", stale


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--online", action="store_true", help="let generators that need the network fetch")
    parser.add_argument("--only", action="append", help="check only this generator (repeatable)")
    parser.add_argument("--list", action="store_true", help="list the generators and what they write")
    parser.add_argument("-v", "--verbose", action="store_true", help="show each generator's own output")
    args = parser.parse_args()

    if args.list:
        for gen in GENERATORS:
            print(f"{gen.name:18} {', '.join(gen.outputs)}")
            if gen.note:
                print(f"{'':18} {gen.note}")
        return 0

    chosen = [g for g in GENERATORS if not args.only or g.name in args.only]
    unknown = set(args.only or []) - {g.name for g in GENERATORS}
    if unknown:
        sys.exit(f"unknown generator(s): {', '.join(sorted(unknown))}; see --list")

    before = porcelain()
    failures = 0
    counts = {}
    for gen in chosen:
        status, reason, stale = run(gen, args.online, args.verbose)
        counts[status] = counts.get(status, 0) + 1
        print(f"{status:8} {gen.name}" + (f": {reason}" if reason else ""))
        for path in stale:
            print(f"         stale: {path}")
        if stale:
            print(f"         regenerate: {gen.regenerate}")
        if status in ("stale", "failed"):
            failures += 1
    after = porcelain()
    if before != after:
        print("gen-check: the working tree changed during the run; this is a bug in gen-check")
        print(subprocess.run(["git", "diff", "--stat"], cwd=ROOT, capture_output=True, text=True).stdout)
        return 2
    summary = ", ".join(f"{n} {s}" for s, n in sorted(counts.items()))
    print(f"gen-check: {summary}; working tree unchanged")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
