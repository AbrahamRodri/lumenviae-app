# Tools

The scripts that build, check and generate Lumen Viae. Start with
`Tools/dev`: it is the one door to the everyday tasks, and the other
tools are listed beneath it.

```bash
Tools/dev help      # every command
Tools/dev doctor    # is this Mac ready to build?
Tools/dev check     # lint, gen-check, build and test, with a summary
```

All Python here is Python 3 with the standard library unless a tool says
otherwise. Run everything from the repository root.

## Tools/dev

| Command | What it does |
|---|---|
| `doctor [--backend]` | Checks Xcode (26 or later), Swift, python3, the simulator runtime, the scheme, and the lint self-test. `--backend` also probes the server's `GET /healthz` (local `PORT`, or 8080, and production). This only reports and never fails. The backend's own `./dev.sh doctor` checks the server in full. |
| `build` | Builds the app for the tools' own simulator, one architecture, without booting it. |
| `test [-only appTests/Suite]` | Runs `appTests` on the tools' own simulator. |
| `run [--show]` | Builds, installs and launches the app on that simulator; `--show` brings Simulator.app forward. |
| `sim [udid\|boot\|shutdown\|erase\|delete\|release\|prune]` | The checkout's simulator, borrowed from a fixed set in a worktree; `release` gives it back, `prune` deletes old per-folder ones. |
| `before [REF]` | Builds and launches main (or `REF`) for "before" pictures in `~/Developer/.worktrees/before`, the one detached worktree every session shares: moved to the commit each time and built incrementally, one session at a time. |
| `clean` | Removes `.build/`. |
| `lint …` | The CLAUDE.md rules over `app/` (below). |
| `gen-check …` | Generated files against their generators (below). |
| `library-seed [--from DIR \| --live [BASE] \| --check]` | Copies the server's Prayer Book and chant library documents into `app/Resources/Library/`, from the API checkout's `priv/library` beside this one (or `LUMEN_VIAE_API_DIR`), with the server's `version` added (`LibrarySeed/seed.py`). |
| `check` | lint, lint self-test, gen-check, build and test, then a summary. |
| `hooks install\|uninstall\|status` | The opt-in git hooks (below). |
| `asc …`, `asc-test` | App Store Connect (below). |

**The tools' own simulator.** `test` and `run` use a simulator of the
checkout's own, created on first use (an iPhone 17 Pro on the newest iOS
runtime; `LUMEN_VIAE_SIM_NAME` and `LUMEN_VIAE_SIM_DEVICE` change either). The
main checkout's is "LumenViae Dev". A worktree borrows one of a fixed set,
"LumenViae Dev 2" to "LumenViae Dev 7" (`LUMEN_VIAE_SIM_POOL`, default 6), and
keeps it: sessions side by side never share a device, and the Claude app's
simulator panel is allowed each of the seven once rather than a new one for
every feature. A lease (`~/Library/Caches/LumenViaeDev/sim-leases`) passes on
when its worktree is gone (wt-env down releases it), or after a day unused
if that worktree holds no build slot; `Tools/dev sim release` gives one back early. All are the same
device type on the same runtime, so the snapshots agree. They never use the
booted simulator, because the live Simulator panel drives that one. The
before build has its own, "LumenViae Dev (before)". `Tools/dev sim prune`
deletes the shut-down "LumenViae Dev (<folder>)" simulators of removed
worktrees, left from before the pool.

**Build slots.** `build`, `test`, `run` and `check` take one of
`LUMEN_VIAE_BUILD_SLOTS` (default 2) slots on this Mac before they start,
across every checkout and session, and the rest wait their turn ("waiting for
a build slot", with the holders' PIDs and checkouts). Three builds at once
slow every one of them and have overloaded the Mac. A slot whose holder has
died is taken over; `LUMEN_VIAE_BUILD_SLOTS=0` turns the limit off.

**How much to test.** The full suite (about 1,850 tests, 3 minutes on top of
the build) runs once per change, on the SHA that goes to review, with the
reviewer working on that SHA at the same time. While building, run only the
suites a change touches (`Tools/dev test -only appTests/<Suite>`). After
merging main into a branch, build and run the touched suites again; run the
full suite again only when the merge needed a hand-resolved conflict in
Swift code. Merged main gets one full run per batch.

**Opening a debug build on a page.** A simulator cannot tap its way to
every screen, so a debug build reads three launch variables:
`SIMCTL_CHILD_LUMEN_VIAE_TAB=prayers` opens on a tab (an `AppTab` case),
`SIMCTL_CHILD_LUMEN_VIAE_TODAY=2026-10-01` on another day, and
`SIMCTL_CHILD_LUMEN_VIAE_CHANT=salve_regina_simple` on a chant's page (an
unknown id opens its not-found page). `SIMCTL_CHILD_LUMEN_VIAE_ROUTE=search`
with `SIMCTL_CHILD_LUMEN_VIAE_SEARCH=novena` opens the one search with
those words typed and the keyboard up (a tap cannot type into its field);
`AppRouter.launchRoute` lists every route. Pass them to `xcrun simctl launch`.

**Build products** go to `.build/DerivedData` in each checkout, and each
xcodebuild log goes to `.build/logs/<step>.log`. This keeps two worktrees
from sharing DerivedData. When a step fails, its errors and the log's tail
are printed, and the full log stays on disk.

## Checks

### Tools/Lint — the CLAUDE.md rules

```bash
Tools/dev lint                     # all of app/
Tools/dev lint app/Views/Foo.swift # only these files
Tools/dev lint --all               # baselined errors too
Tools/dev lint --list-rules
Tools/dev lint --self-test         # every rule against its fixtures
Tools/dev lint --update-baseline   # after a rule is added, or a hit accepted
```

Output is `path:line: rule-id message`. Lint only reads the source.

| Rule | Severity | From CLAUDE.md |
|---|---|---|
| `no-hex-color` | error | A hex belongs in a theme's palette (`Theme.swift`) or, when the colour belongs to a thing, in `FixedColors.swift`. |
| `hairline-half-point` | error | Every hairline is `AppLine.hairline`. Never use `lineWidth: 0.5` or a 0.5pt frame. |
| `icon-through-appicon` | error | `ph-`/`ch-`/`lv-` glyphs are drawn through `AppIcon`, never `Image("ph-…")`. |
| `font-through-appfonts` | error | Faces go through `AppFonts`, never `Font.custom` at a call site. |
| `sheet-background` | error | Every `.sheet` carries `.presentationBackground(AppColors.background)`, or `.sheetGround()`. |
| `sheet-type-cap` | error | Every `.sheet` and `.fullScreenCover` carries `.dynamicTypeSize(...DynamicTypeSize.appMaximum)`. |
| `system-symbol-glyph` | warning | SF Symbols are allowed only where the system's vocabulary is the point. |
| `nav-bar-hidden` | warning | A page that hides the system bar must draw its own Back in every branch. |

The sheet rules follow the content into the type it presents, the view
property it names, and helpers such as `sheetGround()`. `#Preview` blocks
and system controllers (the mail composer) are left out. A rule that
cannot be precise is a warning, and warnings never fail a run.

**The baseline** (`Tools/Lint/baseline.json`) holds the errors that stood
when a rule came in. Each entry is keyed by rule, file and a hash of the
matched line, so edits elsewhere in a file do not disturb it. A baselined
error is not printed and does not fail a run; a new one does. Fix a
baselined line and it drops out of the count, and the next
`--update-baseline` removes its entry.

**Adding a rule:** write a function in `lint.py` with `@rule(id, severity,
summary)`. Add `fixtures/<id>/hit.swift` (at least one finding) and
`fixtures/<id>/clean.swift` (none), then run `--self-test`. A rule with no
fixtures fails the self-test.

### Tools/GenCheck — generated files

```bash
Tools/dev gen-check            # offline
Tools/dev gen-check --online   # let a generator that needs the network fetch
Tools/dev gen-check --only chants
Tools/dev gen-check --list
```

Each generator runs in a scratch copy of the files it reads, never in the
repository. Its outputs are then compared with the checked-in files. The
working tree is left byte-identical, and the run checks this with
`git status --porcelain` before and after. A stale output is listed with
the command that regenerates it. A generator whose cache is absent
reports `skipped (no cache)` and does not fail the run.

| Name | Checks | Offline? |
|---|---|---|
| `prayer-book` | `Tools/PrayerBook/prayer_book.json` | yes |
| `library-seed` | `app/Resources/Library/*.json` against the API checkout's `priv/library` (`LibrarySeed/seed.py --check`); skipped when no API checkout is beside this one | yes |
| `chants` | `Chants/chants.json` and `ChantLines/*.json` against the app's copy of the library, `app/Resources/Library/chant_library.json` (`generate.py --check`) | yes |
| `bundled-paintings` | `app/Data/BundledPaintings.swift` against the paintings in `Assets.xcassets` | yes |
| `true-devotion` | `app/Resources/TrueDevotionBook.json`, `Tools/TrueDevotion/VERIFICATION.md` | yes |
| `icons` | the `lv-*` imagesets `draw.py` writes | yes |
| `scriptural-rosary` | `app/Data/ScripturalRosaryData.swift`, `scriptural_rosary.json` | only with `Tools/ScripturalRosary/cache/` |

### Git hooks (opt-in)

`Tools/dev hooks install` sets `core.hooksPath` to `Tools/hooks`, and
`Tools/dev hooks uninstall` removes it. Nothing installs them
automatically. `core.hooksPath` is repository config, so it applies to
every worktree of this clone.

- **pre-commit:** lints the staged Swift files under `app/` (new errors
  fail the commit). Runs gen-check when a generator, its inputs or its
  outputs are staged.

Skip a hook once with `git commit --no-verify`.

Commits and pull requests made with Claude keep their AI attribution (the
co-author line, and "Generated with Claude Code" at the end of a PR).

## Releasing: Tools/AppStore

`Tools/dev asc status` shows where a release stands, and `asc versioning` lists
what the project's version and build need before the next upload. `bump`, `archive`,
`upload`, `create-version`, `whats-new`, `attach-build`, `testflight` and
`submit` carry a release through App Store Connect with the team's API key,
which is kept in `~/.appstoreconnect` and never in the repository. Each of
these is a dry run without `--confirm`. **A Claude session asks Abraham in
chat before every `submit --confirm`.** Setup and the step-by-step flow
are in [AppStore/README.md](AppStore/README.md). `Tools/dev asc-test` runs
the tool's own tests. `listing`, `set-listing` and `screenshots` keep the
store page current, and `AppStore/screenshots/capture.sh` captures and
frames the App Store screenshots on a simulator of its own.

## Generators

Each writes files the app ships. Never hand-edit the outputs. Edit the
generator's input and rerun it. `Tools/dev gen-check` reports when they
have drifted apart.

| Tool | Input | Writes | Notes |
|---|---|---|---|
| `Chants/generate.py` | `Chants/chants.json`, `ChantLines/*.json`, the library's files on the server, Verbum Gloriae | `Chants/out/`: every recording and score, and `chant_library.json` | What the API's `mix lumen_viae.upload_chants --source <out> --from <out>/chant_library.json` puts on S3 and in the server's document; then `Tools/dev library-seed`. `--text-only` needs no network; `--check` compares with the app's copy. A new recording needs ffmpeg and afconvert. |
| `LibrarySeed/seed.py` | the API's `priv/library/*.json` (or the live API) | `app/Resources/Library/prayer_book.json`, `chant_library.json` | Byte for byte, with the server's `version` added on the second line. `--check` reports a stale copy. Run through `Tools/dev library-seed`. |
| `Chants/plain.py` | `Chants/chants.json` (`plain`), `Chants/full.json`, `ChantLines/full/<id>.json`, the full recordings on the server | `Chants/out/<id>.m4a`, `ChantLines/<id>.json`, `Chants/out/chant_library.json` | Cuts the chant alone out of a recording sung with its versicle, prayer or canticle, by copying the audio between two silences (no re-encoding), and stages what `mix lumen_viae.upload_chants` reads. Needs ffmpeg. |
| `Chants/engrave.py` | `Chants/engraved/<file>.gabc` | `Chants/out/Scores/<file>.lvscore`, its rows in `ChantLines/places/systems.json` | Draws a score its source does not write out in full (the plain Magnificat) with Gregorio. Needs lualatex with gregoriotex and pdftocairo. |
| `ChantLines/lines.py` | `ChantLines/src/<id>.txt`, the recordings | `ChantLines/<id>.json` | Times each line of a chant. See `ChantLines/README.md`. |
| `PrayerBook/export.py` | `app/Resources/Library/prayer_book.json`, the Rosary's prayer ids | `PrayerBook/prayer_book.json` | The server records the Prayer Book from this file. Copy it to the server's `priv/rosary_audio/`. `--check` reports a stale file. |
| `ScripturalRosary/generate.py` | the curated references in the script, the Douay-Rheims API | `app/Data/ScripturalRosaryData.swift`, `scriptural_rosary.json` | `--check`. The server reads the JSON. |
| `BundledPaintings/generate.py` | the paintings in `app/Assets.xcassets` | `app/Data/BundledPaintings.swift` | The digest of each, so the app never fetches a painting it carries. Run it when a painting is added or replaced. |
| `TrueDevotion/build_book.py`, `verify_book.py` | `TrueDevotion/chapters/*.txt` | `app/Resources/TrueDevotionBook.json`, `VERIFICATION.md` | See `TrueDevotion/README.md`. Append paragraphs and never insert them, because readers' marks are keyed by index. |
| `IconAudit/draw.py` | the drawings in the script | `app/Assets.xcassets/Icons/lv-*` | `make_sheet.py` renders the contact sheet. |
| `ContentSourcing/` | `sources.py` | paintings, chant candidates, `MANIFEST.md`, `app/Data/SourcesAndCredits.swift` | Fetches and verifies licences (`fetch.py`), renders the manifest (`build_manifest.py`) and the Sources & Credits page's list (`build_credits.py`). See `MANIFEST.md`. Needs Pillow. |

## Other tools

| Tool | What it is for |
|---|---|
| `ReminderSounds/README.md` | How each reminder sound in `app/Resources/` was made (the Candle Chime's ElevenLabs prompt and ffmpeg recipe), and how to add one. |
| `MotionSheet/sheet.swift` | Lays a simulator recording out as a contact sheet of timestamped frames, to judge an animation. See `MotionSheet/README.md`. |

## Claude sessions

A session working in this repo should:

- run `Tools/dev check` (or at least `lint` and `gen-check`) before
  proposing a commit
- run tests with `Tools/dev test`, so they use the tools' own simulator,
  never the booted one
- fix a new lint error rather than baseline it; baseline only when a rule
  is introduced
- keep the version current: run `Tools/dev asc versioning` at the start of
  release work and apply what it lists (see AppStore/README.md)

## Tools/Taste

Abraham's choices in one log (`decisions.jsonl`) and the evals that score a skill against them, starting with the design taste skill. See `Tools/Taste/README.md`.
