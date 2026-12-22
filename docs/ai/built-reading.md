# Built: True Devotion, the resource library, Spiritual Reading

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

- **True Devotion reader** — the full bundled book with per-chapter progress.
- **Resource library** — How to Pray the Rosary, Finding the Mysteries in
  Scripture, the Marian Library, St. Carlo Acutis, and The Devotion in
  Summary. **Each page is laid out for what it is, never from one
  template** (an earlier pass gave all five the same kicker-arch-ledger
  title page, and it fit none of them): the Marian Library is a
  library — the next feast featured in its painting over a strip of the
  year's dates, the dogmas as four Marian-blue tiles, Scripture as a
  thread, apparitions as year-led cards, the saints as a chronology of
  lifespans, the titles set as a litany; Carlo is a saint's page — his
  photograph full-bleed, a saying for today, his life as a dated
  timeline, his rule of life with the acts to keep it, the candle and
  prayer as a shrine; How to Pray is a course (below); In Scripture is a
  lectionary — pinned tabs per set, a card per mystery with its key
  verse readable without opening; the Devotion in Summary is a book
  digest — the cloth beside the title, the devotion in one sentence, a
  printed contents page with dot leaders, prayers and sayings as cards.
  They share the app's type, colour and ornament, not a layout. Every
  reading, entry, list and prayer lives in `Data/` (`MarianLibraryData`,
  `CarloAcutisData`, `HowToPrayData`, `MysteriesInScriptureData`,
  `TrueDevotionData.teaching`); a page's own framing copy — an intro,
  a lesson's connecting prose, a section's one-line gloss — still sits
  in its view.

  **Short readings are one type.** A Marian Library entry, a chapter of
  St. Carlo's life, one of Montfort's methods, a beginner's question and a part of the
  Devotion in Summary are all `LibraryReading`s on `ReadingShelf`s
  (`Models/LibraryReading.swift`; `LibraryReadings.locate(id:)` is the
  one lookup), pushed as `.libraryReading(id:)` and drawn by
  `LibraryReadingView`: shelf and place as kicker ("WHERE MARY
  APPEARED · 4 OF 8"), the saying as a `QuotedPassageText`, prose
  on a versal, named `parts` and two-column `tables` where the content
  has them, then a ledger of doors — **Feast day** (`KeptFeast`; a feast
  on the universal 1962 calendar opens that day's Mass through
  `.missalDay(Date)`; one kept only locally, or a saint raised to the
  altars after 1962 — Kolbe, Padre Pio, Carlo — is named with a note and
  no door), **Pray** (mysteries, a bundled prayer, or a `PrayerShortcut`
  act) and **Read more**. The foot steps along the shelf in place, like the
  chapter readers: the page fades out, the reading is swapped and the
  scroll put back to the top unseen, and it fades in. It once scrolled
  to the top with the old reading still showing, so the old title
  flashed before the new one; and it once re-identified the page with
  `.id()` inside the ScrollView, laying the two out together. A Read more
  door to a reading on **another** shelf pushes, so Back returns to the
  reading it came from; on the Marian Library's and St. Carlo's shelves the
  last door leads home to the reading's own library. Explore's search finds readings by title or dating line,
  and by shelf only when nothing matches by name. A reading that only
  informs is a card; add a door.

  **How to Pray is a course for someone who has never prayed the
  Rosary.** Its front is a drawn rosary whose beads light in the order
  they are prayed, then the course as a path of three lessons, each its
  own page (`RosaryLessonView`, `.rosaryLesson(n)`, 0-based; a lesson opened is
  marked with a check, never scored): I The Beads and the Order, II The
  Prayers (cards with how often each is said and "Say it with me", a
  line at a time), III The Mysteries (painted cards, how to dwell on
  one, this week). Continue turns to the next lesson **in place**, the
  way a library reading steps along its shelf (`RosaryLessonView.
  turnPage`): the page fades out, the lesson is swapped with the scroll
  put back to the top unseen, it fades in, and the new lesson is marked
  opened (`.task(id: lesson)`). It once popped the lesson and pushed the
  next in one tick, and on a phone in the Light appearance the page that
  arrived kept a pale Back capsule and black status-bar text over the
  dark page for as long as it was open — don't bring the route swap
  back. (Before that, a swap without `.id(lesson)` updated the page
  still scrolled halfway down and never marked it; the destination
  keeps its `.id`.) Coming back from the guide, which hides the bar,
  left the front page's status bar black the same way, so both course
  pages pin `.toolbarColorScheme(.dark, for: .navigationBar)`. "Say it with me"
  brings the prayer's card up under the chrome as it shrinks to its
  first line (a long one, the Creed, once collapsed out from under the
  finger and left the next prayer in its place), and the veiled line is
  itself the way on — a tap reveals it, where the eye already is —
  beside Next line, which stays for VoiceOver and for anyone who looks
  for it. Choosing a later step in Lesson I's order brings it to the
  top the same way, since the open step's words fold away above it. In
  This week, TODAY stands under the day's name so today's
  set is never cut to "Sorrowful Myster…". The front page lights the
  first lesson not yet opened as NEXT. The path ends on **Your First Rosary**, the guided
  Rosary (`GuidedRosaryView`, `.guidedRosary(MysteryCategory)`); beneath it, Questions
  Beginners Ask (`HowToPrayData.questions`) and Montfort's counsel. The
  beads lesson draws a rosary (`Components/RosaryDiagram.swift`) whose
  parts light as they are named; the guide draws the same one with the
  bead under the fingers lit and the beads behind it gold. Both speak
  `RosaryPart` (`Models/GuidedRosary.swift`: `RosaryMap.traversal` is
  the order the fingers travel, `GuidedRosary.steps(for:)` the whole
  Rosary as 75 steps — where you are, what to do in plain words, every
  prayer in full, each mystery announced on its own step with painting
  and fruit). The guide moves by Back and Next buttons, never a gesture
  to discover, and its Amen records "A Guided Rosary" through the
  completion screen, so it counts as the day's Rosary. With VoiceOver
  on, each step announces where it is as it arrives — the focus stays on
  Next, so a step once arrived in silence.

  **The guide keeps its place** (`GuidedRosary.Place`, UserDefaults
  `guidedRosary.place`, read through `@AppStorage`): a first Rosary is
  twenty minutes, and a call or a knock at the door — or the app closed
  — once meant the Sign of the Cross again, which the leave alert even
  said. It is kept from the Our Father on the first large bead, the step
  from which ✕ asks first (`firstKeptStep`), for a day as the Rosary's
  own resume is, with the seconds already prayed so the Prayer Record
  counts the praying and not the gap; it is let go at the Amen, on Begin
  again, when the hand comes back to the start, and when another
  Rosary is begun. It keeps the guide's length and the bead its step
  stood on (`Place.stepCount`, `Place.bead`, from `RosaryPart.key`), and
  is offered back only while both still match: a build that adds or
  moves a step would otherwise resume a kept place on another bead. A
  place kept before either was stored is offered while its step is in
  range. The welcome of the same mysteries says YOUR PLACE IS
  KEPT over a ruled row naming the part and the bead ("The First
  Sorrowful Mystery / The Agony in the Garden · 3 of 10"), the drawing
  lights that bead, and the foot is Begin again (in Back's slot) beside
  Continue — stacked, the quiet one over the act, where the largest text
  sizes will not fit them side by side. The course's last station and
  Lesson III's foot say the same and open those mysteries. A place in
  other mysteries is not offered on a welcome of these: the welcome
  says which mysteries will be prayed. It is not Home's resume card and
  must not become one — the guide is How to Pray's.

  A prayer opens on the pray-along screen through `.devotionPrayer(id:)`
  (`PrayAlongLaunch.opening`), found by `PrayerBook.prayer`, else `DevotionPrayers.find`, across the
  Rosary's prayers (`Data/RosaryPrayers.swift`, which How to Pray sets
  under each step of its bead chain) and the consecration's hymns and
  litanies. In Scripture's mysteries open `MysteryPassageView`
  (`.mysteryInScripture`), which sets the Scriptural Rosary's bundled
  Douay verses as running text, so both pages read one Gospel. The
  Marian Library opens on the next feast of Our Lady; St. Carlo's
  votive candle (a day, on device) stays, drawn on the bare page.
- **Spiritual Reading** — a curated shelf of public-domain classics
  (Imitation of Christ, Story of a Soul, Confessions, The Glories of
  Mary, The Practice of the Presence of God; each with a one-sentence
  blurb, which the shelf reads to VoiceOver and the book's page no
  longer shows) reached from the home page's reading shelf, Explore, and
  the Chapel's Library and Reading tiles. Nothing is bundled: the
  text is fetched from Project Gutenberg the first time a book is opened,
  cut into chapters on device (`LibraryBookParser`, per-edition rules in
  `Data/LibraryCatalog.swift` — Gutenberg serves CRLF, the parser
  normalizes it), and cached in Application Support/Library with a
  versioned filename (`LibraryService`, a separate client per the
  third-party rule).

  **The cutting rules are checked against the real editions, chapter by
  chapter — do not change one without re-running it.** `startPattern`
  says where the book proper begins (without it, Taylor's contents page
  opens a false chapter that swallows the whole preface); `stopPattern`
  where it ends; `dropPattern` removes a printer's mark; `notePattern`
  names a footnote marker, and matched paragraphs are lifted out of the
  prose into `LibraryChapter.notes` and set as an apparatus at the
  chapter's foot (180 citations in the Imitation, 166 in the Story of a
  Soul, thirty-four in one chapter alone). `chapterTitles` supplies
  titles for an edition that prints none — Pusey's thirteen books; the
  rest (`partPattern`, `headingOverrides`, `titleRunsToBlankGap`,
  `minimumChapterLength`) are in the catalog beside them.
  Every one of these rides in `editionFingerprint`, so correcting one
  book retires that book's cached parse and no other's.

  The books cut to (among others): Imitation 115 units — 114 chapters under four
  part headers, plus the exhortation to Holy Communion that opens Book IV
  as a unit of its own; Story of a Soul the Prologue, chapters I–XI, and the
  Epilogue (13); Confessions 13 books.

  **Audio is tied to the text** by `LibraryTrackMap`, from the catalog's
  `trackMapping`: `.sequential` where a recording gives each chapter its
  own file (Thérèse — 1:1, verified track for track; an
  `offset` covers front-matter tracks the text does not carry, and
  consecutive files a reader labelled "Part 1"/"Part 2" are gathered back
  into one reading),
  `.bookChapterRanges` where one file holds many (kept for such a
  recording, though none is offered now: the Imitation's LibriVox 575
  gathers ten chapters a file, so the Imitation has `librivoxID: nil` and
  no recording — restoring one means a per-chapter reading, not a
  remapping), `.bookSpans` where one book needs several files
  (Augustine, LibriVox 2601 — **the Pusey reading**, matching the text;
  the other complete Confessions is Outler's and must never be offered
  as the voice of this one). The alignment decides what the UI may
  claim: a track that reads one whole chapter offers HEAR THIS READ
  bare, one that holds more than this chapter adds "· from" and the
  chapter it starts at, rather than pretending the voice starts where the
  reader is. A DEBUG-only log prints any
  chapter left unmapped — a volunteer re-cutting their ledger is the
  way this drifts.

  A book may also name the speed its reader is best heard at
  (`preferredRate` — Thérèse's is 1.5, because Susan Morin's reading runs
  thirteen hours and forty minutes). That is the shelf's opening offer;
  the reader's own choice per book is remembered and outranks it. It is
  kept apart from the app-wide narration speed —
  `AudioService.setPlaybackRate(_:remember:borrower:)`, lent to the
  session by its track-navigation token and given back the moment
  another flow takes the arrows (`setTrackNavigation`) or claims the
  player (`AudioClaim`; a claim with a pace of its own lends that one
  instead, and the app's comes back when it ends), or when the
  listening session stops (`restoreRememberedRate(from:)`, which leaves
  a speed some other flow has borrowed since) — so a slow LibriVox
  volunteer never sets the pace of a Rosary. Its sleep timer ends the
  same way: with another flow taking the arrows or claiming the player,
  so "stop in thirty minutes" said to a book never stops a Rosary.

  The track ledger is cached under the **`librivoxID`**, not the edition
  fingerprint: swapping a recording has to retire the previous
  recording's ledger, and keyed on the edition it did not, so every
  chapter pointed at the wrong track.

  `LibraryListeningSession` owns playback **above the views**: a screen
  counts itself in and out (`enterScreen`/`leaveScreen`), and the
  reading ends when the last library screen is gone — never on a single
  view's `onDisappear`, which fires for a push, doesn't fire when a
  screen is torn out from under a pushed one, and fires spuriously for a
  cancelled back-swipe. It holds the shared player with a token, so a
  Rosary that claims the player simply silences this session's readouts.

  `BookReadingProgress` keeps **both places** — the chapter and
  paragraph the eye left, and the track and second the voice left — plus
  the `editionFingerprint` the reading place was made against, so a rules
  change lets go of an index that no longer means what it meant. All
  reads and writes go through `LibraryProgressStore` (reading written
  straight through, listening throttled to 5s and forced on pause, track
  change, leaving, and backgrounding).

  Reader: paragraphs drawn by `ReaderProseParagraph` (shared with True
  Devotion's chapter reader, not `ReadingText`) in `ReadingTypography`'s
  rhythm, sized from its own `readingTextScale` (15–26pt, the Aa), a
  versal initial (never on a paragraph that opens on a quotation mark —
  the book readers leave that one plain), a hairline place rule, "9 of 13", a ☰
  contents sheet with search, prev/next stepping in place so a
  114-chapter book never stacks 114 screens, paragraph-level resume via
  `.scrollPosition(id:)`, and follow-the-voice auto-scroll where the
  sounding track reads this whole chapter — `canFollowText` is the
  test, and it is false over a track holding ten chapters or a chapter
  split across five. The mapping is proportional (paragraph N of M at
  N/M of the reading), the same rule the prayer reader follows, since
  LibriVox gives no per-word timings. The page yields to the hand: any
  scroll the reader makes stops following for four seconds, and
  following's own travel is stamped so it is never mistaken for one.
  Its watcher is mounted in an overlay, never inside the lazy content —
  as the last child of the LazyVStack it would only be built once the
  reader had already scrolled past the whole chapter, so following
  would never start.
  Recordings can be saved per track (`LibraryAudioDownloads`, background
  URLSession) behind the missal's honest offline line — "1 of 13
  readings saved · 11 MB · about 188 MB more".

  **Two ways to keep a page, and they are not the same act.** Select a
  paragraph and the capsule offers NOTE, BOOKMARK, SHARE.

  A **note** is something the reader wrote, and the journal is still
  the app's one store for that — `keepAsReflection` composes the
  passage, its citation and the reader's own words into a
  `JournalEntry` carrying `bookID`. The three parts are stored as
  fields (`bookPassage`, `bookCitation`), not inferred by splitting
  the text: the text is what `JournalEntryEditorView` edits, and
  parsing it back apart meant an edited note lost its shape. On the
  journal's page and card the entry is taken apart again
  (`JournalEntry.keptPassage`, which falls back to the plain text if
  the reader has rewritten the passage) and the passage is set as a
  quotation (`Components/QuotedPassageText.swift`): the opening mark
  alone gilded, large in the display face and hung in the margin the
  way a pull quote's is, the words flush beside it in the italic, the
  citation under a dash without its rights note, and the reader's own
  words beneath as reading text — theirs is the paragraph that opens on
  the versal. `DropCapText` (under `ReadingText`, the journal and the
  missal) gilds the opening mark of any paragraph that begins on a
  quotation — a journal entry that opens on a saying — instead of hanging a
  small mark before a gilded letter, which fell one character too late
  and read as a misprint; `QuotedPassageText` is that same drawing in
  the italic, with a citation.

  A **mark** is a place and nothing else — no colour, no note, no
  count against the reader, and no review queue. It exists so a reader
  can walk back to a page that struck them. Marks are *not* a
  highlights library and must not grow into one.

  The two differ in durability, and honestly so: a mark on the shelf
  is a chapter and paragraph index, meaningful only inside one cutting
  of an edition, so `retire` lets marks go with the reading place when
  a catalog rule changes. True Devotion's marks are keyed
  `chapterID:paragraph` — stable only because its text is regenerated by
  appending, never by inserting a paragraph (see `Tools/TrueDevotion`);
  they are never retired. Journal notes hold the
  passage text itself and outlive every re-cut.

  Never a percentage, never a streak, never a count of chapters left
  unread. Time against a **recording** is allowed, because it is a
  fact about a file rather than a judgement of the reader — a chapter's
  listen chip ("27 MIN") and the reader's "12 MIN LEFT" are the
  recording's own lengths (the book page once also printed "2 h 5 m
  read · 7 h 26 m left in the book", and no longer does; see A book's
  page, below). A words-per-minute estimate is never allowed: True Devotion
  has no recording, so its act stays quiet rather than guessing — and
  neither True Devotion's contents nor the consecration day page print a
  reading time (both once did, words ÷ 200; removed Sept 2026).

  **A book's page** (`LibraryBookView`, the "Ring and index" pick, Oct
  2026, after a round of research into Apple Books, YouVersion, Hallow
  and Audible) is three things: the cloth with the title, the author
  and one inline gold act beside it ("Continue · III.V",
  `LibraryBookPlace.shortName`, or "Begin reading"); the daily reading
  goal as a ring card (`DailyReadingGoalCard`: the day's figure in the
  ring, "Daily reading goal" over "6 of 15 minutes today", ADJUST, the
  whole card opening `ReadingGoalSheet`); and one list of chapters, one
  line each with its numeral in a column of its own, read ones dimmed,
  the one being read lit. A book of parts pins each part's name over its
  chapters and stands the parts' numerals down the trailing edge, as
  Contacts stands its letters, to jump to a part. Only named parts count
  (`LibraryBookPlace.titledParts`): the front matter some editions print
  before their first part (the Glories of Mary's Introduction, the
  Practice's Preface) is never numbered, pinned or indexed, or Part First
  would read II. Where a book's chapters are cut into sections (the
  Glories of Mary's first eight, on the Salve Regina), each chapter's
  printed name stands once above its sections, in the page's list and
  the reader's contents sheet alike ("Chapter II · Our life, our
  sweetness": `LibraryChapter.group`; the rule changes the kept cut's key,
  `cutFingerprint`, and never `editionFingerprint`, which a reader's
  place and ribbons are tied to; with no connection after the update
  the cut the earlier build kept is read instead,
  `LibraryService.olderCutName`; cut by `groupPattern` and
  `groupMemberPattern`, drawn by `LibraryGroupBreakView`), so the
  sections' numerals no longer start over with nothing to say why. The
  list opens at the
  reader's place, two chapters before it showing, the rest folded into
  "39 earlier chapters" (`LibraryBookPlace.firstShown`). It once opened
  on a large cover over a blurb, a gold card three lines tall, a goal
  band between the act and the contents, and every part as a fold of
  two-line rows (the Third Book alone 59); the CEO found it cluttered,
  and those must not come back.

  The one figure the shelf does keep is **the day's measure**
  (`ReadingDayMeter`, the daily reading goal ring on a book's page and
  the DAILY READING GOAL band on True Devotion's, chosen in
  `ReadingGoalSheet`, headed "Daily reading goal" — it was "Today's goal",
  which did not say what it counted): minutes with a book open, or a chapter a
  day, toward a goal the reader set — a dial for today only, reset
  silently each morning, never carried forward, chained into a streak or
  counted against anyone.
