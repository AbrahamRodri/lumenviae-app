# Built: the smaller features, and what is not built

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

## Feature Status

### Built

- **Persistence** — SwiftData holds prayer sessions, journal entries,
  consecration progress, and reading progress (True Devotion's and the
  shelf's) — the five `@Model`s registered in `appApp`; UserDefaults holds
  settings, favorites, the resume snapshot and small per-page marks
  (lessons opened, St. Carlo's candle).
- **Progress** — streaks, history, and milestones, reached from the
  Chapel's Prayer Streak and Library tiles, Settings, and
  Explore's search, and pushed with the gold Back over the tab it was
  opened from. The page (`PrayerRecordPage`) is the streak card
  (`StreakWidget`: the flame, the week, and the next milestone by its
  days alone over its bar), the month's days prayed on soft gold discs,
  the Rosaries prayed by their mysteries, and what they were prayed for.
  The card is its one box; there is no list of milestones and no quote
  (Abraham, 24 Dec 2026: "very verbose and bulky"). What the Church calls
  a run of days is said on the finish page, on its day.
- **Journal** — entries after a Rosary or consecration day, written
  freely from the Journal page, or kept from a book as a note; searchable,
  editable, and entirely on device. It has no place in the bar (Prayers
  took it): its main door is the completion screen, WRITE A
  REFLECTION under DONE. That screen (`PrayerCompletionView`, its page
  `PrayerCompletionPage`; redrawn 16 Dec 2026, "less is more here") is the
  first mystery's painting dissolving into the night, the logo's mark
  drawing itself (`LogoMark`), YOU HAVE PRAYED over the mysteries' name,
  "12 DAYS IN A ROW" or "1 DAY SO FAR" as a plain line with a milestone's
  blessing under it on its day, and the line for after praying. It never
  says Amen, and counts no Rosaries. DONE, WRITE A REFLECTION and the ✕
  stand from the first frame, never animated in and outside the scroll;
  DONE and the ✕ go home whatever tab the prayer began on. The words
  scroll only when they must, on a small phone at the largest text size.
  The Journal page itself is pushed (`AppRoute.journal`, with the gold Back) from the
  Chapel's Journal tile and the Library tile's YOUR PAGES, and from
  Explore's search, which finds it by name and does not list it in Learn
  More, as Progress does. The page and every door to it say **Journal**
  and wear `ph-book-open` (the Chapel's tile included); the things written in it stay reflections.
  Before anything is written (`JournalEmptyPage`, 24 Dec 2026, "giving the
  prompts is nice its just crouded", "closer to old look") it is the open
  book, the day's three questions (`JournalPrompts`) as ruled rows that open
  the editor with the question as the title, and Write Your First Reflection.
  In the editor (`JournalEntryEditorView`) the title or question is set
  whole, with no box, hint or count round it, and words not saved are
  asked about before they go (Cancel asks; the page cannot be swiped away).
  In the list the first cards come up one after another, a reflection just
  kept rises into its place and one deleted closes up, and a card opens into
  its page and goes back into it (`paintingDoor`). Search is ready to type,
  finds by a mystery's name with or without accents, and puts its filter
  away with its field.
- **33-day Consecration** — feast-day selection, per-day scripture and reading,
  bilingual prayers, journal prompts, and a completion rite. The tab's day page
  (`ConsecrationDayOverviewView`) opens on the period's painting behind
  the page's head, hung as Prayers and Chant hang theirs (`TabHeadPainting`,
  1 Jan 2027), and over its foot, where their heroes stand, the day's
  badge, the day's title and the one gold act. It was
  the home screen's arch with six lines piled over the figures (the
  period's line and a ruled feast label and date among them), which
  Abraham asked to be rid of (16 and 17 Dec 2026: "how all the text
  stacked on each other", "letting go of the world get rid of"); he kept
  the cards, having turned down a barer page ("i like what we have just
  need visual polish"). Then a column of gold-hairline cards, evenly
  spaced: the prayers under one slim language track, the reading as four
  whole lines with Read in Full and the page dots on one row, the
  reflection, the journey (the feast and its date on one line at its
  foot) and the book. **Your
  journey** is one of them: the road of the five periods across the top,
  each segment as long as its days (the day of consecration given the
  width of three) with the days kept filled in gold and today's period
  marked beneath, then one period at a time — its name, its title, its span ("Days
  13–19", with no count of days prayed: Abraham, 17 Dec 2026, "in your
  journey get rid of 11 of 12 days prayed"), and its days seven to a row. It opens on the
  period of the day being read; the others are a tap away on the road or
  the arrows beside the name. It replaced five stacked rows on the bare
  page, which crowded it. **The book** (the card was headed "The book behind this consecration", which wrapped) is Montfort's
  own cloth (`BookCover` with `LibraryCatalog.trueDevotionDisplay`, the
  ribbon once reading is under way), its title and author, and OPEN THE
  BOOK / CONTINUE READING — never a percentage read, and never a Bible
  glyph, which named the wrong book.

  **The readings are heard as well as read** (Dec 2026): each reading
  step of a day (`ConsecrationDayFlowView`) carries the chant's
  transport over its text, playing the male voice's recording
  (`RosaryAudioPack.ClipID.reading`, the server's `consecration` kind,
  `include=consecration`; every voice is given his, the only ones made).
  A reading is fetched only when its play is pressed, then kept in the
  pack's `consecration/` folder, and plays through the day's own claim at
  1×, as a meditation is read. In Spanish a line under it says the voice
  reads in English.

  **With no consecration under way the tab opens on the feast chooser**
  (`ConsecrationOnboardingView` is only its ground now): the Coronation
  behind the page's head (`TabHeadPainting`, as Prayers and Chant hang
  theirs, and the day page and the waiting page too: Abraham, 1 Jan 2027,
  "like the prayers and chant page so its consistent"), 33 DAYS WITH MARY,
  "Consecration to Mary", "The 33 days end on a feast of Mary.", the
  feasts and the foot, the tab bar standing. Scrolled, the painting rises
  with the feasts and both dissolve under the clock; on an iPhone SE the spaces close up and the foot's arrow is left
  out, so two feasts stand whole and the third peeks. It was an introduction of
  five pages under a bar of Back, progress capsules and Skip (a welcome
  in an arch, THE DEVOTION, a preview of Day 1, the path of the periods,
  then the chooser); Abraham chose to open on the chooser itself (17 Dec
  2026, option B: "No pages at all"). Do not bring the pages back.
  The chooser (`ConsecrationDateSelectionView`, Abraham's pick,
  option A, 16 Nov 2026, as revised that night) lists all nine feasts
  in the order they come, scrolling under a fixed foot (no Show more,
  which made rows appear), and **never moves them**: a tap lights the row where it
  stands (the soonest chosen first). A row is the feast's name alone
  and the day it is kept this year, SOONEST a small gold word under the
  first row's date, never a pill beside the name; a moved feast (the
  Annunciation in Holy Week) shows the day it is kept and says nothing
  of its own. Over the act, two dates side by side (`FeastSpan`): YOU
  BEGIN over "Saturday, January 9", a thin gold arrow, YOU CONSECRATE
  over "Thursday, February 11", each on one line, stacked without the
  arrow where they cannot stand side by side; the act is BEGIN ON
  JANUARY 9 or BEGIN TODAY, and "Start at any day instead" beneath it.
  No year on the page: every feast offered falls within the year ahead.
  It once lifted the chosen feast into a card over the others, so the
  list reshuffled at each tap, and stood a panel of dates, a countdown
  and a note over the act; then a sentence over the act, an outlined
  SOONEST badge and a line saying why the Annunciation moved ("looks
  cluttered the text above the begin should not be two lines and the
  soonest looks weirdly places and the moved from march 25 is also
  clutter"). None of them should come back. Only a
  preparation that can still begin on its Day 1 is offered
  (`MarianFeastDay.upcomingPreparations`), so each runs its 33 days to
  its feast; joining partway is "Start at any day instead". A start in
  the future is **scheduled**: `ConsecrationProgress.hasBegun` is false
  until Day 1, no day of it opens, and the tab shows
  `ConsecrationScheduledView` — when the days begin, the feast they end
  on, the book to read meanwhile, and Choose another feast, which is
  why the chooser can say "You can choose another feast until Day 1
  begins." The tab turns to Day 1 by itself at midnight or on coming
  back to the app.
- **Archived pages** (`Navigation/ArchivedPages.swift`, Oct 2026) — St.
  Carlo Acutis, In Scripture, the Marian Library and the Devotion in
  Summary are put away until they are polished. Their views, data and
  routes stay; every door asks `ArchivedPages.hides` and stands down:
  Explore's index and search (Learn More is left out while it would list
  nothing), the Chapel's Library tile (its doors as one ruled list when a
  section would hold one row; its half keeps three rows), How to Pray's
  Going Deeper tiles, the readings on those pages' shelves, and any
  reading's door or way home into them, with `AppRouter.push` refusing
  them as a backstop. The True Devotion book stays. To bring a page
  back, take its route out of `ArchivedPages.routes`. The pages are
  still described below as built.
- **Reminders** — daily notification at a chosen time and sound, with copy drawn
  from the pool matching the user's stated intentions. Each carries the
  painting of the mysteries of the day it rings on (before four in the
  morning, the day before's) and two answers: Pray Now (`rosary/pray`) and
  Remind Me in an Hour, the same reminder once more
  (`Services/DailyReminder.swift`). The one asked for goes if a Rosary is
  finished first or reminders are turned off. The seven requests repeat,
  so a Sunday's painting, like the season's words, is right as of the last
  time the app was opened.
- **Bundled meditation sets** — one per set of mysteries, compiled in
  (`Data/BundledMeditationSets.swift`: the Gospel for the Joyful and the
  Glorious in the Douay-Rheims, Emmerich's Dolorous Passion for the
  Sorrowful, Liguori's reflections on the seven dolors for the Seven
  Sorrows, and the Luminous set written for the app), on a mysteries'
  page only when nothing else can stand there (no signal and nothing
  downloaded): beside the server's they read as the same set twice
  (Abraham, 17 Nov 2026: "if so just get rid of these"). They are served
  under negative sentinel ids that `MeditationSetResolver` serves from the
  binary and a completion never names (`CompletionRequest`), and the beginner's path and
  a resumed Rosary still open them. Each is generated from its edition's text
  verbatim; the sources are in `Tools/ContentSourcing/sources.py`.
- **Offline** — user-initiated download of every set, its narration in the
  chosen voice, its painting, and the spoken Rosary's and the Prayer Book's recordings for that
  voice. A set saved from its own page takes the spoken prayers of its
  mysteries too, every prayer after the Rosary included
  (`OfflineContentService.spokenClips(for:)`): it once said "Saved on
  this device" and then, said aloud, would not begin on a plane.
  It fetches every chant's recording and score as well, on any network
  (the chants otherwise come down by themselves on Wi-Fi; see The Prayer
  Book's and the Chant Library's content).
- **Personalization** — three themes, prayer language, text
  size (app-wide, plus the missal's and the reading shelf's own); the Chapel
  tab's arrange-in-place page (tile order, full/half widths, the tray, rule
  of prayer) and the configurable Pray button (quick act +
  press-and-hold tray), all stored in UserDefaults via `UserSettings`.
  What brings the user to the Rosary is chosen in onboarding and Settings
  → Devotion. (The app-icon picker is built but switched off; see
  Settings.)
- **Widgets** (`LumenViaeWidgets/`, the `LumenViaeWidgets` extension,
  `com.lumenviae.app.widgets`; mission ios-widgets, Abraham's Yes on
  design's frames 16 Nov 2026) — nine: Today's Mysteries, Continue Your
  Rosary, Novena, Today in the Church, The Angelus, A Word for Today,
  Prayer Record, Hours of Prayer and Consecration, on the Home Screen,
  the Lock Screen and StandBy, each opening its page by a `lumenviae://`
  link (see Links). **The widgets compute nothing and say nothing of
  their own**: the app writes everything they show into
  `WidgetSnapshot` (`Models/WidgetSnapshot.swift`, which the extension
  compiles with `RosaryActivityAttributes.swift`, through the project's exception set), every word
  already in the app's language, for today and the seven days after it
  (`days`, each with its mysteries, quote, Angelus, feast, novenas,
  record and consecration as that day finds them), the eight hours of
  the Office and the Rosary left off. `WidgetSnapshot+App.swift` builds
  it; `WidgetSnapshotStore` writes it into the App Group's container
  (`group.com.lumenviae.app`) when it changes, with each painting it
  names copied beside it at 900 px (`paintings/<name>.jpg`, made again
  when the server's picture changes; the asset
  catalog is never shared with the extension), and asks WidgetKit to
  redraw; `ContentView` refreshes it on the scene's phase, the resume,
  the novenas, a prayer finished and a change of tab. The extension has
  no string catalog but its gallery names (`Widgets.xcstrings`) and
  "Open Lumen Viae to begin", shown until the app has written one. Its
  timeline turns at midnight, at four (the prayer day), at each
  Angelus bell and the hour after, and at each hour of the Office. The
  App Groups entitlement (`Config/app.entitlements`,
  `Config/LumenViaeWidgets.entitlements`) needs the App ID and the
  group in the developer account before any device or store build.
- **The Lock Screen Rosary** — a Live Activity while a Rosary is said
  aloud, on the Lock Screen and in the Dynamic Island: the mystery's
  painting and name, its place in the set, and the decade's beads. The
  system's player beside it already names the prayer being said and has
  play and the arrows, so the activity says neither.
  `SpokenRosaryPlayer` tells `RosaryLiveActivity` each step it reaches;
  the activity is changed only when what it shows has changed, once a
  bead at most, and ends when the Rosary is finished or left (a change of
  voice, which stops the Rosary and starts it again, keeps it). One left by an app
  that was killed is ended at the next launch, and after 45 minutes with
  nothing heard it says Continue. A tap opens `rosary/continue`, or the
  novena's page for a novena day: over the player still open that only
  brings the app forward. The view is the extension's
  (`RosaryActivityWidget`), the words the app's
  (`RosaryActivityAttributes.ContentState.make`), the paintings copies of
  their own at 480 px, since the system will not draw one larger than the
  activity.
- **Siri, Shortcuts, the phone's search and the icon's menu** — each opens
  one of the app's links (`AppLink`) through `AppLinkInbox`, so none takes
  a prayer under way away. `Intents/PrayerIntents.swift`: pray today's
  Rosary, pray the mysteries chosen, open a prayer, open a chant; the
  phrases are `LumenShortcuts`', their Spanish in
  `AppShortcuts.xcstrings` under each set's first phrase.
  `SpotlightIndex` gives the phone's search every prayer, chant, mystery
  and set of mysteries, with its painting; it looks once a launch and
  writes again only when the library, the paintings, the app's build or
  its language has changed. The reader's own prayers and journal are
  never given to it. `QuickActions`: Pray Today's Rosary, Continue the
  Rosary when one was left off today, Prayers, Chant.

### Not built yet

- A Divine Office version/language setting (Monastic, Dominican, and the
  other rubrical versions the API's `/office/versions` already serves) —
  `OfficeAPIService.version`/`.language` are the seam, and
  `OfficeCacheService`'s file names must gain the language
- Auto-scroll *synced* to audio, word by word. Both readers follow
  proportionally instead — the prayer reader and the Spiritual Reading
  reader — because neither the narration nor LibriVox carries timings
- Feast-day overrides on the schedule (seasonal Sundays are built)
- Server-side sync of journal entries or progress. The journal, streaks,
  history and reading places live only on the device; what is sent is an
  anonymous note that a Rosary was finished or another devotion done
  (`docs/ai/content-api.md`, "What the app reports, whole")
- Per-meditation artwork (the API has set paintings only), and
  `intentions` on a set for the picker's deferred "Find a set for what you
  are praying for" row
