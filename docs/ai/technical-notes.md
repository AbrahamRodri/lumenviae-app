# Technical notes, data architecture, library content

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

## Technical Notes

- **Minimum iOS:** 17.0 (uses `@Observable`); newer APIs are gated behind
  `#available`. Building needs Xcode 26 (Swift 6.2 toolchain:
  `@concurrent`, approachable concurrency).
- **Framework:** SwiftUI throughout; the UIKit views are the system's own:
  the mail composer (`MailComposeSheet` in the feedback form) and the
  AirPlay button (`AirPlayButton`). `AppDelegate` is there only to hear the
  icon's quick actions, which SwiftUI cannot. UIKit is imported
  elsewhere only for values and services (`UIImage`, `UIApplication`,
  `UIPasteboard`, `UIFont`, `UIColor`, `UIDevice`, the image renderer), never a view.
- **State Management:** `@State`, `@Observable`, `@Environment`
- **Navigation:** `NavigationStack` driven by `AppRouter` (`path` + `AppRoute`).
  The consecration tab hosts its **own** stack as a sibling of the outer one —
  nesting it silently drops the outer stack's destination table. Don't
  "simplify" that.
- **Links:** the app registers the `lumenviae` URL scheme
  (`CFBundleURLTypes` in `Config/Info.plist`), which the App Store's
  In-App Events open it with (`lumenviae://home`). The scene's root
  (`appApp`) receives the link into `AppLinkInbox`, and `ContentView`
  hands it to `AppRouter.open` once it is drawn: a link that launched
  the app came while the splash stood, and handled by ContentView's own
  `onOpenURL` it was dropped. `open` goes to Home as
  a tab tap does and opens the link's page over it
  (`AppRouter.destination(of:)`, the paths the widgets use):
  `rosary/today` (today's mysteries' page), `rosary/continue` (the
  Rosary left off today, as the Pray button takes it up, else today's
  mysteries' page), `rosary/pray` (today's Rosary straight to prayer, as
  the Pray button begins it), `rosary/pray/<category>` (those mysteries
  straight to prayer), `mysteries/<category>` (that set's page),
  `prayers` (the Prayers tab), `novena/<id>`, `missal/today`, `prayer/<id>` (or `prayers/<id>`)
  (`angelus` as the bell opens it; an unknown prayer stays Home),
  `record`, `office/now`, `consecration/today` (the tab), `chant` (the
  Chant Library) and `chant/<id>` (that chant's page over the library;
  an unknown chant opens the library; the O Antiphons' In-App Event).
  `home` and any
  other path is Home. Over a prayer or its completion screen
  (`AppRoute.isPrayerUnderWay`), a consecration day, or any sheet (an
  editor's words live only while it is up), a link only brings the app
  forward, as the Angelus notification does.
- **Universal links:** one path of the website opens the app, an invitation
  to pray (`https://www.lumenviae.org/pray-together/<mysteries>/<form>`,
  `docs/ai/built-prayer.md`, "Praying with others"; with `live=` in its
  fragment, one to join live). It comes through the
  same `onOpenURL` and `AppRouter.open`, and
  `lumenviae://pray-together/...` is the same link: try it with
  `simctl openurl`. It needs both halves: the associated domain in
  `Config/app.entitlements`, and the website's
  `/.well-known/apple-app-site-association`, which names the paths.
- **Persistence:** SwiftData for prayer sessions, journal entries,
  consecration progress and reading progress; UserDefaults for settings,
  favorites and the resume snapshot; Application Support for offline
  content and the Missal, Office and Library caches.
- **Tests:** Swift Testing suites in `appTests/` (the `appTests` target: a
  synchronized group, hosted by the app, `@testable import app`), run from
  the shared `app` scheme — `xcodebuild test -project app.xcodeproj -scheme
  app -destination 'platform=iOS Simulator,id=<udid>'` on a simulator of
  your own. Mostly pure logic (the strand's arithmetic, the seasons, the
  chant catalog, the spoken script, the Prayer Book's line pairing); there
  is no UI-test target.
- **Snapshot tests:** `appTests/Snapshots/` draws the main screens that
  read nothing off the clock or the network (home's mysteries sections,
  VIEW ALL, a mysteries' page, a set's page, the Scriptural Rosary's page,
  a Prayer Book page, Saved full and empty, an order's page, the
  pray-along page in silence, an order part-way through, a prayer
  opened alone and the Angelus, on a book store of its own, a chant's
  page (top, foot, learning, not found), Explore at rest, the one search's
  results for "salve" opened from Prayers and from Chant, Your Chants with its
  shelves full, empty and at its foot, the chant score sheet with and
  without its player, on a fixed day, and a sung set's page (an
  occasion at rest, sung and at `.xLarge`, the reader's own set full and
  empty, a set that is gone), the completion screen for every set, on a
  first and a milestone day, on a small phone and at the largest text,
  the Prayer Record whole, on a first visit and at the largest text)
  from fixed data
  with swift-snapshot-testing (the
  test target's one package; the app has none) and compares them with
  the PNGs in `__Snapshots__/`, in the same `xcodebuild test`.
  `ScreenSnapshot.assertScreen` is the one way to draw one: an iPhone 17
  Pro frame (or `on: ScreenSnapshot.iPhoneSE`), Candlelit, the look's settings at their defaults, the
  launch's painting preload awaited, and repeating motion held still
  (`EnvironmentValues.drawsMotionAtRest`, which `breathingGlow` honours
  as it does Reduce Motion). The baselines are the iOS 26.2 simulator's;
  on another runtime the suite is skipped. After a deliberate change,
  record again with `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=failed
  xcodebuild test ...` (or `=all`), look at the new PNGs, and commit
  them. **The lock pins swift-custom-dump 1.7.0 and
  xctest-dynamic-overlay 1.11.0 on purpose; don't update past them.**
  Their later releases carry a second manifest for Swift tools 6.4 that
  needs swift-issue-reporting, so Xcode Cloud's newer Swift and Xcode 26
  here would resolve different packages, and Xcode Cloud, which never
  resolves on its own, fails at its first step (every run 7-14 Nov 2026
  did). Prefire is not used: the main screens have no `#Preview`, many
  previews read the clock or the network, and its build plugin needs
  `-skipPackagePluginValidation` on every `xcodebuild`.
- **Formatting:** `.swift-format` (4-space indent, 120 columns) is the
  style. The agents' format-on-edit hook runs `swift-format` on the lines
  an edit changed, never on whole files; the code base predates the config,
  so formatting a whole file rewrites thousands of unrelated lines.

### Data Architecture

**From the API** (`https://www.lumenviae.org/api`):
- Meditation sets and their meditation text
- Set artwork: each set carries a flat `image_*` block — unsigned, immutable
  URL, a normalized focal point, pixel size, alt text, attribution — all null
  together when there is no painting. Read it through `SetArtwork`; draw it
  through `SetArtworkView` (the fallback chain: set painting → category
  painting; while the set's painting travels the plate is an empty
  `LoadingPlate`, never the category's painting) and `FocalFill` (one
  crop rule for every size)
- Meditation narration audio (presigned URLs, ~24h; the set says when they
  die in `audio_expires_at`, and `GET /meditations/:id/audio` re-signs one)
- The spoken Rosary's and the Prayer Book's recordings, per voice (`GET /rosary/audio`)
- The narration voices, the server's default first (`GET /voices`)
- What has changed about the paintings and the mysteries since the app was
  released (below, "Paintings and mysteries from the server")
- In a Spanish app, the meditations' and the Consecration's Spanish:
  a set is fetched with `?lang=es` and keeps its English
  (`englishMeditations`) beside its `translations`, and `meditations`
  lays the Spanish over by id (`MeditationTranslation.overlay`), title
  and text together, with the AI line and "the voice reads it in English"
  under it (`MeditationLanguageNote`). The Consecration's Spanish
  (`GET /api/v2/consecration?lang=es`) is kept as the Prayer Book's is
  (`LibraryContent.consecrationSpanishStore`) and laid over the bundled
  days and prayers by key at launch (`ConsecrationSpanish`). The five
  bundled sets carry their reviewed Spanish in the app
  (`Resources/Spanish/es_bundled_meditations.json`, copied byte for
  byte from reports/rig-es/bundled-meditations-es.json;
  `MeditationTranslation.bundled`). Sheen's sets, anything not
  translated, and every recording stay English.

**From other sources** (each through its own client, so their outages
never look like ours): the Missal from Missale Meum, the Office from our
`/office` API, the Spiritual Reading shelf from Project Gutenberg and
LibriVox.

**Bundled in the app** — doctrinal and stable, so it must work with no network:
- The mysteries themselves — names, scripture references, descriptions,
  fruits (`Data/MysteryData.swift`), with the server's wording laid over
  them by key where the phone has kept some.
- Every painting (`Assets.xcassets`), and which prayer, topic, chant or
  mystery hangs it, with the server's changes laid over them.
- Every Rosary prayer, English and Latin (`Data/RosaryPrayers.swift`;
  `BilingualPrayer.swift` holds only the shared Glory Be and Fatima text)
- The 33 days of preparation, the day of consecration, and their prayers
  (`Data/ConsecrationData.swift`)
- *True Devotion to Mary* (`Resources/TrueDevotionBook.json`, GENERATED by
  `Tools/TrueDevotion` from Faber's 1862 translation — regenerate, never
  hand-edit, and never swap in the modern Montfort Fathers translation,
  which is still in copyright)
- The Scriptural Rosary's 249 verses, the Marian Library, How to Pray, In
  Scripture, St. Carlo, the daily quotes
- A starting copy of the Prayer Book's words and the chant library
  (`Resources/Library/`, the server's documents; see below)

### The Prayer Book's and the Chant Library's content

**The server is the source** (Oct 2026). The Prayer Book's words and the
chant catalog — titles, sections, timed lines, and where each recording
and page of sheet music is — are two documents on the API
(`GET /api/v2/prayer-book`, `GET /api/v2/chant-library`, AshJsonApi, the
API's `priv/library/`), decoded as `PrayerBookDocument` and
`ChantLibraryDocument` (`Models/LibraryDocuments.swift`). The app ships a
copy of each (`Resources/Library/prayer_book.json`,
`chant_library.json`, refreshed by `Tools/dev library-seed` from the API
checkout or `--live`), so it opens at once and prays offline from the
first second.

- **Read once a launch.** `LibraryContent.prayerBook` and `.chantLibrary`
  are read the first time the book or the library is touched: the copy
  kept from the server (Application Support/Content, out of the backup),
  unless it does not decode or hold together (`problem`: an id twice, a
  topic or group naming what the document lacks, a topic the app names
  missing (`PrayerBookDocument.namedChapterIDs`, which `PrayerBook.layouts`
  must equal), a file that is not https with a hex SHA-256),
  or the app shipped a newer one since (`updated_at`); else the shipped
  copy. `PrayerBook.prayers`, `.chapters`, `.listTitles`,
  `.englishNames`, `.prayerSearchWords` and `ChantCatalog.all`,
  `.groups` are built from it once, as the statics they always were, so
  every call site and every index built on them is unchanged. **A newer
  copy is never swapped in under a running app**: the search indices
  and the library's lookups are built once.
- **Refreshed by version.** `LibraryContentSync` asks at every launch,
  then on coming to the front once a day (`libraryContent.lastChecked`),
  for each document bare (its `version` alone), and fetches the whole
  (`?fields[prayer_book]=…`) only when the version differs from the copy
  on the phone. A failed fetch, or a copy that does not decode or hold
  together, leaves the old one; the newer one is read at the next launch.
  A server copy dated no later than the phone's is not fetched (an app
  update may ship a newer one), nor a version this phone fetched and
  refused (`libraryContent.refused.<route>`) until the server changes it.
  `Tools/LibrarySeed/seed.py` refuses what the app would. The shipped copies carry the server's
  `version`, which `Tools/dev library-seed` writes in, so a phone with
  the shipped copy fetches nothing until the server changes. The app
  hosting the unit tests asks nothing and reads the shipped copies alone
  (`LibraryContent.hostsTests`).
- **The chants' files are not in the app** (it was about 100 MB larger).
  `ChantAssetStore` keeps them in Application Support/Chants, out of the
  backup, each named by its SHA-256 (`ChantFile.localName`) and kept only
  when its size and hash match; a file no chant names any more is let go.
  A file is downloaded once however many ask for it (the Wi-Fi run, Save
  for Offline, a score's page wait on the same download), written under a
  name of its own and moved into place whole. A run stops only when the
  network itself is gone (offline, connection lost, not allowed); a
  timeout or a missing file counts against that file alone; a download
  allowed any network never waits on a Wi-Fi-only one of the same file.
  A score that could not be had is tried again on coming back to the app
  or online, and the run takes up its files when Wi-Fi comes back (from
  none, or from cellular). **An older version of a file stays until the
  newer is here**: each file is kept under its key (`ChantFile.key`,
  "audio:<id>", "score:<page>"), and a chant whose recording the server
  has replaced plays the older one from the phone
  (`bestLocalURL(for:)`) until the newer has come down, so an update
  waiting for Wi-Fi never takes a saved chant away. After
  the first launch, and on every coming to the front, they come down by
  themselves, three at a time, **on Wi-Fi only**
  (`allowsExpensiveNetworkAccess` and `allowsConstrainedNetworkAccess`
  off); a run broken off keeps what it finished and the next takes up
  the rest. A newer library kept from the server has its files fetched
  before the next launch reads it (`libraryKept`). Until a recording is
  here, `Chant.audioURL` is the server's URL and the chant streams; a
  page of sheet music is fetched when it is drawn. Settings no
  longer says how far it has gone (Dec 2026), and Save for Offline fetches every chant
  file too, on any network, since the reader asked.
- **What stays in Swift**: how the app arranges the words — the orders of
  prayer and their seasons, the topics' glyphs, shelves and orders
  (`PrayerBook.layouts`), the paintings, the chant library's shelves,
  kinds, seasons and occasions (`ChantLibraryData`). A chant the server
  adds that the app has not curated still stands in its section, is
  found by search, and is a hymn (`Chant.form`'s default). The Rosary's
  own prayers and the consecration's days stay bundled in Swift (the
  book's document carries the ones it prints, resolved). Ids are stable
  forever: saved prayers, favourites and learned chants are stored by
  them.
- **Changing the words**: edit the API's `priv/library/*.json` (or, for a
  chant, `Tools/Chants/chants.json` and `Tools/ChantLines/`, then
  `generate.py`), deploy, then `Tools/dev library-seed`. The tests keep
  a few pages of sheet music of their own
  (`appTests/Fixtures/ChantScores/`, `ScoreFixtures`) for the snapshots.

### Paintings and mysteries from the server

The console's Images and Mysteries pages can give a painting a new
picture, hang another over a prayer, or reword a mystery, and the app
follows without a release. Everything it carries stays in it, so it needs
no connection for any of this.

- **Two documents**, kept as the Prayer Book is by `LibraryContentSync`
  but with no shipped copy: `GET /api/v2/paintings` (`paintings` by name,
  `assignments` by `<kind>:<id>` subject) and the `mysteries` of
  `GET /api/v2/rosary-content`. Their dates are not compared, only their
  versions: a painting taken down leaves no later date.
- **`PaintingLibrary`** (`Models/PaintingLibrary.swift`) reads both once a
  launch. A painting whose address names the file the app carries
  (`Data/BundledPaintings.swift`, GENERATED by
  `Tools/BundledPaintings/generate.py`; run it when an asset changes) is
  never fetched. One that differs is shown once its file is here, until
  then the older picture or the app's own.
- **`PaintingAssetStore`** keeps those files in Application
  Support/Paintings as `<name>~<hash>.jpg`, checked against the hash and no
  longer than 2048 px: on Wi-Fi by itself, on any network with Save for
  Offline.
- **Who wins.** A mystery: its own picture from the Mysteries page, then
  the library's assignment, then the app's. Anything else: the assignment,
  then the app's. An assignment to a painting the app cannot draw yet is
  passed over.
- **In code**, draw a painting by name through `CachedAssetImage`,
  `ThumbnailImage` or `PaintingSource`, never `UIImage(named:)` or
  `Image(_:)`; ask for a place's painting through `PrayerBookPainting`,
  `ChantCatalog.painting(for:)`, `Constants.mysteryImageURL` or
  `MysteryCategory.cardImageName`. A season's, feast's, weekday's or
  occasion's board names its painting in `ChantLibraryData`: a new picture
  reaches it, another choice does not.
- **Framing.** An assignment's own focal point is read for prayers,
  topics, orders, hours, antiphons, novenas and category cards. A chant and
  a mystery are framed by the painting alone. Home's arch reads the
  category card's focal point (`MysteryCategory.heroFocalPoint`), except
  the bundled Resurrection, framed from the top so Christ is not lost in
  the arch's point (the website's `Categories.hero_focal_point/1`).
- The unit tests read the app's own paintings and words alone.

**On device:**
- Preferences, favorites and the resume snapshot (UserDefaults)
- Prayer sessions, journal entries, consecration and reading progress
  (SwiftData). What leaves the device is the anonymous reports in
  `content-api.md`, and, for a reader who turns on Keep in iCloud, files in
  their own iCloud Drive (`icloud.md`). The store itself never syncs.
- Downloaded sets, audio, and set paintings (Application Support, excluded
  from iCloud backup). Paintings are `images/set_<id>_<hash>.jpg`, so a
  replaced painting is a missing file, never a HEAD; a library downloaded
  before paintings existed is not made stale — Download again fetches only
  what is absent

> A companion Phoenix web app owns the meditation content so it can be updated
> without an app release. Anything the user must be able to pray without a
> connection is bundled instead.
