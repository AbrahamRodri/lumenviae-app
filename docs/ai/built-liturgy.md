# Built: the Daily Missal and the Divine Office

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

- **Daily Missal** — titled "The Mass" in the app (the door "Today's
  Mass", "Daily Missal" its secondary name; the plain-language rulings
  are `copy-audit/GLOSSARY.md` on `claude/copy-audit`: plain titles first,
  the Church's names second, never a bare "1962"; the parts of the Mass
  named in English from `MissalOrderData`'s map, the day's rank as Great
  Feast / Feast / Lesser Feast / Weekday through `DayRank` (a Sunday of
  the season, Advent, Lent or after Pentecost, is Sunday whatever its
  class; Easter, Pentecost and Trinity Sunday keep their feast), and a colour
  as "green vestments") — the 1962 propers for any day, reached from Today's
  Prayer on home, Explore, the Chapel's Liturgy tile and the Pray tray
  (and on a given day through `.missalDay(Date)`), as one scroll surface
  under a single collapsing header. Served live by the third-party Missale Meum API
  (`https://www.missalemeum.com/en/api/v5`, MIT, free to use) through
  `MissalAPIService` — deliberately a separate client from `APIService` so a
  third-party outage never looks like a Lumen Viae failure. A slip in
  Missale Meum's own text is mended as each section is decoded, from the
  network or the kept copy (`MissalErrata`: "afflictech" for "afflicteth"
  in Psalm 42 at the foot of the altar); the website mends the same one,
  so keep the two lists alike. The header is
  the screen's own chrome — circular back / ☰ / Aa buttons with a date pill
  absolutely centred — so, like the Office's hour reader, it hides the
  system bar and carries its own Back in every branch. The date pill reads "MON · 14 SEP" and its slot is inset clear of
  the ☰/Aa pair on both sides — the long form ran under ☰. The day is
  stepped a page at a time: ‹ › ride at the foot of the feast plate
  with the vestment dot and class between them, and "Return to today"
  adds a line beneath only once the reader has wandered.
  Its feast plate is the title (and commemorations) over that one row —
  no temporal-line kicker, and no separate rubric row; the plate once
  stacked all four 18pt apart and stood a third of the first screen.
  It **collapses with the scroll itself** (`CollapsingReaderPlate`, shared
  with the Office): its height is the scroll offset point for point, so
  the rail rides on the reading's first line until the plate is gone,
  cut from the top as it passes under the chrome. The offset is measured
  by `onGeometryChange` in global coords (GeometryReader *preferences* do
  not fire during scrolls here) and kept in `ReaderScrollOffset`, an
  observable only the plate reads, so a scroll frame redraws the plate
  and not the Mass. It once collapsed on a threshold-triggered animation
  (96 down / 44 back): the text slid under a plate that stood still, then
  the rail leapt a plate's height while the plate's words hung fading
  behind it — never bring that back. The section under the header and
  the chrome's crossfade are kept in the same observable and read only by
  the header's small views (`ReaderRail`, `ReaderProgressLine`, the
  chrome's centre), shared with the Office, never by the reader's body: a
  new section once laid the whole Mass out again mid-scroll and the rail
  stuttered. The rail and the progress line follow on `Motion.follow`, a
  spring with no bounce that keeps its speed when the section changes
  again mid-flight; a section is held until its top is 12pt back under
  the line (`ReaderSectionSpy`), so a page resting on a boundary does not
  flicker. The header's ground (`ReaderHeaderGround`) is whole down to the
  progress line with an 18pt dissolve beneath it; it was once a share of
  the header's whole height and the reading showed through behind the
  rail's names. Only the chrome's crossfade of the
  date pill into the feast's name keeps a threshold, with hysteresis
  (shown at half the plate, hidden again below three-tenths); a jump-to-section rail, a 1pt progress line,
  and optional posture cues (STAND · SIT · KNEEL) ride below, with the
  active section spied from each section's reported top. Section metadata —
  Latin/English names, posture, proper-vs-Ordinary tier — is bundled in
  `Data/MissalOrderData.swift`, keyed by the API's section ids; unknown
  sections (Candlemas rites, Holy Week) degrade to plain propers. The
  Ordinary is placed by **station** — propers and Ordinary parts share one
  ordered scale and are merged — rather than hung off named proper
  sections, so a day the API serves without a Prefatio still reaches its
  Sanctus (reading the Ordo's Common Preface in place of the day's) and
  one without a Communio still gets its Canon. A section's tier
  (`isProper`) decides only the diamond stud, never whether it is drawn,
  so "Today's texts only" keeps the day's own Preface. The Aa
  sheet sets language (writes the app-wide prayer language), stacked or
  side-by-side bilingual layout (side-by-side forces Both), a
  text size slider for the liturgical books (15–21pt, `missalTextScale`,
  which the citations and the Office's hours follow too), posture
  cues, a High Mass switch (off, the Low Mass; never "Sung" or "Spoken", Abraham, 1 Dec 2026), and Contents: "Whole Mass" (default)
  lays the **entire Ordinary** through the propers — Asperges (sung Sunday
  Mass) through the Last Gospel and the Leonine prayers — with the
  variable parts computed per day as best the data allows: Gloria falls
  away with violet/black/rose vestments, Credo belongs to Sundays and
  ranks I–II, Asperges and incensing to High Mass, the Leonine prayers to
  Low. The Ordo's Preface section is split so the day's own Preface
  stands between the Sursum Corda dialogue and the Sanctus; the Our
  Father carries its "Admonished by Thy saving precepts" introduction;
  the Offertory verse opens with the Ordinary's ℣ ℟ dialogue. The Ordo's
  single-sided rubric commentary and its "– Introit in today Mass –"
  placeholders are left out entirely. The propers' diamond stud is the
  only tier mark — nothing is dimmed. "Today's texts only" keeps the day's own
  texts alone (body, rail, ☰ index, progress denominator). The first open
  asks, once, for the bilingual layout. Texts arrive as
  `[english, latin]` pairs whose line counts align, and pair line for line in
  the shared `MissalPassage*` views (also used by the Office and the Ordo
  page; the section list is built once per real change into `@State`, not
  derived in the body, which the scroll invalidates every frame); in stacked mode the translation is indented 20pt under its line.
  Citations (`*Ps 138:17*`) are small engraved caps in dim gold
  (`MissalReferenceText`); ℣ ℟ ✠ are rubricated in `Rubric.red`, the
  muted vestment red shared with every prayer (`MissalRubric.red` is only
  an alias); the sources' ☩ and bare `+` cross marks are
  normalised to the traditional ✠ in `missalLines`. The versal opens the
  day's Introit — the first proper, never the Ordinary before it, never
  in columns. Motion uses the design system's ease-out
  (cubic-bezier 0,0,0.58,1); the scroll offset is measured on the whole
  content column and section tops in content-space coordinates, which
  scrolling never moves. The column (and the Hours') is a plain VStack,
  not lazy, so a jump lands where it aims instead of correcting itself
  on arrival; while a jump travels the rail holds its target. The ☰ button
  raises the Order of Mass index sheet (the section being read lit and
  marked HERE, propers with their diamond, postures, tap to jump); the
  colophon ("THE MASS IS ENDED") links the full `OrdoMissaeView`. The date
  pill opens `MissalCalendarSheet`, a month grid — "AUGUST 2026", vestment dot per day from the year calendar,
  today ringed in gold, month chevrons — over a feast readout naming
  whichever day is under the finger (today's until one is: pressing a day
  names it, lifting opens it), with an honest offline row
  beneath: how many of the month's days are cached, and SAVE to fetch the
  rest. Every fetched day is cached in Application Support/Missal (excluded
  from backup) via `MissalCacheService`, and after the first load today
  and the seven days after it, and the Ordo, are prefetched quietly — a
  chapel with no signal still gets the right page; the year's calendar is
  fetched (and kept on disk) the first time the calendar sheet opens; days
  more than 30 back are pruned.
- **Divine Office** — titled "Hours of Prayer" in the app, with "The
  Divine Office" its secondary name and one line saying what it is; each
  hour by its Church name alone (`CanonicalHour.plainName`, which reads
  `label`: Matins, Lauds, Prime, Terce, Sext, Nones, Vespers, Compline;
  Abraham, 1 Dec 2026: "just the latin for the divine office leave out
  the english". English names — Dawn Prayer, Evening Prayer, Bedtime
  Prayer — once stood over the Church's, and must not come back) — the pre-Vatican-II Breviarium Romanum (1960 rubrics,
  the 1962 books), reached from the Hours of Prayer row of Today's Prayer,
  Explore, the Chapel's Liturgy tile and the Pray tray. Served by our own API's `/office/*` endpoints
  (`GET /office/:date`, `/office/:date/:hour`, `/office/calendar/:year/:month`,
  `/office/versions`), which the Phoenix app assembles from the Divinum
  Officium engine — in production a private copy beside the API on its
  server (via `DIVINUM_OFFICIUM_BASE_URL`; see the backend's
  `docs/OFFICE_API.md`) — and parses into JSON. So `OfficeAPIService` is a
  separate client from `APIService`: an upstream engine outage
  (`office_unavailable`, retryable) must never look like the Rosary content
  failing. The version and language ride as explicit query params, pinned
  in `OfficeAPIService` (`rubrics-1960`, `english`) — a future version
  setting threads through there. Every cache file name
  (`OfficeCacheService`) carries the version but **not the language**:
  a language setting must add it there too, or English pages cached
  earlier will be served to someone who chose another language.

  **`DivineOfficeView` opens on the hour it is now** (the "hours page
  polish", Oct 2026). The page has one purpose — the present hour
  reachable in one tap — so it opens as an order of prayer's page does:
  the hour's own painting (`PrayerBookPainting.office`, below) run up
  under the bar and dissolving into the page, with the bar's veil
  (`toolbarBackground(.hidden)`, the order pages' `barVeil`); over its
  foot NOW · UNTIL NOON (`CanonicalHour.lapses`, "until noon", the
  words Home's row builds from `clockWord`), the hour's Church name,
  and the page's one gold act, PRAY at the inline size and content
  width. Then the day's feast and its rank and vestment, then the eight.
  It once opened on a sentence explaining the Divine Office, set the hour
  now in a 212-point lit lancet arch with a full-width "Begin Bedtime
  Prayer", and closed on an ornament and a paragraph of provenance; none
  of it should come back. The foot is one line, `OfficeCredit.line`
  ("Texts: Divinum Officium"), which the reader's foot shares.

  **Each hour hangs a painting of its own** (`PrayerBookPainting.office`
  in `OfficeReaderComponents.swift`), the scene its hour remembers, no
  two neighbours alike (`OfficeHoursTests`): Matins Gethsemane,
  Lauds the Resurrection, Prime the Song of the Lark, Terce Pentecost
  (the third hour, Acts 2:15), Sext the Crucifixion, Nones the Descent
  from the Cross, Vespers the Visitation (the Magnificat), Compline
  the Presentation (the Nunc Dimittis).

  Beneath it the eight stand in three groups — the night and the dawn,
  through the day (the little hours), evening and night — each strung on one strand of
  gold, each bead in its hour's own `skyColor`, so the strand runs dark
  through bright and back to dark over the day. A row is the hour's Church name, NOW on the present one; the time of day it once
  added beside the Church name repeated the name and the heading.
  The bar carries Back, the book's name, and **`ph-calendar-dots` as the
  only day-switching control** — an earlier draft's
  `‹ Thursday, 27 August ›` stepper was cut for costing most of the
  first screenful, and must not come back. The ledger never waits on the
  network: the hours are the hours, and the hour now is read from the
  clock.

  **English in the chrome, on both Office screens.** The engine answers
  in Latin — "III. classis", "S. Raymundi Nonnati Confessoris" — and
  Latin belongs in the prayer text, not above it. The class is mapped
  client-side (`OfficeRank.englishLabel`), and the feast name and the
  vestment colour, neither of which the breviary carries at all, are
  read from the **missal's** propers for the same date
  (`OfficeViewModel.missalDay`): the same 1962 calendar, already fetched
  and on disk. Silent and never awaited — with the missal unreachable
  the plate falls back to the breviary's own Latin and drops the colour.

  **`CanonicalClock`** (a `Services/` singleton) is the one place that
  says which hour it is now. It sleeps to each boundary rather than
  ticking, and refreshes on foreground; Home's Hours of Prayer row,
  the landing's head, and the strand's NOW mark all read it, so they
  roll over together. `CanonicalHour.beginsAtClockHour` is the single
  boundary table — `present(atClockHour:)` and the landing's "until
  noon" are both derived from it, because written separately they agreed only
  by accident. Boundaries are fixed clock times, not solar hours.

  **`OfficeHourView` is the missal's reader.** It hides the system bar
  and carries its own chrome: Back and a "..." menu holding Parts of
  This Prayer (the ☰ index) and Language and Text Size (the Aa sheet),
  which were two more round buttons beside the hour's name; the hour's
  painting under the chrome, run up past the status bar and dissolving
  into the day's two lines, risen and faded with the plate as the page
  scrolls (`OfficeHourPainting`, which reads the scroll itself, laid as
  a background of its own: in one stack with the page's colour it was
  laid from the glass's top, not the chrome's); a jump-to-section rail
  (faded 52pt at its right edge so it reads as scrollable), a 1pt
  progress line, and the active section spied from each section's
  reported top — the same `onGeometryChange` machinery, measured in the
  same content-space coordinates, for the same reasons. A name chosen
  on the rail or in the ☰ index stays lit while the page rests where the
  jump landed (`ReaderLanding`): the last section,
  "Conclusion", is short and never rises to the line, and the rail used
  to fall back to the name before it. The reader's first move of the
  page hands the rail back to the line.

  **The hour is named in the bar and nowhere else on the screen**, and
  the day is stated once beneath it, in two lines: the date with the
  day's class, then the feast. An earlier draft repeated the hour as a
  28pt heading under a bar already reading TERCE, carried the full Latin
  day-title, set a `TERTIA · III. CLASSIS` row, and hung a `‹ TODAY ›`
  stepper below all of it. All four are gone and must not come back —
  the chrome above the text is two lines and a rail, and the reading
  begins about a third of the way up the screen instead of halfway down.
  The date is kept *here* (unlike the landing) because the reader can be
  opened on another day and has no other way of saying which day's
  office you are in; it is a statement, not a control — **the day is
  chosen on the landing**, and the reader carries no calendar. The
  two-line plate collapses with the scroll, point for point, through the
  missal's `CollapsingReaderPlate` — no thresholds to tune to a plate's
  height, since the plate's own height is the whole travel. `OfficeReaderSection` cuts the
  hour into addressable sections (`OfficeSectionView` draws one), so
  the index and the rail can name and reach them, in English (a
  bilingual heading is the English alone, `displayName`; the index no
  longer sets the Latin beneath each part); an unnamed section
  is a continuation and is drawn but never listed. A jump to the
  **last** section anchors `.bottom`, not `.top`: the Conclusio is ten
  lines, cannot rise to the header, and the scroll would overrun the
  end and spring back.

  Its sheets are the missal's, minus what the breviary has no data
  for: `OfficeReadingSheet` (language, stacked/side-by-side, size) on
  `MissalSheetShell`/`MissalSheetChip` — no posture cues, no Ordinary
  scope, no High Mass — and `OfficeIndexSheet`, whose detent is
  computed from its own row count. The reading size is
  `missalTextScale`: the two are the same kind of page, and the sheet
  says so. Text still draws through
  `MissalPassageText`/`MissalPairedPassageText`/`MissalColumnPassageText`
  (the Latin and vernacular cells keep the engine's line structure, so
  they pair line for line). The versal opens the hour's first words
  **only when they are words** — an hour beginning "℣. Deus in
  adiutórium" would otherwise gild the versicle mark. The leaf closes
  on the scribe's `explicit`, said in English ("END OF LAUDS";
  it was "EXPLICIUNT LAUDES"), never on
  "Benedicamus Domino", which the Conclusio prints three lines above.

  `OfficeCalendarSheet` is the missal's month grid, and literally so:
  both sheets draw **`LiturgicalMonthGrid`** (the month in words beside the
  year — "AUGUST 2026", no longer in Roman numerals — chevrons, the weeks, the press-a-day-to-name-it readout) and supply
  only the three things that differ — the day's mark, what the day is
  called, and the offline row. They were two copies of the same four
  hundred lines, which is how the same defect came to be fixed twice.
  A day's name waits ("…") until its year's Missal names are answered
  for, with names or without (`holdsName`), so the breviary's Latin is
  never shown and then replaced.
  The Office's sheet names a day as its page does: the Missal's English
  where its year's calendar can be had (`OfficeViewModel.feastTitle`, the
  kept copy first), else the breviary's Latin. It once showed the Latin
  alone ("Feria VI Quattuor Temporum Adventus") under a page titled
  "Ember Friday of Advent".
  The office names no vestment colour, so each day is marked by
  **rank** instead (`OfficeRank`, parsed from "I. classis" and named in the
  Missal's words through `DayRank`), a gold dot
  that burns brighter for the greater feasts and not at all for a
  feria. A day counts as saved only when all eight of its hours are on
  disk — half a day is no use in a chapel with no signal.

  A month is recorded as loaded only once it has **arrived**: marking
  it before the fetch left a month that failed permanently blank, with
  every retry returning on the guard and nothing saying why. A month
  that cannot be reached says so and offers Try again. Stepping the
  month puts down any save in flight, and a download reports only while
  it still holds the token it started with.

  Hours and days cache in Application Support/Office via
  `OfficeCacheService`; after the first load, today's and tomorrow's
  hours are prefetched quietly and days more than 30 back are pruned.
  Every hour names its source — the texts are The Divinum Officium
  Project's work, and the footer credits it (`OfficeCredit.line`).
