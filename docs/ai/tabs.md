# The tabs, home, and the doors between pages

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

## App Tabs

**The Chapel is archived** (Oct 2026, `ArchivedPages.chapel`): the bar
shows **Chant** in its place, the Chant Library as a tab root
(`ChantLibraryView(isTabRoot:)`, no Back, its foot clear of the bar;
its glass opens the one search, pushed over the tab). `AppTab.barTabs` is the bar's list. While the switch is on,
`switchTo(.chapel)`, the debug launch tab and the first-use tour's last
tab stop open Chant, and a push of `.chantLibrary` turns to the tab, as
the Prayer Book's doors do. The Chapel's view, tiles and saved layout
are untouched; set the constant false and it is back in Chant's place.
The Prayer Record and the Journal are reached from Settings, whose
two paintings they are, and Explore's search, and the Journal from the completion screen; the
Daily Prayers row stands down in Settings, since only the Chapel reads
the rule. The Chapel's doors described below are the ones it has when
it is brought back.

`AppTab` (in `Components/CustomTabBar.swift`) has eight cases, but the bar shows
five — Progress is reached from the Chapel's flame tile and Library tile,
Settings and Explore's search instead, to keep the bar from
crowding, and the Journal, which gave its place to
Prayers, from the Chapel's Journal and Library tiles, Explore's search,
and the completion screen's Write a Reflection. **Neither is turned to as a
tab any more:** both are pushed (`AppRoute.prayerRecord`, `.journal`) over
the tab they were opened from, with the gold Back, and the tab bar stays up
beneath them (`AppRoute.keepsTabBar`), so the Chapel tab stays lit; reached
as tabs, they had no Back and no tab lit. `switchTo(.progress)` and
`switchTo(.journal)` answer with the push. A tab tapped in the bar goes
through `switchTo`, which clears the stack, so a tab tapped over either
page opens its own page rather than turning beneath them.

| Tab | In the bar | Purpose |
|-----|-----------|---------|
| Home | Yes | Search glass → Explore, today's mysteries, mystery grid, the reading shelf, quote |
| Routine | Yes | The day's times of prayer and what is prayed at each (see The Routine below) |
| Consecration | Yes | The 33-day preparation for Marian consecration |
| Prayers | Yes | The Prayer Book: the order for this hour at its head, six shortcuts, My Prayers with My Intentions first, Everyday Prayers, prayers to Mary, every occasion and topic, and a search behind the head's glass (see The Prayer Book below) |
| Journal | No — pushed, via Settings | Reflections, searchable, stored on device |
| Progress | No — pushed, via Settings | Streaks, the next milestone, prayer history ("Prayer Record") |
| Chant | Yes, while the Chapel is archived | The Chant Library (see The Chant Library below) |
| Chapel | No — archived (`ArchivedPages.chapel`) | My Chapel — the user's arrangeable page (Settings lives behind Home's gear) |

**The Routine tab took the Pray button's place** (Abraham, 24 Dec 2026:
"instead of the pray button i want to switch it to routine"). The bar holds
five tabs, Home, Prayers, Routine, Chant and Consecrate ("a but 5"),
with no raised button. It keeps the old bar's shape, the page's foot
under one gold hairline, not a floating capsule (Abraham, 24 Dec 2026:
"i like the old nav not being a pill"). The tabs stand in five equal
cells, each centred in its own (`EvenTabRow`), so the icons are the same
distance apart and from either edge (Abraham, 30 Dec 2026: "the spacing
between each of the sections is not even"); a label wider than its cell
hangs over it, and a row whose labels would touch or run off the bar
steps the labels down (`ViewThatFits`). The Pray button's tray
and its editor (`PrayShortcutTray`, `PrayButtonEditorSheet`) are kept in
the tree but nothing presents them; what follows about the tray describes
them as they were. `ContentView.perform` still runs every act, now from
the Routine page.

### The Routine

- **The model** is `Models/Routine.swift`, pure: a `Routine` of
  `RoutineTime`s (a kind, an optional name, the minute it begins, its
  prayers as `PrayerShortcut` raw values), and `RoutineDay`, which says
  which time stands open at a minute and whether its hour has come
  (`.now`) or is ahead (`.next`). A time gone by unprayed is never
  brought back or marked; once every time is prayed none is open.
  Minutes are counted on the prayer day (`RoutineClock.prayerMinutes`):
  before 4 a.m. they run past 1440, so an unprayed Night stays open after
  midnight, and the head's date, the ringed day and "tomorrow" are the
  prayer day's. Two times at one minute keep the order they were kept in.
  A kind a later build made decodes as `.own`.
- **Kept** by `RoutineStore` in UserDefaults (`routine.v1`), never sent.
  Everyone begins on `Routine.starter`: Morning Prayers and Today's Mass,
  the Angelus, the Rosary, Night Prayers.
- **What was prayed** is read by `RoutineFacts` (`Services/RoutineStore.swift`):
  a Rosary by the prayer day's `PrayerSession`s, by kind
  (`RoutineFacts.rosaryIsPrayed`: the Seven Sorrows only by the chaplet,
  any other Rosary act by any Rosary of the mysteries), an order by
  `PrayerBookStore.wasOffered`, the Consecration's day by its progress.
  The Mass and the Hours are never marked. A Consecration under way
  stands first in the day's first time of its own accord.
- **The page** is `Views/Routine/RoutineView.swift`, design H ("h is
  best"): the date and "Your Routine", the week with today ringed, then
  each time as a painted strip (`RoutineStrip`: glyph, name, prayers in
  one line, PRAYED or its hour). The open time is `RoutineOpenTime`: its
  painting, the kicker (NOW, NEXT and the hour, or where a Rosary
  stopped), its prayers as painted tiles in a row, and the one gold act
  (BEGIN, BEGIN EARLY, CONTINUE), which opens the first prayer not known
  prayed. A strip tapped opens in its place; the time whose hour has
  come then says NOW in gold on its strip. The time opened by hand lets
  go when the clock's open time moves on, when it is prayed and when the
  prayer day turns. While a Rosary's set is fetched (`AppRouter.isPreparingPrayer`)
  the gold act holds a spinner and takes no tap. Scrolled, the page lays the
  Consecration's clock ground under the status bar. A debug build shows
  the page at another hour with
  `SIMCTL_CHILD_LUMEN_VIAE_ROUTINE_HOUR=19:30` (`RoutineClock.debugNow`). Once the day is prayed,
  tomorrow's first time waits below, a plain strip, not a button. Never a duration, a tally or a
  missed day.
- **Editing** (Abraham, 24 Dec 2026, chose "B: Edit as a list"): EDIT at
  the head of the page opens `RoutineEditSheet`
  (`Views/Routine/RoutineEditSheet.swift`), one list in the editors' own
  rows: each time's name row (its sign, name and hour; a tap opens
  `RoutineTimeSheet`), its prayers (dragged by the list's grabber, taken
  out by their own control), and ADD A PRAYER (`RoutineAddSheet`: the
  acts in two groups, a tap adds one and a second takes it out); ADD A
  TIME OF DAY at the foot. The open time's last tile on the page, Add,
  opens the same add sheet. Every change is kept as it is made. The
  rules are pure, in `Models/RoutineEdit.swift`: the list is flat
  (`Routine.editRows`) so a prayer dragged past a time's name joins that
  time (`Routine.moving(rows:to:)`: it belongs to the name last above
  it, one dropped above the first name joins the first time, and a time
  keeps one of a prayer); times are never dragged, they stand by the
  clock. A time's sheet sets its name (the four kinds, or the reader's
  own, 24 letters), its hour and its days of the week
  (`RoutineTime.days`, the calendar's numbers, nil for every day; the
  last day cannot be turned off). `RoutineDay` shows only
  the times of the prayer day's weekday (`RoutineClock.weekday`); a day
  with none says "Nothing in your routine today." The last time is never
  removed: a routine of no times reads as one never made, and the
  starter comes back. A routine still holds only the acts of
  `PrayerShortcut`; any prayer, a novena, a chant and a reading are not
  yet things it can hold.
- **No pill above the bar.** The card that named the next prayer over
  every other tab is gone (Abraham, 30 Dec 2026: "I don't like how the
  routine currently pops up at the bottom", then on the card "A and B:
  reminders and a dot"). The chant player alone stands there
  (`Components/FootCard.swift`).
- **The dot.** The Routine tab wears a small gold dot at its icon's
  shoulder while a time is waiting: its hour has come and it holds a
  prayer the app can see is not yet prayed (`RoutineFacts.isWaiting`; a
  time of only the Mass or the Hours never waits, since nothing could
  clear it). Not on the Routine tab itself
  (`ContentView.routineDotShows`). `ContentView` redraws the bar each
  minute for it.
- **Reminders.** A time of day reminds only once the reader turns on
  Remind Me in its sheet (`RoutineTime.remind`, nil and off for every
  routine kept before; off from the first so an update sends nothing
  nobody asked for). The phone is asked for notifications there, the
  first time. `Services/RoutineReminder.swift` lays one repeating
  request for a time kept every day, or one for each of its days
  (`Routine.reminderSlots`, at most 36, whole times only), named
  `lumenviae.routine.<time>.<weekday>`, whenever the routine changes
  and at launch, never prompting. It names the time over its prayers
  and comes whether or not the time was already prayed; with the app
  open it shows no banner (the dot says it). Its weekday is the
  calendar's. Laid again when the app comes forward
  (`RoutineStore.refreshReminders`), so a change in the iPhone's
  Settings is followed. Tapped
  (`PrayerNotificationRouter`), it sets `RoutineStore.requested`:
  `ContentView` turns to the Routine tab unless a prayer is under way,
  and the page opens that time. Settings, Reminders has one switch over
  them all (`RoutineStore.remindersEnabled`, on from the first). The
  daily reminder and the Angelus bell are apart and unchanged.
  `RoutineView` takes a fixed moment and its stores for the snapshots
  (`RoutineSnapshotTests`).
- **Home's Today's Prayer left** with it (the card's "Yes, Routine
  replaces it"). `TodaysPrayerSection` is no longer drawn; its
  `TodaysPrayerRow.consecration` still words the Consecration's tile.
- **Not built yet:** editing the routine (EDIT, adding a time or a
  prayer from anywhere in the app, days of the week), a novena joining its time, iCloud keeping, the widget, Siri
  and the Watch.

**An unfinished Rosary is taken up, never begun again over.** The Pray
button's tap, its tray, and the Chapel's focus and Today rows continue a
Rosary of their act's form left off today where it stopped
(`InProgressPrayer.isContinued(by:)`: a meditation set of any mysteries
is Today's Rosary's, the chaplet's is Seven Sorrows', the Scriptural and
Holy Rosaries are their own). They once began another, and its first
save erased the place unasked. The tray's row says where ("Continue at
the Third Joyful Mystery"); the Chapel's focus says "You stopped at
the…" over CONTINUE THE ROSARY, and its Today row CONTINUE. "Today" is
the prayer day (see The Prayer Day): a Rosary left at half past eleven
is still taken up at half past twelve, and one left before the day
turned at four is not (Home's card still offers it until it expires),
and a Rosary of another form is left for Home's card. Every
door, Home's card included, resumes through `AppRouter.resume`; if a
meditation set cannot be loaded, the act begins as it always has.

The home header is the wordmark framed by the app's chrome:
**ph-gear-six → Settings** on the left, the search glass on the right.
About had its own ph-info beside it until Dec 2026 (Abraham: "One
gear"); it is Settings' last row, Help & About. No flame — the streak lives in the Chapel's own Prayer Streak
tile, which opens the Prayer Record (the whole tile is its door; Settings
is the other standing door to the Progress page, and Explore's
search finds it as "Prayer Record"). The masthead is the **only** door
to Settings — not the Chapel's day strip, which reads the
liturgical day and carries only the journal's pencil, and not the Chapel's foot, which is the arrange
control and the imprint, nothing else.

**Today's Prayer** (`Components/TodaysPrayerSection.swift`) stands
between the Rosary Mysteries grid and the reading shelf: a section
heading in the home page's own voice ("Today's Prayer" in Cinzel 19,
the date where the other sections keep their link), then four rows
drawn as a list of routines (the "routine list" design, option B, Oct
2026): the Consecration to Mary, **the hour's prayers** (the Prayer
Book's order for the hour it is: Morning Prayers until eleven, the
Angelus until eight, Night Prayers after), Today's Mass and the Hours
of Prayer. The preparation and the hour's prayers stand first, as the
user's own devotions; the Mass and the Office follow. It is named for
the user's prayer and **not** "Today in the Church", because the
consecration is a private devotion and not a liturgical observance;
`TodayInChurch` (the observable) still supplies the day and is shared
with the Chapel's day strip. Every row has the same parts, on the bare
page with no card or fill: a 64pt painting cut square with a gold
hairline edge, the name, a line saying what today holds (up to two
lines, so the hour's sentence is read whole), and the row's live fact
in small capitals beneath, then a chevron. What each
says is `TodaysPrayerRow` (one builder per row, unit-tested): the
consecration's painting is its period's own (`heroImageName`, the
Coronation before it begins), its line the day's title, its fact DAY 12
OF 33, THE DAY OF CONSECRATION, BEGIN, or BEGINS OCT 19 when chosen
ahead; past its day with the act not made, READY TO CONSECRATE (never
late), and once made, CONSECRATED TODAY with its seal for the rest of
the day (the section keeps a record completed today as the row's); the
hour's order hangs `PrayerBookPainting.hour`, its line
`PrayerBook.daySummary`, its fact ON WAKING · AT NOON · AT 6 PM · AT
BEDTIME (`PrayerBook.dayOrderMoment`) or PRAYED, the Angelus counted
for its bell as on the Prayers page (`PrayerBook.isOfferedNow`: one said
at noon leaves the evening's to pray); the Mass hangs the Mass
at Bolsena, its line the feast's name (`TodayInChurch.title`; "Prayers
and readings for today" until the propers arrive) and its fact the rank
and colour beside a small silk (LESSER FEAST · WHITE); the Office hangs
Millet's Angelus, its line the hour it is ("Terce") and its fact NOW · UNTIL NOON beside the lit dot
(`CanonicalHour.clockWord`, which the Office's landing reads too). The two
liturgy paintings are the Prayer Book's topics' (`PrayerBookPainting.
topic(id:)`). The feast
is named in the Mass row's line and not over the two rows. The fact
stands where a routine app puts a duration: this app never estimates
one. A gold seal rides on the painting's corner only where the app
knows the prayer was prayed (today's day of the consecration, the
hour's order prayed to its Amen); the Mass and the Office are never
marked. VoiceOver hears each row as one sentence (`TodaysPrayerRow.
spoken`: name, line, fact, "prayed today"). **No state in this section
may shame the user**: no "0 days", no "missed", no empty track. True
Devotion is reached from the reading shelf below, Explore and the
Chapel's Library tile, not from here.

The search glass (VoiceOver: "Explore", hinted "Search") pushes
`AppRoute.explore` (`Views/Home/ExploreView.swift`), titled Explore in
its bar: at rest it browses — one line saying what the page is
("Everything in the app, and a search across it all.") over an epigraph
(Mt 7:7), then ROSARY MYSTERIES, a line saying what the mysteries are
("Scenes from the lives of Jesus and Mary, prayed with the Rosary.")
over the five devotions as painted banners, each opening its mysteries'
page, where the Rosary's three forms stand (the Scriptural Rosary and
the Rosary Aloud once had banners of their own beneath the five, as
though they were other devotions; typed search still finds both, and
opens the day's mysteries' page, as it finds Pray the Rosary, which
wins a tie so "rosary" and "rosario" name the Rosary itself first;
the three hang today's mysteries' painting on the search's card, and
any other door with no painting stands its glyph in an outlined window), and a quiet "New to the Rosary? · How to
Pray" door under that (How to Pray was the fourth item of the index at
the foot of the page, where a newcomer never reached it); then
Prayers (the occasion orders as paintings with their names alone,
most needed first, Before Mass leading), Chant (All 104 Chants, Songs
to Mary, the Mass of the Angels and Sets of Chants, its link CHANT
LIBRARY), Mass & Hours (Today's
Mass | Hours of Prayer, each over its book's Church name, Daily Missal
and Divine Office), Spiritual Reading (ALL BOOKS), and Learn More's
ruled index — and typing searches mysteries, library doors, library readings,
chants, the Prayer Book's orders and prayers, and meditation sets at once
(a set by the label the shelf shows as well as the one the server
stores, so "gospel" finds the Scriptural sets). **The two shelves take in what the reader uses**
(`ExploreShelves`, `RecentShelf`): each thing prayed or sung lately
takes one place, leading the shelf newest first under a small RECENT
(the chant tiles' note reads Recent), and the least needed default
gives way first, Before Mass last; the shelf never grows or repeats.
The prayers are `PrayerBookStore.recent`, noted when the pray-along
opens on an order or a single prayer (the day's three hours, and the
Angelus or Queen of Heaven alone, are never kept); the chants, the two
sung most recently (`ChantShelfStore.recent`), each with its setting
where its titles do not say it. On the
device only. The set index is fetched quietly for search but deliberately
never listed on the browse page, and the field is deliberately not
auto-focused: the page is a place first, a search second. The real
search field lives on Explore, not on home.

**There is one search** (`Models/AppSearch.swift`, drawn by
`Views/Home/AppSearchResultsView.swift`; the "one app search" design,
option E, Oct 2026). Explore's field, the Prayers page's glass and the
Chant page's glass all open it; the two pages push
`.search(from: .prayers)` and `.search(from: .chant)`, which is
`ExploreView(origin:)` with the field focused on arrival (not again
on coming back from a result), the system bar hidden
and CANCEL beside the field as the way back. From Explore the page
becomes the same search once the field is touched: the bar slides away,
CANCEL stands beside the field (it clears the words and brings the
browse page back), so the search looks one way wherever it is opened.
Before a word is typed it offers RECENT, the last six searches that led
somewhere (a result opened, a card's act, or the keyboard's Search;
`SearchRecents`, on the device only, with Clear), and TRY, five searches
for the page's kind (`AppSearch.Origin.suggestions`, each tested to
find something). The field wears the gold outline the chant search had.
It finds Rosary mysteries (a
devotion, or one mystery by its name), the app's doors, readings,
prayers (a topic, an order of prayer, by its day's name too, then the
prayers, from `PrayerBook.topics(matching:)`, `searchOrders` and
`search`), chants (by name, then by the prayer they sing and their sung
words) and the meditation sets, everything but the sets bundled, so it
works offline, and every match folded by the one fold, `SearchText.fold`
(case, accents, æ and œ, and "coeli" read as "caeli", so Regina Coeli
finds the Regina Cæli). One letter finds only names with a word that
begins with it ("m" once listed some 150 things). The chants' names and
sung lines, the largest part of what is searched, are folded once, not
at each keystroke (the Prayer Book's index is prepared the same way);
the page searches again only when the words or the meditation sets
change, and redraws at once, without a fade at each letter. Within a
kind the closest names stand first (`AppSearch.ranked`), and the kinds
follow the one whose names answer closest (`relevanceOrdered`), the
page's own kind still leading: "novena" once listed a page called
Prayers, found by its other words, above every novena. The kind of the
page it was opened from leads: its hit whose name answers closest
stands on top as a row-sized painted card (one button, "Best match: …"
to VoiceOver) with PRAY (an outlined capsule) or the play disc at its
trailing edge, and the card's twin (the Angelus prayer under the
Angelus order) is not listed again; from Home no kind leads and the
card is the closest name of any kind. A hit found only by its words or
other names (the Daily Prayers topic for "angelus") is never the card.
With every kind shown, each section lists three under its heading and
count, then See all N, so every kind is in sight over the keyboard;
chips under the field, All and then one per kind with its count, show
one kind alone, listed whole (to 60). VoiceOver hears the kinds and
counts once the reader pauses. Prayers and Chant each searched in place
once, in two looks, the chant one with Try, Refine, scopes and filters;
all of it went. The chips only scrolled to a section until Dec 2026,
and the card stood 140 points tall over the keyboard.

**Pages push, tasks sheet.** Content destinations — the Missal, the
Office, True Devotion, Spiritual Reading (the shelf, its books, their
chapters), How to Pray, In Scripture, the Marian Library,
Carlo Acutis, the Chant Library and a chant's page, Settings, Explore — are `AppRoute` cases that slide in
from the right; each draws its own gold Back in its toolbar (so never
apply `navigationBarHidden` to them). The exceptions are the pages
whose chrome is their own: the Daily Missal and the Office's hour
reader, whose collapsing headers carry their back button, and the two
**chapter readers** (Spiritual Reading and True Devotion), which
withdraw their chrome as the page moves and carry a floating
`ReaderBackCapsule` instead. Their title pages — the shelf, a book
page, True Devotion's own, the Office's ledger of hours — keep the
system bar and the gold Back like everything else; only the reading
surface hides it. Also drawing their own chrome (bar hidden, Back on
the page): the mysteries' page and the Rosary's own page in its three forms
(`RosaryConfirmPage`: a set's, the Scriptural Rosary's, the Holy
Rosary's), the Guided Rosary, the Prayer Book's pray-along and its topic
pages (`PrayerBookChapterView`, its Back over the painting), the one
search opened from a page's glass (`.search(from:)`, whose CANCEL is
its Back), and the prayer and completion screens. A page may hide the bar only if it draws its own Back in every
branch. Not every push is an `AppRoute`: True Devotion's chapters are
closure `NavigationLink`s, and the Missal's Ordo page a
`navigationDestination(isPresented:)`. An hour of the Office is an `AppRoute`
(`.officeHour`, holding the landing's view model), so it can push a chant's page.

A page that hides the system bar hides the back-swipe with it, so it
owes a way out from **every** branch it can draw, not just the loaded
one. A spinner or an "unavailable" message with no Back is a screen
only a force-quit leaves; both readers had one, and both now carry the
capsule in those branches too. Sheets are for tasks, trays and short
asides — the editors, pickers, the journal editor, How
you'll pray, the calendars, reading options, a chant's score, and
About's three short texts; a destination with onward doors of its own
is pushed.
The tab bar lays its five labels out content-sized with even gaps (not
equal cells), the Routine tab on the centre line; there is no raised
button.
The bar, and the chant player standing on it, ignore the keyboard's safe
area (`ContentView`): with a keyboard up they stay at the foot of the
glass, under it, and the pages keep no room for the player while it is
up. Riding up with the keyboard, the bar covered
whatever stood above it on every page with a field. Don't take the modifiers off.

> Journal is **not** blocked on the API. Entries are a local SwiftData model
> (`Models/JournalEntry.swift`); nothing is sent to the server.
