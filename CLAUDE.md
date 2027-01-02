# Lumen Viae - AI Reference Guide

> "Light of the Way" - A Catholic Rosary meditation and prayer companion app

## App Overview

Lumen Viae is an iOS app built with SwiftUI that guides users through praying the Rosary with meditations, scripture, and tracking. The app has an elegant, dark theme with gold accents inspired by traditional Catholic aesthetics.

## Core User Flow

```
Home Screen
    │
    ├── Featured card: today's mysteries ("Pray the Rosary", a chevron)
    │   └── Goes to: that day's mysteries' page
    │
    └── Rosary Mysteries Grid (the week's sets, then the Seven Sorrows:
        Joyful, Sorrowful, Glorious on Traditional, with Luminous after
        Glorious on Modern; VIEW ALL always lists all five)
        └── Tap any mystery card
            │
            ▼
The mysteries' page (SelectMeditationView) — one Rosary, three forms
    │
    ├── The mysteries' painting over the page's top half, the name on it, and
    │   three tabs beneath: Meditations · Scriptural · No Meditation (the
    │   Audio Rosary). The page changes in place; scrolled, the name and tabs
    │   stay at the head
    ├── Scriptural and No Meditation: the settings as open rows and PRAY, nothing else
    ├── Meditations: gallery of tiles (default) or ruled list (remembered),
    │   pinned sets on top; the funnel → "Kind of meditation" tray and the
    │   gallery/list switch stand on the first heading's line
    └── Tap a set
        │
        ▼
The Rosary's own page (RosaryConfirmPage — a set's, the Scriptural
Rosary's and the Audio Rosary's are the same page)
    │
    ├── The painting dissolving into the page, Back over it
    ├── Kicker, name in Cinzel, and for a set one italic line, "From" its book
    ├── The share glyph at the top right: the plain link to the share sheet,
    │   or a menu of Share and Pray with Others (live) where it can be
    ├── Rows only, no heading and no choices — Mysteries (not for a
    │   set), Voice & speed (the prayers' speed; meditations stay at 1×);
    │   a set's page has the settings as open rows instead (Voice and speed,
    │   Show words and beads, Save for offline)
    ├── On the beginner's path, a line before PRAY saying it begins on
    │   St. Alphonsus with the helps on, and a plain way to say no
    ├── Past the rows, a ledger for whoever scrolls (the Scriptural and
    │   Audio Rosaries' About, first mystery, From)
    └── "PRAY" (the screen's one gold act) — on a set's page "Read the
        first meditation" quietly beneath it, and never an estimated
        duration
        │
        ▼
Prayer Flow (5 Mysteries/Decades)
    │
    ├── 1st Mystery → 2nd Mystery → 3rd Mystery → 4th Mystery → 5th Mystery
    │   (Each mystery: Meditation + 10 Hail Marys + Glory Be; the Seven
    │   Sorrows chaplet is seven sorrows of seven Hail Marys each)
    │   One player for every form: every prayer said aloud from PRAY, the
    │   voice moving the beads; Back, play and Next at the foot; the
    │   Rosary's parts in a pill at the top; a speaker to mute the voice;
    │   the beads of the whole Rosary at the right edge, a tap away. A set
    │   with no recording opens as text to read.
    │
    ▼
Completion Screen
    │
    └── Journal Entry (Optional)
        │
        ▼
Return to Home
```

## Where the rest is

This file is the short version. The full reference is in `docs/ai/`, split by
subject. Read the file for the part you are changing before you change it, and
update that file in the same commit when the behaviour changes. Put new detail
there, not here: this file loads into every session, so keep it near 15 KB.

| File | Read it when you touch |
|---|---|
| `docs/ai/rosary.md` | Which mysteries are today's, the 4 a.m. prayer day, mystery names, kinds of meditation set |
| `docs/ai/tabs.md` | Home, the tab bar, the Routine tab, its dot and reminders, Explore, or how a page is reached |
| `docs/ai/chapel.md` | The Chapel (archived, but its code is kept) |
| `docs/ai/settings.md` | Settings, About, feedback |
| `docs/ai/watch.md` | The Apple Watch app (built, not shipped), and any file it shares with the phone |
| `docs/ai/carplay.md` | The app on the car's screen (written, waiting on Apple's entitlement) |
| `docs/ai/icloud.md` | Keeping prayer the same on two iPhones, the iCloud entitlements, anything saved that should follow the reader |
| `docs/ai/architecture.md` | Any new file, or to find where something lives: the source tree with a line on each part |
| `docs/ai/built-prayer.md` | The Rosary's player, its audio, the Scriptural and Audio Rosaries |
| `docs/ai/built-prayer-book.md` | The Prayer Book, Novenas, My Prayers |
| `docs/ai/built-chant-library.md` | The Chant Library, its player, scores and search |
| `docs/ai/built-liturgy.md` | The Missal ("The Mass") and the Office ("Hours of Prayer") |
| `docs/ai/built-reading.md` | Spiritual Reading, True Devotion, How to Pray, the Marian Library, In Scripture |
| `docs/ai/built-first-run.md` | Onboarding, What's New, the first-use tour |
| `docs/ai/built.md` | Progress, Journal, the Consecration, archived pages, reminders, bundled sets, offline, personalization, widgets; also "Not built yet" |
| `docs/ai/design-system.md` | Anything visible: colours, type, icons, motion, hairlines, sheets |
| `docs/ai/technical-notes.md` | Navigation, links, persistence, tests and snapshots, formatting, where data comes from |
| `docs/ai/content-api.md` | Meditation content, labels, any call to the server |

## Architecture in brief

SwiftUI, iOS 17 and later, `@Observable` view models, no UI-test target.
Building needs Xcode 26.

- `app/appApp.swift` is the entry; `ContentView` holds the tab switch and the
  app's one `NavigationStack`, driven by `AppRouter` (`AppRoute`). The
  Consecration tab hosts its own stack as a sibling. Do not nest it.
- `app/Models` (API models, SwiftData models, pure rules), `app/ViewModels`,
  `app/Views/<feature>`, `app/Components` (shared views), `app/DesignSystem`,
  `app/Data` (bundled content), `app/Services` (network, audio, caches,
  stores), `app/Resources`.
- SwiftData keeps prayer sessions, journal entries, consecration and reading
  progress. UserDefaults keeps settings, favourites and the resume snapshot.
  Application Support keeps offline content and caches.
- Meditation sets, narration, the Prayer Book's words and the chant catalog
  come from the server (`https://www.lumenviae.org/api`), and so do changes to
  the paintings and the mysteries. Draw a painting by name through
  `PaintingSource` or the views built on it, never `UIImage(named:)`. The journal, streaks
  and reading places never reach our server: they leave the device only for
  the reader's own iCloud, if they turn on Keep in iCloud
  (`docs/ai/icloud.md`). What the app does report is an
  anonymous note for every finished Rosary (its set, or its form and
  mysteries; whether aloud; the app's version) and that one of eight other
  devotions was done, never which (`PrayerReport`, sent once by
  `PrayerReporter`). A Rosary led live passes through our server to the
  guests and is not kept (`TogetherSession`). Debug, simulator and TestFlight builds mark theirs as
  tests. Change what is sent only with the Privacy Policy, the privacy
  manifest and `docs/ai/content-api.md` ("What the app reports, whole").

## Key rules

`Tools/dev lint` checks several of these. The reasons are in the files above.

**Design**
- Colours come from `AppColors`. A hex belongs only in a theme's palette
  (`Theme.swift`) or, for a thing's own colour, in `FixedColors.swift`.
- Fonts come from `AppFonts`, never `Font.custom` at a call site. Long text
  goes through `ReadingText` or `PrayerText`.
- `ph-*`, `ch-*` and `lv-*` glyphs are drawn through `AppIcon`. One glyph per
  door, the same everywhere. SF Symbols only where the system's own vocabulary
  is the point (the ±10s skips, swipe and menu actions).
- Every hairline is `AppLine.hairline`, never `0.5`.
- Every `.sheet` carries a `.presentationBackground` (or `.sheetGround()`), and
  every `.sheet` and `.fullScreenCover` carries
  `.dynamicTypeSize(...DynamicTypeSize.appMaximum)`; the Rosary's players and
  their sheets go to `.playerMaximum`.
- A page that hides the system bar draws its own Back in every branch.
- Recurring motion uses a named `Motion`. Honour Reduce Motion.
- One filled gold act per screen. Tap targets are at least 44pt.

**Prayer and content**
- Never show an estimated duration.
- The prayer day turns at 4 a.m. (`PrayerDay`); what the Church's calendar
  decides stays on the calendar day.
- `ScheduleService`'s Traditional schedule must stay identical to the server's
  `LumenViae.LiturgicalCalendar`. Change both together.
- Never invent a translation or a prayer text. Meditation sets are verbatim
  from public-domain editions.
- Files marked GENERATED are written by a script in `Tools/`. Edit the source
  and rerun it.

**Tests**
- Suites are Swift Testing in `appTests/`, with snapshot tests of the main
  screens. Do not update past the two package versions the lock pins on purpose
  (`docs/ai/technical-notes.md`, Snapshot tests).

### Concurrency

The target builds with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and
`SWIFT_APPROACHABLE_CONCURRENCY = YES`. Consequences worth knowing before you
write concurrent code here:

- Every type is `@MainActor` unless it says otherwise. Pure data types that get
  decoded off the main actor need `nonisolated` on the conformance
  (`struct MeditationSet: nonisolated Codable`) or the whole type
  (`nonisolated struct TrueDevotionBook`).
- `nonisolated async` functions **inherit the caller's isolation** under
  approachable concurrency — they do not automatically leave the main actor.
  Use `@concurrent` when work genuinely must run off it (the offline
  download, the library's parse and audio downloads, the rosary pack and
  the artwork cache all do, and so does a chant score's read from disk).
- SwiftUI may read a `Layout`, a `LayoutValueKey`, or a value
  `onGeometryChange` measures off the main actor, so those types are marked
  `nonisolated` (`ChapelGridLayout`, `ChapelSpanKey`, `ChapelChipFlow`, the Prayer Book's
  `WordFlow`, onboarding's `WordsExtent`, the meditation shelf's
  `ChipFlowLayout`);
  under default MainActor isolation a new one needs the same, and the
  Swift 5 mode below won't insist on it.
- The target is still in the **Swift 5 language mode** (`SWIFT_VERSION =
  5.0`, no `SWIFT_STRICT_CONCURRENCY`), so most data races are not
  diagnosed; don't read a clean build as proof of safety.

### Design Principles
- **Build for flexibility:** Even though Luminous mysteries aren't in the default schedule, data models and UI should support all five categories (the Seven Sorrows included) equally. Schedule logic should be configurable, not hardcoded.
- **Separation of concerns:** Keep schedule/calendar logic in `ScheduleService`, which holds both weekly schedules and is the one place feast-day overrides would go.
- **Content-driven:** Mystery data (titles, scriptures, meditations) should be stored as data files, not hardcoded in views.

## Glossary

- **Decade:** One Our Father + 10 Hail Marys + Glory Be and the Fatima Prayer (one mystery)
- **Mystery:** A scene from Jesus/Mary's life to meditate on
- **Rosary:** Full prayer = 5 decades (one set of mysteries)
- **Chaplet:** A devotion prayed on its own beads — here the Servite
  chaplet of the Seven Sorrows (seven sorrows of seven Hail Marys, no
  Fatima Prayer); not a shorter Rosary

## Developer Tools

A debug build can be launched on a tab, for screenshots and checks a
simulator cannot tap to: `SIMCTL_CHILD_LUMEN_VIAE_TAB=prayers xcrun
simctl launch …` (`AppRouter.launchTab`; the name is an `AppTab` case),
on another day with `SIMCTL_CHILD_LUMEN_VIAE_TODAY=2026-10-01`, and on
a chant's page with `SIMCTL_CHILD_LUMEN_VIAE_CHANT=<chant id>`
(`AppRouter.init`; an unknown id opens the not-found page), and on a
Spiritual Reading book's page with
`SIMCTL_CHILD_LUMEN_VIAE_BOOK=<book id>` (`imitation-of-christ`,
`story-of-a-soul`; the ids are `LibraryCatalog`'s).
`SIMCTL_CHILD_LUMEN_VIAE_ROUTE` opens a page or a prayer by name
(`missal`, `howToPray`, `mysteries:joyful`, `prayer:sorrowful:1:4`,
`rosaryAloudPrayer:joyful`…; `AppRouter.launchRoute` lists them), which
the App Store screenshots use (`Tools/AppStore/screenshots`).
`search` (or `search:prayers`, `search:chant`, opened from that page)
opens the one search, and `SIMCTL_CHILD_LUMEN_VIAE_SEARCH=<words>` types
words into it with the keyboard up: a simulator tap cannot type into the
search field, so walks of search use these.
With the tab set to `consecration`,
`SIMCTL_CHILD_LUMEN_VIAE_CONSECRATION` opens it on `day:<n>` (the days
before it prayed), `scheduled` (waiting for its Day 1) or `none` (the
feast chooser), replacing any consecration in that simulator
(`ConsecrationViewModel.debugApplyLaunchState`).

**Testing is silent** (Abraham, 15 Nov 2026: "are you able to do testing
without audio from now on so I dont hear it"). Launch every debug run,
screenshot and recording with `-LVMuteAudio YES` (`SilentTesting`; give
it the YES, or the next launch argument is read as its value): every
recording, bell and sound preview plays at no volume, and the unit tests'
host is always silent. Never in a release build.

**Offline can be walked on a simulator** with `-LVOffline YES`
(`OfflineTesting`, debug only): every http and https request the app's
sessions make fails as a phone with no signal does, so the bundled books,
the kept copies and every "comes with a connection" line can be seen. A
new `URLSession` starts from `URLSessionConfiguration.app`, not
`.default`, or it stays online under the flag. The system player's
streams and the shelf's background downloads are not reached.

`Tools/dev` is the door to everyday tasks: `Tools/dev check` runs lint,
the generated-file check, the build and the tests. Run tests with
`Tools/dev test`, which uses the checkout's own simulator ("LumenViae Dev",
or one a worktree borrows from "LumenViae Dev 2" to "7"), never the booted one, and
waits for one of two build slots on the Mac. Run the full suite once per
change; `Tools/README.md`, "How much to test", says when. Fix a new `Tools/dev lint` error rather than baselining
it. Every tool is listed in `Tools/README.md`.

Releases go through `Tools/dev asc` (`Tools/AppStore/README.md`). Every
change it makes is a dry run without `--confirm`. Keep the version
current: at the start of release work run `Tools/dev asc versioning` and
apply what it lists. A build number is yours to raise, but ask Abraham
which number a new marketing version takes. Never run `asc submit
--confirm` without his yes in chat for that version.
