# Taste

Abraham's choices, kept where a script can read them, and the evals that
score a skill against them. Started 16 December 2026 after the video
"Hill climbing with Claude Code".

## The decision log

`decisions.jsonl` holds one line per choice he made: the date, the area
(`app`, `store`, `paintings`, `meditations`), the thread, what was being
decided, what he chose, what he turned down, and his words or the note that
records them. Picture choices name the files under the project's shared
folder.

**Add a line whenever he chooses.** Record what was shown and turned down as
well as what won: a rejection is worth as much as a pick. Quote his words.
Never add a choice he did not make.

## The design eval

`design/` scores the `lumen-design-taste` skill (`design/SKILL.md`).

- `cases.json`: 43 cases. Each is a brief and two options, as one picture
  (`cases/<id>.jpg`, A on the left, B on the right) or as two lines of
  words. 26 are open to whoever edits the skill (`train`), and 17 are held
  back (`test`). Whole threads are held back, not single cases.
- `key/design-key.json`: which option he chose. A judge must never read it.
- `build_cases.py`: builds the pictures, the cases and the key from the
  shared files and `word_cases.json`. The A and B sides are shuffled with a
  fixed seed.
- `score.py`: scores a judge's answers.
- `runs/`: the answers of every judge run so far.

A judge is a fresh model session that reads the skill (or nothing, for the
baseline) and `cases.json`, looks at every picture, and writes
`{"<id>": "A" | "B"}`. It is told to read nothing else.

## Scores, 16 December 2026

Three judge runs each (Sonnet).

| | Open cases (26) | Held back (17) |
|---|---|---|
| No skill | 20, 21, 23 | 15, 15, 16 |
| Skill, first version | 25, 25, 26 | 17, 17, 17 |

The gap between the lowest and highest run with no skill is 3 cases on the
open set and 1 on the held-back set. The skill's gain is larger than that on
the open set (about 4 cases) and just larger on the held-back set (about 2).

What this does and does not show:

- A judge with no skill already agrees with him about 85% of the time. Most
  of what he turns down is visibly busier than what he picks.
- The cases a judge got wrong without the skill are where his taste differs
  from a designer's default: a Latin name alone, no kinds under a title, one
  layout across sizes, a real phone, no pious headline, nothing lit.
- The eval is now at its ceiling, so there is nothing left to climb. It is a
  regression test until harder cases arrive.
- The person who wrote the skill also wrote the cases, so the held-back score
  flatters it. The scored version (`runs/skill-v1.md`) left out the two rules
  that came only from held-back threads (`SKILL.md` has them), but its store
  rules 1 and 2 still restate the two held-back store cases (`store-01`,
  `store-02`). Read 17 of 17 as "no worse", not as proof.

The true measure is rounds until he says yes on a new design. Count it from
the log.

## Next

New choices are the harder cases. When a design round goes against the
skill, add the case, score, change one rule, and keep the change only if both
sets hold.
