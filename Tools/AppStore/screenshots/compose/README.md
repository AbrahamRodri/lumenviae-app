# The composed store art (4.5 and later)

The 4.5 screenshots, the product page header and search results videos, the
app preview and the banners were composed here, not by `frame.swift`: each
asset is an HTML page drawn at its exact size and photographed with
Playwright.

| File | What it makes |
|---|---|
| `gen.py` | One HTML page per still: the eight screenshots in English (`n0*`, `h3-cards`) and Spanish (`e0*`), the creative assets (`ca-*`) and the banners (`bn-*`) |
| `render.js` | Photographs the pages `gen.py` wrote: `node render.js <name prefix>` |
| `vid.py`, `film.js` | The header and search results video: a page whose `setT(t)` draws any moment, stepped a frame at a time, then encoded with ffmpeg |
| `cap.py`, `caprender.js`, `preview.py` | The app preview: captions over the recorded clips, cut together with ffmpeg |

They read an `a/` folder beside them, which is not kept in the repository:
the fonts (`app/Resources/Fonts`), the logo SVGs (the API repo's
`priv/static/images/logo`), the paintings by name as JPEGs (from
`app/Assets.xcassets`), the authors' portraits as `au_<name>.jpg`, and the
raw captures as `r_<language>_<scene>.jpg`. The captures, the clips and the
finished files of 4.5 are in the history of the branch
`claude/project-thread-pdpyot` (commit 4a7b949): `Tools/AppStore/screenshots/raw`
and `final`. The paths in the scripts are `/tmp/storeart`; change them to
where you work.

Words that the app has only in English are never translated for the Spanish
set: leave that scene's callout out instead.

Upload with `Tools/dev asc screenshots`, `asc preview` and `asc creative`
(`Tools/AppStore/README.md`).
