# Source tree, folder by folder

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

## Architecture

```
app/
├── appApp.swift              # @main entry
├── ContentView.swift         # Tab switch + the app's NavigationStack
├── Constants.swift           # Strings, Color(hex:)
├── Navigation/
│   └── AppRouter.swift       # AppRoute, the navigation path, chapelArranging
│                             # (AppTab lives in Components/CustomTabBar)
├── Models/                   # API models, SwiftData models, enums
│   ├── Mystery, Meditation, MeditationSet, MysteryCategory, APIResponse
│   ├── JournalEntry, PrayerSession                       (SwiftData)
│   ├── ChapelTile            # + ChapelPlacement — the Chapel page's vocabulary
│   ├── RosaryStrand          # + BeadPosition — the whole Rosary as one string
│   ├── RosaryForm            # + RosaryInfoRow — one Rosary in three forms
│   ├── RosaryIntention       # what a Rosary is prayed for, a line each
│   ├── RosaryInvitation      # the link that asks others to pray it: written and read
│   ├── TogetherRosary        # a Rosary prayed together live: its messages, code and rules
│   ├── SpokenRosary, RosaryAudioManifest, NarrationVoice  # the Rosary said aloud
│   ├── GuidedRosary          # RosaryPart, RosaryMap, the 75-step first Rosary
│   ├── LibraryReading        # ReadingShelf, KeptFeast — short readings
│   ├── MissalProper, OfficeModels
│   ├── LiturgicalNames       # The Missal's day names in plain English
│   ├── Consecration{Day,Phase,Prayer,Reading}
│   ├── ConsecrationProgress                               (SwiftData)
│   ├── TrueDevotionBook
│   ├── TrueDevotionReadingProgress                        (SwiftData)
│   ├── LibraryBook           # + catalog entry, parsing rules, LibriVox models
│   ├── BookReadingProgress                                (SwiftData)
│   ├── PrayerShortcut                       # + MeWidget (read only by the Chapel's migration)
│   ├── PrayerBook            # BookPrayer, chapters, orders of prayer, seasons
│   ├── PrayerBookSearch, PrayerBookSchedule  # its search (names folded once) and its hours and seasons
│   ├── RosaryActivityAttributes  # What the Lock Screen Rosary shows; compiled into the widgets too
│   ├── PrayerDay             # The prayer day, turning at four: what counts as today for everything prayed
│   ├── Chant                 # Chant, ChantScorePart, ChantGroup, ChantCatalog, and ChantCatalogIndex:
│   │                         # the catalog's lookups (by id, prayer, work, kind, length, season) built once
│   ├── ChantDoors            # Which chant sings a part of the day's Mass or of an hour, and the day's sung Mass
│   ├── ChantScoreDrawing     # A score's drawing, read from .lvscore; SVG path data
│   ├── ChantPlayback         # ChantPlayer's pure values: a set unrolled, the line clock, turns, errors
│   ├── PlaybackClock         # A recording's time between the player's reports (the chant's clock, shared)
│   ├── ScrollChase           # ScrollDriver's pure maths: the chase, where a unit stands, whose page it is
│   ├── ChantPracticeWords    # The words a chant is practised from, plain or cut to first letters
│   ├── LibraryDocuments      # The server's Prayer Book and chant library documents, as decoded
│   ├── PaintingLibrary       # The server's changes to the paintings and who hangs which, laid over the app's
│   ├── SearchText            # The one fold (case, accents, æ and œ, coeli as caeli) every search reads by:
│   │                         # the Prayer Book's, ChantCatalog's, ChantSearch's, AppSearch's and the Chapel's incipits
│   └── StreakMilestone, MarianFeastDay, BilingualConsecrationPrayer
├── CarPlay/                  # The car's screen, waiting on Apple's entitlement (carplay.md):
│                             # the scene and its lists, CarMenu, CarRosary
├── Intents/                  # What Siri and Shortcuts can ask: PrayerIntents (+ AppLink, the
│                             # app's links by name), LumenShortcuts (the phrases)
├── ViewModels/               # @Observable
│   ├── HomeViewModel, MeditationSelectionViewModel, MeditationSetDetailViewModel
│   ├── PrayerSessionViewModel, ScripturalRosaryViewModel, ConsecrationViewModel
│   ├── MissalViewModel, OfficeViewModel
│   └── TrueDevotionReaderViewModel
├── Views/
│   ├── Home/ Prayer/ Journal/ Progress/ Account/ # Account is Settings, Help & About
│   ├── Scriptural/           # ScripturalRosaryView (the Scriptural and Holy Rosaries' page),
│   │                         # ScripturalRosaryPrayerView (the prayer)
│   ├── Chapel/               # MyChapelView (the tab), ChapelGrid (arrange
│   │                         # machinery), ChapelTiles, ChapelPrayerBookTile
│   ├── Chant/                # ChantLibraryView, ChantView (a chant's page),
│   │                         # ChantScoreSheet, ChantComponents, and by role:
│   │                         # ChantScore, ChantPlayControls, ChantMiniPlayer,
│   │                         # ChantRows, ChantPaintings
│   ├── Me/                   # What outlived the retired Me page: MeCustomizeSheet's
│   │                         # RuleEditorSheet + editor furniture,
│   │                         # PrayButtonEditorSheet, PrayShortcutTray
│   ├── Meditation/           # SelectMeditationView (the mysteries' page; its tabs in MysteriesPageParts), MeditationSetDetailView,
│   │                         # RosaryConfirmPage (the Rosary's own page:
│   │                         # its rows), BeginnerRosaryView (the beginner's path)
│   ├── Consecration/         # 33-day preparation (own NavigationStack)
│   ├── TrueDevotionView      # True Devotion's title page (at the Views/ root)
│   ├── TrueDevotion/         # Its contents page and chapter reader
│   ├── Library/              # Spiritual Reading shelf, book page, chapter
│   │                         # reader, contents sheet, transport
│   ├── PrayerBook/           # The Prayer Book: Prayers (the tab's page,
│   │                         # + PrayersComponents, PrayerBookPaintings),
│   │                         # PrayerSet (the topic or order a prayer
│   │                         # was opened from), chapter, order page,
│   │                         # pray-along, learn by heart, My Intentions
│   ├── Resources/            # How to Pray (+ RosaryLessonView, GuidedRosaryView),
│   │                         # Marian Library, In Scripture, Carlo Acutis,
│   │                         # LibraryReadingView, the Missal and the Office
│   │                         # (+ LiturgicalMonthGrid, the month grid both
│   │                         # calendars draw)
│   ├── Onboarding/           # the first run, a road of slides chosen by one answer
│   ├── WhatsNew/ FirstUseTour/ # the two first looks, once each (+ WhatsNewPage,
│   │                         # every version's notes, in Help & About)
│   └── Launch/
├── Components/               # CustomTabBar, HeaderView, MysteryCard, QuoteSection,
│                             # MeditationSetTile (+Row), StreakWidget,
│                             # TodaysPrayerSection + TodayInChurch, SetArtworkView,
│                             # LoadingPlate (+Card, +Lines: what stands while
│                             # something is on its way),
│                             # LogoMark (the arch and star, as paths),
│                             # OneTimeTip (a word said once, on the spot),
│                             # BookCover, QuotedPassageText, PrayerPainting(Stage)
│                             # (the player's ground), OneRosaryViews (the
│                             # simple Rosary's player), RosaryStrandView,
│                             # BeadStatusRow (the reader's), RosaryDiagram,
│                             # PendantCrossView, OrdoMasthead, ThumbnailImage
│                             # (a painting drawn small from a copy made off the
│                             # main actor: the Prayers and Chant pages' paintings)
├── DesignSystem/             # Theme, Typography, AppIcon, Motion,
│                             # ScrollMotion + ScrollDriver (a page that moves by
│                             # itself; ScrollLab is its debug page),
│                             # CallToAction (GoldCTAButton, QuietGoldButton,
│                             # PrayFootScrim + PrayFootGround, the Prayer
│                             # Book's, GoldBackButton, the pushed page's Back),
│                             # SheetChrome, FocalFill,
│                             # FixedColors (the colours a thing wears),
│                             # SacredComponents (OrnamentDivider, DropCapText…),
│                             # ReadingText (ReadingTypography, ReadingText, PrayerText)
├── Data/                     # Bundled content, not code-adjacent constants
│   ├── ConsecrationData, BilingualConsecrationPrayers, BilingualPrayer
│   ├── BundledPaintings      # GENERATED: the digest of every painting the app carries
│   ├── MysteryData, TrueDevotionData/Prayers
│   ├── BundledMeditationSets  # + the five bundled sets (JoyfulGospel…, SorrowfulEmmerich…,
│   │                          #   GloriousGospel…, Luminous…, SevenSorrowsLiguori…MeditationData)
│   ├── JournalPrompts         # Three starter questions per set of mysteries, for the empty journal
│   ├── SourcesAndCredits      # GENERATED by Tools/ContentSourcing/build_credits.py
│   ├── ScripturalRosaryData  # GENERATED by Tools/ScripturalRosary — 249 Douay verses
│   ├── LibraryCatalog        # Spiritual Reading shelf: sources + cutting rules
│   ├── MissalPaintings       # The painting each day's Mass opens on: the feast's, else the season's
│   ├── MissalOrderData       # The Mass's sections: names, postures, tiers, day rules
│   ├── ReminderMessages      # Notification copy pools
│   ├── RosaryQuotes          # Daily quotation catalog
│   ├── RosaryPrayers         # The Rosary's prayers + DevotionPrayers lookup
│   ├── (no Prayer Book or chant catalog: the server's, in Resources/Library)
│   └── MarianLibraryData, CarloAcutisData, HowToPrayData,
│       MysteriesInScriptureData   # The resource pages' content
├── Services/
│   ├── APIService            # HTTP client (https://www.lumenviae.org/api)
│   ├── AudioService          # Narration and chant playback
│   ├── AudioClaim            # Who holds the player: one claim at a time
│   ├── ChantPlayer           # The Chant Library's hold on it, above the views
│   ├── ChantAssetStore       # The chants' recordings and scores, fetched on Wi-Fi and kept
│   ├── PaintingAssetStore    # The server's newer paintings, fetched on Wi-Fi and kept
│   ├── LibraryContent        # The server's documents (Prayer Book, chants, paintings, mysteries): seed, kept copy, sync
│   ├── SpokenRosaryPlayer    # The whole Rosary said aloud, above AudioService
│   ├── TogetherSession       # A Rosary prayed together live, leading or following
│   ├── TogetherConnection    # Its live connection: a Phoenix channel, the server's clock
│   ├── RosaryAudioPack       # The spoken Rosary's recordings, fetched and kept
│   ├── IntentionStore        # My Intentions, and which of them a prayer stands with
│   ├── PrayerBookStore       # Ribbons, by heart, orders offered, aloud, the Angelus bell
│   ├── PrayerBookAudio       # PrayAlongVoice (the book said aloud), AngelusBellSound
│   ├── OfflineContentService # Full offline download of text + audio
│   ├── NarrationVoiceCatalog # The server's voices, kept in UserDefaults
│   ├── MeditationCacheService, ImageCacheService, ArtworkCache
│   ├── MissalAPIService, MissalCacheService   # Missale Meum, cached on disk
│   ├── OfficeAPIService, OfficeCacheService   # Our /office API, cached on disk
│   ├── CanonicalClock        # Which canonical hour it is now
│   ├── PrayerDayClock        # Today's prayer day, rolling over at four, for the pages that show it
│   ├── PrayerHistoryService, PrayerResumeService, ScheduleService
│   ├── FavoritesService, MeditationSetResolver, TrueDevotionLibrary
│   ├── LibraryService        # Gutenberg text + LibriVox tracks, disk cache
│   ├── LibraryBookParser     # Cuts a Gutenberg edition into chapters
│   ├── LibraryTrackMap       # Ties LibriVox tracks to parsed chapters
│   ├── LibraryListeningSession # The shelf's one voice, above the views
│   ├── LibraryProgressStore  # Every read/write of a reading place
│   ├── LibraryAudioDownloads # Per-track offline recordings
│   ├── ReadingDayMeter       # The day's reading measure (Daily reading goal)
│   ├── Keeping/              # Keep in iCloud: the records and their rule, the folder, the stores' two ways, CloudKeeper
│   ├── WatchLink             # The iPhone's end of the watch app: counts a Rosary finished on the wrist (watch.md)
│   ├── UserSettings          # Preferences + daily reminder scheduling
│   ├── DailyReminder         # The reminder's painting and its two answers
│   ├── RosaryLiveActivity    # The Lock Screen Rosary, following SpokenRosaryPlayer
│   ├── SpotlightIndex        # The prayers, chants and mysteries in the phone's search
│   ├── QuickActions          # The menu under the app's icon, and the delegate that hears it
│   └── MockDataService       # Preview/fallback fixtures only
└── Resources/                # Fonts, TrueDevotionBook.json (GENERATED by
                              # Tools/TrueDevotion), the reminder sounds (candle
                              # chime, altar bell) and the Angelus peal,
                              # chant_silence.m4a, and Library/ (the server's
                              # prayer_book.json and chant_library.json, as the
                              # app's starting copy: Tools/dev library-seed)
```
