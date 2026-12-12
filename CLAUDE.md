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
    ├── OTHER WAYS TO PRAY: The Scriptural Rosary · No Meditation (the Audio
    │   Rosary), each opening its own page with these mysteries chosen
    ├── MEDITATIONS ("a short reading on each mystery"): gallery of tiles
    │   (default) or ruled list (remembered), pinned sets on top, the
    │   funnel → "Kind of meditation" tray
    └── Tap a set
        │
        ▼
The Rosary's own page (RosaryConfirmPage — a set's, the Scriptural
Rosary's and the Audio Rosary's are the same page)
    │
    ├── The painting dissolving into the page, Back over it
    ├── Kicker, name in Cinzel, one italic line (a set's: "From" its book)
    ├── YOUR ROSARY TODAY: rows only, no choices — Mysteries (not for a
    │   set), Voice & speed (the prayers' speed; meditations stay at 1×);
    │   a set's page is one card of settings instead (Voice and speed,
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

## The Rosary Structure

### Mystery Types & Schedule

**The two schedules** (Settings → Devotion → Daily Mysteries; Traditional unless chosen):

| Day | Traditional (default) | Modern (RVM 38, 2002) |
|-----|-----------------------|-----------------------|
| Sunday | By season — Joyful in Advent, Sorrowful in Lent, Glorious otherwise | The same |
| Monday | Joyful | Joyful |
| Tuesday | Sorrowful | Sorrowful |
| Wednesday | Glorious | Glorious |
| Thursday | Joyful | **Luminous** |
| Friday | Sorrowful | Sorrowful |
| Saturday | Glorious | **Joyful** |

> **Note:** Traditional is the pre-2002 schedule and the default; no install's day changes unless its user chooses Modern. The home grid shows the sets the week prays (`ScheduleService.weekCategories`, derived from the weekday rule, in the week's order from Monday) and then the Seven Sorrows: on Traditional that is the 2×2 of Joyful, Sorrowful, Glorious and the Sorrows, as it always was; on Modern the Luminous stand after the Glorious, the week's four Rosaries form the square, and the Seven Sorrows, a chaplet rather than one of the week's sets, span the row beneath them (an odd count gives its last card the whole row, never a half-width card beside an empty cell). `HomeViewModel.allCategories` is read fresh like `todaysCategory`, so the grid follows a change of schedule the moment Settings is left. The Luminous Mysteries are always available from the grid's VIEW ALL page or from Explore. **Modern keeps the seasonal Sunday:** RVM 38 gives Sunday to the Glorious but leaves room for the liturgical season, and with the custom kept the two schedules differ only on Thursday and Saturday, which is how the sheet describes them. The choice is `UserSettings.mysteryScheduleRaw` (`MysterySchedule`, raw values `traditional`/`modern`), read by `ScheduleService.category(for:)` as a default argument, so every surface that names or opens "today's mysteries" follows it without passing it along. **It is a per-user client preference:** the server's `LiturgicalCalendar` and the web copy keep the traditional schedule and are not changed by it. A debug build can be launched on another day with `SIMCTL_CHILD_LUMEN_VIAE_TODAY=2026-10-01` (`ScheduleService.today`).
>
> `ScheduleService` computes the seasons on device (Easter by Meeus/Jones/Butcher; Lent = Ash Wednesday up to Easter; Advent = the Sunday on or after Nov 27 through Dec 24) and its **Traditional** schedule is kept **identical to the server's `LumenViae.LiturgicalCalendar`** — Christmastide and Eastertide deliberately count as "ordinary" for this rule on both sides. Change the two together, along with the site copy (the web app's home, dashboard and category pages). The day names the app shows (`MysteryCategory.daysPrayed`, and `Mystery.daysPrayed`, which reads it) are computed from the rule by `ScheduleService.daysPrayed`, so they follow whichever schedule is chosen; `MysteryData` no longer carries them. The server's `mysteries.days_prayed` column is not decoded by the app, and as of Sept 2026 it (and `priv/repo/seeds.exs`) still carries older, non-traditional days — fix it there before anything shows it.
>
> `ScheduleService` also gives Septuagesima, Pentecost and Trinity Sunday (`septuagesima(year:)`, `pentecost(year:)`, `trinitySunday(year:)`), which the Chant Library's wheel cuts its six seasons at (`ChantYear`: Advent, Christmas to Septuagesima, Lent, Easter, Pentecost's octave, after Pentecost). **Those six are for display only** and decide nothing about which mysteries are prayed: that stays `season(for:)`'s Advent, Lent and ordinary, as the server reckons them.

### The Prayer Day

**Everything prayed is counted on one day, and it turns at four in the
morning, not at midnight** (`Models/PrayerDay.swift`, built on
`PrayerBook.dayBeginsAtHour`, the one constant). Night Prayers and a
late Rosary belong to the evening they close: said at half past twelve,
both count for the day before, and the day that follows still asks for
its own. The Rosary's history had turned at midnight and the Prayer
Book's offered at four, so a Rosary and Night Prayers said together
after midnight landed on two days, and the Chapel showed one offered
and the other not.

The prayer day decides the history and the streak
(`PrayerHistoryService`: `sessions(on:)` is the prayer day an instant
falls in, `sessions(onPrayerDay:)` a day by its date), the Prayer
Record's calendar, week row and TODAY, the Chapel's Today tile, focus
and flame ("Prayed today", the week's ring), `StreakWidget`, milestones,
the Pray button's Continue (`InProgressPrayer.isContinued`), and the
Prayer Book's offered (`PrayerBookStore`). A prayer day is named by its
calendar date's midnight — 12:30 AM on a Wednesday is Tuesday's, named
Tuesday 00:00 — so it drops into a calendar grid and a `Set<Date>`;
`PrayerDay.interval(of:)` runs from four to four, 23 hours when the
clocks spring forward within it and 25 when they fall back, and the turn
is read off the wall clock, so both changes leave it at four. Sessions
are stored with the moment they ended, as they always were, and counted
into days on read: nothing stored changes, and past history is recounted
by the rule. `PrayerDayClock` holds today's prayer day as
`CanonicalClock` holds the hour — asleep to the next turn, refreshed on
foreground — and the Chapel and the Prayer Record read it, so they roll
over at four while they are open; home's hour row already redraws at
four on `PrayerBookHourSchedule`.

**What the Church's calendar decides stays on the calendar day:** which
mysteries are today's (so a Rosary begun at 12:30 AM on a Wednesday
prays Wednesday's mysteries and counts for Tuesday), the Missal's and
the Office's dates, the liturgical seasons and feasts (the Chapel's day
strip, which at 1 AM names the new day's feast over a Chapel still
counting the evening's prayers), the consecration's day numbering, the
journal's TODAY, and the day's reading measure (`ReadingDayMeter`),
which is reading rather than prayer. The Rosary's resume and the guided
Rosary's kept place expire after 24 hours, not at a day's turn, and are
unchanged.

### The Mysteries of Each Set

These are the app's own names (`Data/MysteryData.swift`). The server's
`mysteries.name` words five of them differently — The Coronation of Mary,
The Baptism of Jesus, and the fourth to seventh Sorrows (Mary Meets Jesus
on the Way to Calvary · Jesus Dies on the Cross · Mary Receives the Dead
Body of Jesus in Her Arms · Jesus is Placed in the Tomb) — and a CSV import
must match the **server's** names exactly.

**Joyful Mysteries:**
1. The Annunciation
2. The Visitation
3. The Nativity
4. The Presentation
5. The Finding in the Temple

**Sorrowful Mysteries:**
1. The Agony in the Garden
2. The Scourging at the Pillar
3. The Crowning with Thorns
4. The Carrying of the Cross
5. The Crucifixion

**Glorious Mysteries:**
1. The Resurrection
2. The Ascension
3. The Descent of the Holy Spirit
4. The Assumption
5. The Coronation

**Luminous Mysteries** *(Available, not in default rotation):*
1. The Baptism in the Jordan
2. The Wedding at Cana
3. The Proclamation of the Kingdom
4. The Transfiguration
5. The Institution of the Eucharist

**Seven Sorrows of Mary** (Special devotion):
1. The Prophecy of Simeon
2. The Flight into Egypt
3. The Loss of Jesus in the Temple
4. Mary Meets Jesus Carrying the Cross
5. The Crucifixion
6. Jesus Taken Down from the Cross
7. The Burial of Jesus

### Kinds of Meditation

There is no "type" field and no default kind. A meditation set is a
server-authored set of five (seven for the Sorrows) carrying `labels`
from the web app's vocabulary (`LumenViae.Rosary.Labels`): Considerations
(shown as **Reflections**), Contemplative (shown as **Inside the
Scene**, the title onboarding's Kinds of Meditation gives it), Saints,
Scriptural (shown as **Gospel**), Intentions —
see Content Requirements below. As of Sept 2026 the Saints sets are
Liguori, Ignatius, Chrysostom, Newman, Augustine and Aquinas, beside
Sheen, Emmerich, Agreda, Faber and Guéranger. **No
set carries Intentions**: the backend's curation guide
(`docs/MEDITATION_CURATION_GUIDE.md`) admits only verbatim text from
public-domain editions, so originally written vocation sets ("As a
Father", "In Times of Suffering") are not planned — don't build UI that
waits for them. The quick act's "today's Rosary" picks one of the day's
sets at random.

The Rosary is **one prayer in three forms**, chosen on each mysteries'
page: with a meditation set, as **the Scriptural Rosary** — a verse for
every Hail Mary, no meditation — or as **the Audio Rosary**, every
prayer said aloud with no readings between (it was the Rosary Aloud,
then the Holy Rosary, which a newcomer could not tell from the Rosary,
then the Rosary Said Aloud, whose "said aloud" a regular reader found
confusing (Oct 2026); the mysteries' page lists it under OTHER WAYS TO PRAY
as **No Meditation** · "Every prayer said aloud, nothing read between",
since every Rosary is now said aloud and this one only leaves the
meditation out — Abraham, 5 Nov 2026: "audio rosary should just be say
no meditation on the select screen"). Every page reads its name from
`ScripturalRosaryViewModel.displayName` (`holyRosaryName`). The forms are
`RosaryForm` (`Models/RosaryForm.swift`); the Scriptural Rosary is not a
kind of meditation, and the filter's "Scriptural" label reads as
**Gospel** so that one thing on the page is called Scriptural. The app
once looked as though it held four Rosaries — Pray with a Meditation, the
Scriptural Rosary, the Rosary Aloud, and an "Every prayer aloud" switch
that quietly made a fourth of the first — each with its own door in a
different place.

## App Tabs

**The Chapel is archived** (Oct 2026, `ArchivedPages.chapel`): the bar
shows **Chant** in its place, the Chant Library as a tab root
(`ChantLibraryView(isTabRoot:)`, no Back, its foot clear of the bar;
its glass opens the one search, pushed over the tab). `AppTab.barTabs` is the bar's list. While the switch is on,
`switchTo(.chapel)`, the debug launch tab and the first-use tour's last
tab stop open Chant, and a push of `.chantLibrary` turns to the tab, as
the Prayer Book's doors do. The Chapel's view, tiles and saved layout
are untouched; set the constant false and it is back in Chant's place.
The Prayer Record and the Journal are reached from Settings → Devotion
and Explore's search, and the Journal from the completion screen; the
Daily Prayers row stands down in Settings, since only the Chapel reads
the rule. The Chapel's doors described below are the ones it has when
it is brought back.

`AppTab` (in `Components/CustomTabBar.swift`) has seven cases, but the bar shows
four — Progress is reached from the Chapel's flame tile and Library tile,
Settings → Devotion and Explore's search instead, to keep the bar from
crowding the raised Pray button, and the Journal, which gave its place to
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
| Home | Yes | Search glass → Explore, today's mysteries, mystery grid, Today's Prayer, the reading shelf, quote |
| Consecration | Yes | The 33-day preparation for Marian consecration |
| Prayers | Yes | The Prayer Book: six shortcuts, the order for this hour, Everyday Prayers, prayers to Mary, every occasion and topic, and a search behind the head's glass (see The Prayer Book below) |
| Journal | No — pushed, via Settings | Reflections, searchable, stored on device |
| Progress | No — pushed, via Settings | Streaks, milestones ahead, prayer history ("Prayer Record") |
| Chant | Yes, while the Chapel is archived | The Chant Library (see The Chant Library below) |
| Chapel | No — archived (`ArchivedPages.chapel`) | My Chapel — the user's arrangeable page (Settings and About live in the home masthead) |

The **Pray** button raised over the bar runs the user's chosen quick act
(today's Rosary by default), and **press-and-hold** opens a tray of their
chosen devotions (`PrayShortcutTray`).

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
**ph-faders → Settings** and **ph-info → About** together on the left,
the search glass alone on the right. No flame — the streak lives in the Chapel's own Prayer Streak
tile, which opens the Prayer Record (the whole tile is its door; Settings →
Devotion is the other standing door to the Progress page, and Explore's
search finds it as "Prayer Record"). The masthead is the **only** door
to Settings and About — not the Chapel's day strip, which reads the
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
and CANCEL beside the field as the way back, and one quiet line in
place of the browse page before a word is typed. The field wears the
gold outline the chant search had. It finds Rosary mysteries (a
devotion, or one mystery by its name), the app's doors, readings,
prayers (a topic, an order of prayer, by its day's name too, then the
prayers, from `PrayerBook.topics(matching:)`, `searchOrders` and
`search`), chants (by name, then by the prayer they sing and their sung
words) and the meditation sets, everything but the sets bundled, so it
works offline, and every match folded by the one fold, `SearchText.fold`
(case, accents, æ and œ, and "coeli" read as "caeli", so Regina Coeli
finds the Regina Cæli). The chants' names and sung lines, the largest
part of what is searched, are folded once, not at each keystroke (the
Prayer Book's index is prepared the same way); the page searches again
only when the words or the meditation sets change. The
kind of the page it was opened from leads: its hit whose name answers
closest stands on top as a painted card (one button, "Best match: …"
to VoiceOver) with PRAY (an outlined capsule) or the play disc and
LISTEN beside it, and its section comes first, the other page's kind
second; from Home no kind leads and the card is the closest name of
any kind. A hit found only by its words or other names (the Daily
Prayers topic for "angelus") is never the card. A section per kind
follows, and chips under the field, one per kind with its count, the
card's kind first and lit until the scroll moves, scroll to a section
and light for the section at the top. They never filter, so
there is no All. VoiceOver hears the kinds and counts once the reader
pauses. Prayers and Chant each searched in place once, in two looks,
the chant one with Try, Refine, scopes and filters; all of it went.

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
closure `NavigationLink`s, the Office's hours a
`navigationDestination(item:)`, and the Missal's Ordo page a `navigationDestination(isPresented:)`.

A page that hides the system bar hides the back-swipe with it, so it
owes a way out from **every** branch it can draw, not just the loaded
one. A spinner or an "unavailable" message with no Back is a screen
only a force-quit leaves; both readers had one, and both now carry the
capsule in those branches too. Sheets are for tasks, trays and short
asides — the Pray tray, the editors, pickers, the journal editor, How
you'll pray, the calendars, reading options, a chant's score, and
About's three short texts; a destination with onward doors of its own
is pushed.
The tab bar lays its four labels out content-sized with even gaps (not
equal cells), padded clear of the raised Pray medallion.
The bar, and the chant player standing on it, ignore the keyboard's safe
area (`ContentView`): with a keyboard up they stay at the foot of the
glass, under it, and the pages keep no room for the player while it is
up. Riding up with the keyboard, the bar and the Pray button covered
whatever stood above it on every page with a field. Don't take the modifiers off.

> Journal is **not** blocked on the API. Entries are a local SwiftData model
> (`Models/JournalEntry.swift`); nothing is sent to the server.

### The Chapel Tab

> Archived, Oct 2026 (`ArchivedPages.chapel`; see App Tabs). Kept as
> built, and described as it was.

The old Me/Account tab slot, rebuilt as **My Chapel**
(`Views/Chapel/MyChapelView.swift`, from the "My Chapel" design
handoff; its sections redrawn by the "Chapel Redesign" handoff, Oct
2026): a page the user arranges **in place** — no customize sheet.
Two ideas drive it: a single focus at the top (the first unoffered act
on the rule, set large with the page's one gold CTA, advancing on its
own as acts are offered — derived, never stored; the rule all offered,
it reads ALL PRAYED TODAY over "Thanks be to God", true at any hour,
where "Rest now" once sent someone who had prayed by half past six back
to bed), and an arrangeable
grid of sections below. Long-press 450ms anywhere (cancelled by >8pt of
movement) — on the page, on a tile that opens on a tap, or on the
quiet parts of a tile full of doors — the coach ribbon's "Show me" (one-time,
`userSettings.chapelCoached`), or the foot's ARRANGE THIS PAGE all
enter arrange mode, drawn from the Arrange board of the earlier
"Chapel Page Redesign" draft, since the Chapel Redesign draws none:
the page's head (the day strip, the focus and its gold act) crossfades
to a REARRANGE head with DONE — the page's one gold act while
arranging — over one line saying how ("Drag a section by its handle to
move it. Tap one to make it full or half." — in words, since the
fonts carry no ⠿), held at the top of the glass over the
page's deep ground, opaque behind every word and fading only in a band
beneath them, so a scrolled row never shows through the line (the scroll keeps its room, and drops the band's
32pt inset while arranging so the rows begin under the head, not fifty
points below it), since DONE is the only way out while the tab bar is
gone, and read first by VoiceOver; the page scrolls back to the top, and
every section folds to a 58pt row (`ChapelArrangeRow`: a grip, its
name, FULL in a capsule at full width or HALF under the name at half,
and a ✕ laid over its trailing edge above the carry gesture,
`ChapelHideButton`), so most of the page fits the glass and the rest
is a short scroll, begun anywhere: a row is carried by its grip alone,
at once (a 44pt hit area of its own, the full height of the row), and
the rest of the row answers only to a tap, so a swipe begun on a row
scrolls the list; the scroll stands still while a row is carried. The
whole row once carried at the first touch, and a swipe meant to scroll
moved a section to the top; then a hold anywhere on it carried it
(a 0.28s long press sequenced before a drag, laid beside the scroll),
and the scroll's pan never began from a row at all — a long press and
then a drag inside a ScrollView is not to be relied on, so it must not
come back. On a 6.1" phone the last rows of nine stand under the tray
until scrolled to. A mode's
drawing gives way to the other's at once while the arriving one fades
in (`MyChapelView.modeSwap`): a full tile and its row crossfading in
one slot held the tile's height until the fade had ended, and the page
then jumped. The tab bar yields to a tray of HIDDEN SECTIONS
(`ChapelTray`, chips in a `ChapelChipFlow`; `router.chapelArranging` is
how ContentView knows), whose measured height the page's foot keeps
clear of, however many sections it holds.
A row is carried (it lifts with a light tick, MOVING, 318 wide, level
with the column and following the finger up and down, leaning up to
±9° into the travel — centred on the finger, a row lifted by its grip
hung half off the glass; a dashed slot opens at the landing, LET GO TO
PLACE IT HERE),
tapped to switch between its section's **two authored layouts** (full
`span 2` / half `span 1` — each a different drawing, never the full
squeezed), or hidden; a chip is tapped back onto the page's end or
dragged to a place of its own. VoiceOver, which cannot drag, has each
row's moves as actions — Make half or full width, Move up, Move down,
Hide — and a chip's double-tap puts its section back. Nothing is
deleted: the tray always holds what's off the page, and a stowed flame
keeps counting. The tiles once swayed ±0.5° in arrange mode, wore a ✕
badge at their shell's corner, and were carried at full size down a
page three thousand points long; the folded rows replaced all three.
Reduce Motion drops the lifted row's lean and the slot's growth, and
the change of mode is a fade alone (`MyChapelView.modeChange`, and
`beginChapelArranging(reduceMotion:)`, which every hold passes): the
tiles do not fold nor the rows slide to their places, and the tray
fades in rather than rising.

Above the grid, fixed: a day strip (liturgical-colour diamond from the
missal vestment + weekday · feast via `TodayInChurch`) and the focus
block. The strip carries no app chrome — it reads the day, and the room
that buys is what lets a long feast set in full — with one exception at
its right: the journal's pencil, a 40pt gold-ringed circle answering to
44, which opens `JournalEntryEditorView(isMidPrayer: false)` as the
Journal does ("New reflection" to VoiceOver), under the sheet grammar's
header: the date over NEW REFLECTION (REFLECTION when one is edited,
DURING PRAYER over it from a mystery being prayed), CANCEL and SAVE
beside them, SAVE dimmed until something is written. With the Journal off the
tab bar, a new reflection needs a door that is always on the page, and
the Journal tile can be put away; the Chapel is where reflections
are kept, and the Journal tile still opens the whole journal
(`push(.journal)`). Tiles (vocabulary `Models/ChapelTile.swift`;
layout persists as `userSettings.chapelLayout`, validated against known
ids on decode, with a one-time migration from the old `meWidgets`
order; a tile newer than a stored layout is inserted in its default
place, not appended; the redesign added, renamed and removed none, so
every stored layout reads as it did): **Today** (the rule as a string
of beads on a raised card lit from its corner — the page's only card
with a halo, since it is the working list and the picker itself; the
focus block above it carried a "CHOOSE ANOTHER" jump down to this tile
and no longer does, since the ledger is a scroll away on the same
page; one bead to an act on a gold thread, gold once prayed, the next
ringed and lit on a wash of gold with its name a size larger, the rest
an empty ring; every row shows at its trailing edge what a tap does —
PRAYED with the seal, BEGIN › / CONTINUE › until then, every act on
the rule being one the app watches finish (the row marked by hand went
out with the acts that needed it); the Rosary, the Scriptural Rosary,
the Audio Rosary, the Seven Sorrows and the consecration day check from real
data, and the Prayer Book's three orders from their Amen
(`PrayerBookStore.wasOffered`), reset when the prayer day turns at four
in the morning (the consecration day by its own numbering, on the
calendar); "3 of 5 prayed" in the ruled foot; the half is a figure
"2 / 4" over a row of tappable cells; the tile once opened on an italic
line saying what a rule is, which the beads and their BEGIN now say),
**Consecration** (the preparation's own painting —
`ConsecrationPhase.heroImageName`, the one its day page opens on, chosen
in one place, `ChapelConsecrationTile.paintingName`, so a painting made
for the tile is a one-line change — run to the card's edges under a
scrim, the day as a figure "Day 14 / 33"
over the day's own title on its floor, CONTINUE beside it, and de
Montfort's four preparations as a segmented road along the floor,
tracks weighted 12/7/7/7 days; the half counts "14 / 33" over the
preparation's name; made, "Consecrated" with its date; not begun,
"Consecration to Mary" over the Annunciation; chosen ahead, the same
over "Day 1 is Monday, October 19", and off the rule until that day),
**Prayers**
(`ChapelPrayerBookTile`, the Prayer Book under the name its tab
carries: a leaf darkening down the card, the order for
the hour it is set large and centred with its one line, a door to the
book, over an outlined PRAY — outlined because the page's one filled
gold act is the focus block's — and the day's three hours ruled off
along the floor, each its bead (gold once prayed, ringed while it is
the hour's), its name — MORNING, NOON or EVENING, NIGHT, the Prayers
page's own stations (`PrayerBook.hourName`) — and where it stands —
"Prayed", "Now", or when it is said, never "missed" — and each a door
that prays its own order; the Angelus counts as prayed for the bell
being kept, as on the Prayers page (`PrayerBook.isOfferedNow`), so
one said at noon leaves EVENING to pray, where the Today tile counts
it once a day; the station it is rides the title line, turning on the
book's own schedule; the half is the hour's order over the three beads, each with
its hour's own glyph (`lv-rooster`, `lv-bell`, `lv-lamp`) in place of
its name, which had no room — MORNING and ANGELUS shrank to two sizes
beside NIGHT, and the Regina Cæli could not be set — and the whole tile
prays it; its line under the order is the Prayers page's own
sentence for the hour, `PrayerBook.daySummary(of:on:)`, which the
Prayers page's hour card sets too, so the tile and the page never say what one order is in two
ways; the reader's ribbons stand on the Prayers page's Saved, no
longer here), **Reading** (the open book standing on a shelf
with the author and the place beside it — "St. Thérèse · Chapter IV" —
and the other books under way standing as spines beside it: tap a
spine, or swipe the face, to bring that book forward; the tile is not
one door, because made one, every spine opened the book in front of it
and the rest could not be reached; "2 more books started" rides the title
line; the half stands the book over its title; empty, the books'
cloths over "No book open yet · choose one" and ALL BOOKS; no bar of the book read — the board drew
one, and a share of a book is a judgement of the reader the shelf
never makes), **Today in the Church** ("Mass & Hours" at half, where
the whole name has no room; on the deep ground, the date on a
calendar leaf beside the feast with its rank — "Lesser Feast"
(`rankLabel`), the vestment's diamond before it, the colour said to
VoiceOver alone (`TodayInChurch.spokenMeta`, "Lesser Feast, white
vestments") — over a ledger of the Church's two books for the
day: THE MASS, Today's Mass over the first words of the day's entrance
chant ("Entrance chant: Let us all rejoice"), in English, read from
the missal's proper — no more than five words, and never ending on a
word that leaves it hanging (`TodayInChurch.incipit(of:words:)`, "The
mouth of the just", not "The mouth of the"; the Latin three-word form
is kept for `appTests/ChapelLiturgyTests.swift`) — and HOURS OF PRAYER by
the hour it is now by its Church name
(`CanonicalHour.plainName`: "Vespers" over "The hour now"), from `CanonicalClock` — the
board said the next
hour, but the Office opens on the present one; until the propers are
known the leaf names "The Mass of the Day" and the Mass row "Prayers
and readings for today"; no bare "1962" stands on the title line; the
page loads the day again when it comes back to the
foreground, refreshing `CanonicalClock` first as every page that shows
the hour must, and at every turn of the canonical hour, midnight included,
and `TodayInChurch` lets go of the last day's feast before it looks for
the new one's, and sets no feast fetched for a day that has ended while
it was asked, so a Chapel left open overnight — even offline — never
sets today's date beside yesterday's feast; split out of the Library so one heading is true of everything
beneath it; a layout saved before it existed seats it beside the
Library, at the Library's width, and on the page only if the Library
is — `ChapelPlacement.completing`, which the Me migration shares; the
half is the date and the feast over two doors), **Library** (bound
like a book, a second rule inside its edge: BOOKS — True Devotion,
Spiritual Reading, the Marian Library — and GUIDES — How to Pray, In
Scripture, Carlo Acutis — (one section, BOOKS AND GUIDES, while either is
down to one door) and YOUR PAGES — the Prayer Record and the Journal,
whose only other doors, the flame and the Journal tile, can be put
away — as a ruled index of doors, each name over a
line saying what it holds, with no glyphs, over Augustine's line; the
half keeps the three books and makes SEE MORE a door to Explore),
**Chant** (the Chant Library's player on cloth: the chant it last sang,
or tonight's song to Mary until it has sung one, which the title
line says — its disc plays it ("Play Hail, Holy Queen (Salve Regina)"
to VoiceOver), its name, the Latin over the English and the setting
as the library sets one mid-line (`Chant.settingMidLine`, "Hail, Holy
Queen · simple melody"), opens the chant's page, and BROWSE CHANTS (BROWSE at half) opens the
library; beneath, a staff of
square notes in one fixed contour, the same for every chant and never
lit by the voice — the app holds no pitches, so it is a picture of
chant and must never pass for this chant's melody, whose score is a tap
away — with a gold playhead, the only thing on it that moves; the staff
is a view of its own that reads the player, so the player's ticks
redraw it and not the tile. The elapsed time is said nowhere on screen
but by the playhead, at both widths, and to VoiceOver on the staff, as
words ("Sung so far, 1 minute 5 seconds of 3 minutes 20 seconds"); the
clock once rode the title line and redrew the whole tile every second),
**Journal** (titled Reflections until Oct 2026; its id is still `reflections`)
(on the quote ground, the latest journal entry in the upright medium
face under an illuminated versal, or its gilded opening mark when it
opens on a quotation (`VersalCut.opensOnQuotation`: a lone apostrophe,
'Tis, is no quotation), or beside a rule of gold fading down when it
opens on no letter; a passage kept from a book is quoted without its
citation, and any other entry is the journal's `previewText`, newlines
flattened; when it was written rides the title line — "Today",
"Yesterday", the weekday through the week, then the date, turning at
midnight while the page is open (the tile reads `CanonicalClock`, whose
Matins begins at midnight, since the journal's day is the calendar's) — and OPEN
THE JOURNAL the foot; at half the day is the foot's note), **Prayer
Streak** (the flame as an ember in the dark; stands directly under
Today, because a record of days prayed belongs beside the day it
records and onboarding's closing line promises it is being kept; the
title line says "Prayed today" or "Not yet today", never "missed", and the
ember burns quieter until the day is lit; the figure reads "12 days in
a row" beside the ember, over the next milestone as an invitation, and
the week is drawn beneath as a small Sunday-to-Saturday calendar, each
day's initial over its bead and today ringed — "This week" under the
figure with bare dots beside it once read as one confused count; the
half centres the ember over "12 days" with the week as seven beads on
its floor — the one centred half; the whole tile opens the Prayer Record
at both widths, and has no foot. To VoiceOver it is one sentence in the
screen's words — "12 days in a row, not yet today. This week, prayed
Sunday, Monday and Tuesday. Next, 54 days, a Rosary novena, 1 day
away. Opens the Prayer Record." — the days prayed by name, never a count out of seven, which
read midweek as a shortfall).

**Each section its own object** (the "Chapel Redesign" handoff,
`ChapelTileFrame` in `Views/Chapel/ChapelTiles.swift`): a card at a
16pt corner cut from the section's own ground (`ChapelSurface`) — the
rule lit on `cardElevated`, the flame's ember on `backgroundDeep`, the
consecration's painting, the Prayers tile's leaf from `cardElevated`
down to `backgroundDeep`, the shelf and the chant on `cardBackground`,
the journal on `quoteBackground`, the liturgy on `backgroundDeep`, the
library on `cardBackground` with an inset rule — and an
`AppLine.hairline` edge at the ground's own strength (`gold@0.18`
on the deep liturgy to `gold@0.42` on the lit rule). The tile names
itself on its own first line, inside the card: the name in Cinzel at 17
(15 at half) in cream, an italic note at 13.5 on the right, or the
rule's EDIT (`onEdit`, the list's edit control where a list's is looked
for; as a foot act it read as one more BEGIN row). Padding 18/18/6 at
full and 16/14/4 at half; then the body; then what the tile pins to
its floor (`floor`: the week under the flame, the hours under the
Prayer Book, the road under the consecration's day, the liturgy's
doors), after a Spacer; then the foot, ruled off at `gold@0.16` unless
the body ends on a line of its own (the reading shelf) — full: an
italic note at 13 left, the gold text act right (`labelFont 10`,
tracking 2, caret 9, 44pt tall); half: the act alone, left-aligned, or
the note where the tile has no act (the Journal half, whose whole
card opens the journal through `push(.journal)`). The
grid's rows **stretch** (`ChapelGridLayout` gives every tile in a row
the row's height, and the card fills it), so two halves always end on
the same line and share their first; two full rows stand 20 apart, a
row of halves 18 from its neighbours (`ChapelGridLayout.halfRowGap`), and
a pair of halves 12 apart; 10 every way while arranged. The card is one door (`onTap` — a tap
and a hold as two gestures rather than a Button, so a hold that
arranges the page never also opens the tile on release) except where
the body has doors of its own — the Today rows and cells, the Reading
tile's face and spines, Today in the Church's rows, the Library's doors, the
chant's play disc and name, the Prayers tile's order, PRAY and hours at
full width — where only the foot's act, if any, is a control
(`onAct`). A card that is one door keeps its title's heading trait,
so VoiceOver's rotor still walks the page section by section; the
consecration reads "Consecration to Mary, day 14 of 33, Humble
Subjection. Continue." The Library's half ends on SEE MORE, a door to Explore,
where the three guides it leaves out stand. The page before this drew one anatomy for every tile (the
"Chapel Tiles" handoff): a kicker with a glyph on the page above a
hairline shell with no fill, and the rule "no filled card surfaces on
the page"; any tile sat well beside any other, and none could be told
apart at a glance. The redesign deliberately replaces that anatomy and
that rule. Filled surfaces are allowed on the Chapel in exactly these
places: each tile's own card, on the ground its `ChapelSurface` names;
the folded rows, the lifted row and the landing slot of arrange mode;
the hidden-sections tray and its chips; and the chant's play disc. The
page itself — the day strip, the focus block, the foot — stands on the
bare page gradient, and kickers above the card must not come back. Only the rule's card wears a halo; the chant keeps
the Chant Library's own disc (`ChantPlayDisc`, dark with a gold rim)
rather than the board's gold one, since the page's one filled gold act
is the focus block's, as the Prayers tile's PRAY is outlined. Halves
lead with a figure or a headline, left-aligned — but the streak's,
centred under its ember as drawn. The foot of the page is ARRANGE THIS
PAGE in an outlined capsule — the 2×2 arrange mark, not the board's
faders, which are Settings' door — over "Or press and hold anywhere."
and the imprint, which the board leaves off and the page keeps. The
default order is Today, Streak, Consecration, Prayers, Reading,
Journal, Chant, Library, Today in the Church: the live sections lead,
the Library's doors follow, and Today in the Church stands last, since
Home's Today's Prayer carries the same two rows. Only a fresh page takes
it; a stored layout keeps its own, and a layout saved before Today in the
Church existed seats it beside the Library, after it. **The
consecration stands once:** while the Consecration tile is on the page,
the Today tile leaves out the consecration's row (`MyChapelView.
todayTileActs`, `ChapelPlacement.isOnPage`), since the tile's CONTINUE
is the same door; put the tile away and the row comes back. The focus
block still reads the whole rule, so it never says all is prayed while
the day's consecration is not. The day strip wraps a long feast to a second
line rather than cutting it mid-word.

**The Chapel's words** (the plain-language rulings, Oct 2026): what
the code calls the rule the reader sees as **daily prayers** ("Daily
Prayers" in the editor and Settings, whose lead says once that the
saints called it a rule of prayer); a finished act is **PRAYED**, never
OFFERED ("3 of 5 prayed", "Prayed today"; "offer" stays only where it
means offering to God, as in the Morning Offering); the streak's figure
is "N days in a row", "1 day so far", or "Pray today to begin", and a
milestone leads with its number ("9 days · a novena",
`StreakMilestone.title`; the completion card sets `name`, "9 days",
over a blessing that says what the Church calls it). The forms are
named as everywhere else — the Audio Rosary, the Seven Sorrows of
Mary, Consecration to Mary, Queen of Heaven (Regina Cæli) in
Eastertide — and the focus block's gold act names the prayer without
repeating the title over it (the three forms' act is PRAY THE ROSARY
or CONTINUE THE ROSARY, the consecration's GO TO DAY 14), so every act
fits its button on one line at `.xLarge`. Words another area owns are
read from it, never written again here: the hours' names
(`CanonicalHour.plainName`), the rank (`rankLabel`), the vestment
(`MissalVestment.plainName`) and the day (`TodayInChurch`) are the
liturgy's; when each of the book's three orders is said
(`PrayerOrder.occasion`), the season's song to Mary
(`MarianAntiphon.name`) and the Angelus's Eastertide name
(`PrayerOrder.title(on:)`, which the Pray tray and the rule read
through `PrayerShortcut.angelusTitle`) are the Prayers page's; a
chant's setting mid-line (`Chant.settingMidLine`) is the library's. The journal's things
are reflections, never entries; a new one's title starts empty under
"Title (optional)", and one with no title reads "Reflection". The
words "Arrange" and "Rearrange" stay.

**The rule's vocabulary** (`PrayerShortcut.isRuleEligible`): the
Rosary, the Scriptural Rosary, the Audio Rosary and the Seven
Sorrows of Mary can be chosen, and the Prayer Book's three orders of the day — Morning Prayers,
the Angelus, Night Prayers — which the pray-along screen marks offered
at their Amen (`PrayerBookStore.wasOffered`), so the Chapel can ask
about them honestly. The Audio Rosary is still recorded under its old
name, "The Rosary Aloud" (`ScripturalRosaryViewModel.aloudDevotionName`),
since the Prayer Record holds days prayed under it and the rule matches
by it. "A
Meditation" was briefly eligible, marked by hand, and is not: browsing
the picker is a doorway to the Rosary, not a devotion beside it. **The Mass and the Office are
off the rule** until the app can keep a day's schedule for them — a
rule may only carry what the Chapel can ask about honestly; a stored
rule that names them keeps them on disk and passes over them on read.
**The Consecration is not chosen but never absent**: while a
preparation is under way `MyChapelView.resolvedActs` inserts it second,
under the rule's first act (the Rosary by default), and it leaves when the preparation is done. Two of
the handoff's recommendations are deliberately not built: hiding the
Consecration tile while the act is on the rule would mean its road was
never seen, and merging Today in the Church into Library at half width is a
different page from the one drawn.

The rule's *membership* is edited in `RuleEditorSheet` (Settings →
Devotion → Daily Prayers, and the EDIT on the Today tile's title line);
`PrayButtonEditorSheet` (quick tap + hold menu) still opens from the
Pray tray's "Edit this menu" row. The one-motion acts remain
`PrayerShortcut`. Prayer Record's standing doors are the flame tile, the
Library tile's YOUR PAGES and Settings → Devotion (Explore's search also
finds it). The old Me page
(`MeView`, `MeWidgets`, `MePageEditorSheet`) and `Components/MenuView.swift`
were retired in `9be67c6`, with the Me-only API they kept alive
(`isRuleChecked`/`setRuleChecked`). What outlived them is live:
`Views/Me/` holds the rule editor (`MeCustomizeSheet.swift`, still named
for the page), `PrayButtonEditorSheet` and `PrayShortcutTray`, and
`MeWidget` is kept only for the Chapel's one-time migration. The old
page's reference is git (`ed21006^`); research behind the original design: "The
Oratory Brief" artifact.

### Settings & About Screens

Split in two, each behind its own glyph in the home masthead, so the
informational pages are never the settings page's attic:

**`AccountView`** (`AppRoute.settings`, the home masthead's **ph-faders**) — the
app-wide toggles and choices (the readers keep their own — the Missal's
and the Office's Aa sheets, the reading goal on a book's page), set in
the Chapel's own voice: a Cinzel plate
("Settings / Choose how the app looks, sounds and reminds you."), then
outlined sections with
glyph-led kickers (`AccountSection` — no filled card surfaces, same as
the page they serve):

- **Appearance** — theme (re-themes live). An **App Icon** section (the
  primary, the painting, and four alternates: Marian Blue, Midnight,
  Sorrowful, Vellum) is built but switched off
  (`AppIconPickerRows.isEnabled = false`), and `appApp` puts any
  alternate back to the primary at launch until it returns.
- **Prayer Experience** — text size (a new install starts it from the
  phone's own text size, `UserSettings.startTextSizeFromPhone`, as the introduction opens; an
  install read in before keeps its own), prayer language (English by
  default; the app's first face is the one most users read), and the
  narration voice (`NarrationVoiceRow`, the server's list; the same
  choice stands in the player's playback sheet): how every page that
  prays looks and who reads it
- **The Rosary** — two rows, since every Rosary is said aloud and the
  beads always hang (the Audio and Counting pills went with the One
  Rosary switch, Nov 2026). **Opening and Closing Prayers**, Skip | Show
  (`OpeningPrayersChoice`, `userSettings.showsOpeningPrayers`, Show by
  default, a pill over a line saying what the chosen one does,
  `RosaryChoiceSettingsRow`): whether a set read as text begins and ends
  on the pendant; said aloud, the voice says them whatever is chosen.
  Then **After the Rosary**, one row ("None chosen", or the chosen
  names) opening the prayers said after the closing prayer (For the
  Pope's intentions, Memorare, Saint Michael), never in the chaplet
- **Prayers Tab** — the Prayer Book's one choice, its **Audio**,
  Silent | Audio, the pray-along switch's own words, in the same row and
  pill (`PrayerBookAudio`), which sets `PrayerBookStore.praysAloud`. It is kept apart from the
  Rosary's Audio on purpose: the Rosary's choice decides whether the
  voice leads every prayer or reads the meditation alone, the book's
  whether it speaks at all. Until the reader chooses, the pill shows
  Silent, as the book is. Drawing the row chooses nothing; a tap on
  either segment does, the lit one too
- **Devotion** — Daily Prayers (→ `RuleEditorSheet`; hidden while the
  Chapel is archived), Prayer Record, Journal,
  Daily Mysteries (Traditional | Modern → `MysteryScheduleSheet`, the row
  under Daily Prayers), Daily Reminders (toggle, time, sound), The Angelus Bell, What Brings
  You to the Rosary (decides the reminder copy pool)
- **Offline** — download every meditation set and audio file

**`AboutView`** (`AppRoute.about`, the home masthead's **ph-info**) — the app's
colophon: the wordmark as masthead, then About Lumen Viae, Sources &
Credits (`SourcesCreditsSheet`: every painting in the order the Rosary
prays them, then the texts, recordings and type, each with its maker,
edition and licence, read from `Data/SourcesAndCredits.swift`, which
`Tools/ContentSourcing/build_credits.py` GENERATES from `sources.py` —
edit the record there and rerun, never the Swift), Privacy
Policy, Help & Support, Send Feedback, and the footer (version, "For
the greater glory of God", the Ad Majorem Dei Gloriam in English). **App Introduction** — which re-runs onboarding —
stands above Privacy Policy behind `#if DEBUG`: it is for development,
since a reader has seen the introduction and needs no door back to it.
It runs in a **`fullScreenCover`**, never a sheet; onboarding is the
app's first face, and a sheet's inset top, rounded rim and drag-away
made the re-run a panel over the settings instead of the screen a new
reader meets. The sheets
it presents still live in AccountView.swift (the feedback form in FeedbackView.swift) alongside the shared row
components (`ActionRow`, `ToggleRow`, `AccountFooter`…).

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
│   ├── RosaryForm            # + RosaryChoice, RosaryInfoRow — one Rosary in three forms
│   ├── SpokenRosary, RosaryAudioManifest, NarrationVoice  # the Rosary said aloud
│   ├── GuidedRosary          # RosaryPart, RosaryMap, the 75-step first Rosary
│   ├── LibraryReading        # ReadingShelf, KeptFeast — short readings
│   ├── MissalProper, OfficeModels
│   ├── Consecration{Day,Phase,Prayer,Reading}
│   ├── ConsecrationProgress                               (SwiftData)
│   ├── TrueDevotionBook
│   ├── TrueDevotionReadingProgress                        (SwiftData)
│   ├── LibraryBook           # + catalog entry, parsing rules, LibriVox models
│   ├── BookReadingProgress                                (SwiftData)
│   ├── PrayerShortcut                       # + MeWidget (read only by the Chapel's migration)
│   ├── PrayerBook            # BookPrayer, chapters, orders of prayer, seasons
│   ├── PrayerBookSearch, PrayerBookSchedule  # its search (names folded once) and its hours and seasons
│   ├── PrayerDay             # The prayer day, turning at four: what counts as today for everything prayed
│   ├── Chant                 # Chant, ChantScorePart, ChantGroup, ChantCatalog, and ChantCatalogIndex:
│   │                         # the catalog's lookups (by id, prayer, work, kind, length, season) built once
│   ├── ChantScoreDrawing     # A score's drawing, read from .lvscore; SVG path data
│   ├── ChantPlayback         # ChantPlayer's pure values: a set unrolled, the line clock, turns, errors
│   ├── ChantPracticeWords    # The words a chant is practised from, plain or cut to first letters
│   ├── LibraryDocuments      # The server's Prayer Book and chant library documents, as decoded
│   ├── SearchText            # The one fold (case, accents, æ and œ, coeli as caeli) every search reads by:
│   │                         # the Prayer Book's, ChantCatalog's, ChantSearch's, AppSearch's and the Chapel's incipits
│   └── StreakMilestone, MarianFeastDay, BilingualConsecrationPrayer
├── ViewModels/               # @Observable
│   ├── HomeViewModel, MeditationSelectionViewModel, MeditationSetDetailViewModel
│   ├── PrayerSessionViewModel, ScripturalRosaryViewModel, ConsecrationViewModel
│   ├── MissalViewModel, OfficeViewModel
│   └── TrueDevotionReaderViewModel
├── Views/
│   ├── Home/ Prayer/ Journal/ Progress/ Account/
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
│   ├── Meditation/           # SelectMeditationView (the mysteries' page), MeditationSetDetailView,
│   │                         # RosaryConfirmPage (the Rosary's own page:
│   │                         # YOUR ROSARY TODAY, its rows), BeadSwitch,
│   │                         # BeginnerRosaryView (the beginner's path)
│   ├── Consecration/         # 33-day preparation (own NavigationStack)
│   ├── TrueDevotionView      # True Devotion's title page (at the Views/ root)
│   ├── TrueDevotion/         # Its contents page and chapter reader
│   ├── Library/              # Spiritual Reading shelf, book page, chapter
│   │                         # reader, contents sheet, transport
│   ├── PrayerBook/           # The Prayer Book: Prayers (the tab's page,
│   │                         # + PrayersComponents, PrayerBookPaintings),
│   │                         # PrayerSet (the topic or order a prayer
│   │                         # was opened from), chapter, order page,
│   │                         # pray-along, learn by heart
│   ├── Resources/            # How to Pray (+ RosaryLessonView, GuidedRosaryView),
│   │                         # Marian Library, In Scripture, Carlo Acutis,
│   │                         # LibraryReadingView, the Missal and the Office
│   │                         # (+ LiturgicalMonthGrid, the month grid both
│   │                         # calendars draw)
│   ├── Onboarding/           # 7-slide first run + RosaryMethodsView
│   ├── WhatsNew/ FirstUseTour/ # the two first looks, once each
│   └── Launch/
├── Components/               # CustomTabBar, HeaderView, MysteryCard, QuoteSection,
│                             # MeditationSetTile (+Row), StreakWidget,
│                             # TodaysPrayerSection + TodayInChurch, SetArtworkView,
│                             # BookCover, QuotedPassageText, PrayerPainting(Stage)
│                             # (the player's ground), OneRosaryViews (the
│                             # simple Rosary's player), RosaryStrandView,
│                             # BeadStatusRow (the reader's), RosaryDiagram,
│                             # PendantCrossView, OrdoMasthead, ThumbnailImage
│                             # (a painting drawn small from a copy made off the
│                             # main actor: the Prayers and Chant pages' paintings)
├── DesignSystem/             # Theme, Typography, AppIcon, Motion,
│                             # CallToAction (GoldCTAButton, QuietGoldButton,
│                             # PrayFootScrim + PrayFootGround, the Prayer
│                             # Book's, GoldBackButton, the pushed page's Back),
│                             # SheetChrome, FocalFill,
│                             # FixedColors (the colours a thing wears),
│                             # SacredComponents (OrnamentDivider, DropCapText…),
│                             # ReadingText (ReadingTypography, ReadingText, PrayerText)
├── Data/                     # Bundled content, not code-adjacent constants
│   ├── ConsecrationData, BilingualConsecrationPrayers, BilingualPrayer
│   ├── MysteryData, TrueDevotionData/Prayers
│   ├── BundledMeditationSets  # + the five bundled sets (JoyfulGospel…, SorrowfulEmmerich…,
│   │                          #   GloriousGospel…, Luminous…, SevenSorrowsLiguori…MeditationData)
│   ├── JournalPrompts         # Three starter questions per set of mysteries, for the empty journal
│   ├── SourcesAndCredits      # GENERATED by Tools/ContentSourcing/build_credits.py
│   ├── ScripturalRosaryData  # GENERATED by Tools/ScripturalRosary — 249 Douay verses
│   ├── LibraryCatalog        # Spiritual Reading shelf: sources + cutting rules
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
│   ├── LibraryContent        # The Prayer Book's and the chant library's documents: seed, kept copy, sync
│   ├── SpokenRosaryPlayer    # The whole Rosary said aloud, above AudioService
│   ├── RosaryAudioPack       # The spoken Rosary's recordings, fetched and kept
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
│   ├── UserSettings          # Preferences + daily reminder scheduling
│   └── MockDataService       # Preview/fallback fixtures only
└── Resources/                # Fonts, TrueDevotionBook.json (GENERATED by
                              # Tools/TrueDevotion), the reminder sounds (candle
                              # chime, altar bell) and the Angelus peal,
                              # chant_silence.m4a, and Library/ (the server's
                              # prayer_book.json and chant_library.json, as the
                              # app's starting copy: Tools/dev library-seed)
```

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

## Feature Status

### Built

- **Core prayer flow** — day-based mysteries, the mysteries' page (the
  Rosary's other two forms over the meditation sets: gallery or list, a
  filter tray of API labels, pinned sets on top), the Rosary's own page
  before prayer, one player for every form, completion screen, and a
  resume card for an unfinished Rosary.

  **The simple Rosary** (Abraham, Nov 2026: "Yes, only Rosary"). It was
  the One Rosary beta behind a switch in Settings; the switch and the
  Rosary it replaced (a strand to swipe or a decade at a time, chosen by
  two pills called Audio and Counting, with `prayAloud` and `prayOnBeads`
  behind them) are gone, and nothing in the app chooses between ways of
  praying any more. Its pure rules are `Models/SimpleRosary.swift`
  (`SimpleRosary`, `TimedLine`, `RosaryStop`) and the rail's
  `Models/OneRosary.swift`; what the player draws is
  `Components/OneRosaryViews.swift`. Both players draw it the same way:
  `MysteryPrayerView` for a meditation set, `ScripturalRosaryPrayerView`
  for the Scriptural Rosary and the Audio Rosary.

  **Every prayer is said aloud from the moment PRAY is pressed**
  (`SimpleRosary.praysAloud`), the voice moving the hand along the beads:
  the opening prayers, each mystery's announcement and meditation, the
  Our Father, the Hail Marys, the Glory Be, the closing prayers. The one
  exception is a meditation set with no recording, which opens as text to
  read (`SimpleRosary.opensAsText`, the reader below); the beads are then
  moved by Back and Next.

  - **The foot** is one row the same from the first Sign of the Cross to
    the AMEN (`OneRosaryFooter`): Back, the voice's play and pause on an
    outlined disc between them (`OneRosaryPlayDisc`; on a meditation heard
    to its end it offers to hear it again), and Next, Back and Next
    sharing one width (`wayWidth`) so the play stands at the centre. Back
    and Next move a whole prayer, or a bead. On the last step AMEN, the
    screen's one filled gold act, takes Next's place. Said aloud to its
    last Amen, the Rosary finishes by itself a breath later (Abraham, 17
    Nov 2026: "you shouldn't need to click the amen button it should just
    finish"); a Rosary read as text, or stepped to its end by hand, is
    finished by a tap on AMEN.
  - **The pill at the top** (`RosaryStopsPill`) names the part of the
    Rosary the hand is in, and opens `RosaryStopsSheet`, which goes to any
    part: the opening prayers, a mystery (with its meditation, named with
    the meditation's title where it differs), the closing prayers
    (`RosaryStop`, seven mysteries in the chaplet). Each mystery's row
    hangs a 44-point square of its painting (`Constants.mysteryImageURL`,
    cut to its upper middle) beside its name alone; the opening and
    closing prayers and a novena day's meditation have no picture, their
    names aligned with the rest (Abraham's pick, 17 Nov 2026: "maybe
    instead we have like a preview of the image and we don't need ... the
    little subtitle"). Beside the pill, the speaker
    (`SimpleRosaryMuteButton`): muted, the voice is silent and the Rosary
    goes on at the recording's own pace, every recording still playing
    under the mute (`SpokenRosaryPlayer.setMuted`), so the hand and the lit
    words keep time.
  - **The words** of the prayer being said stand in one column at one
    size (`SimpleRosaryWords`, 15 to 22 points by the reader's Aa,
    `SimpleRosary.wordsSize`): a long prayer and a short one are set alike,
    the Creed scrolling where it must. Where the recording is timed, the
    line being said is lit (`SimpleRosary.highlightedLine`), from the
    server's real `lines` (`TimedLine`: a narration's from
    `POST /api/v2/meditations/audio`, a prayer's from `/api/rosary/audio`
    once served); a recording with no lines is never lit, since its pace
    is never guessed. A lit line is kept near the top of the column
    (`litLineAnchor`). A timed line can run 39 seconds and several lines
    of text: it wraps and scrolls with the column, and is lit whole.
  - **The rail** (`OneRosaryRailView`, built from `OneRosaryRail`) is the
    whole Rosary as one string at the right edge: the cross at its foot,
    the pendant, the medal, the decades, the medal again. Prayed beads run
    below the hand, beads to come above, the place under the hand at the
    window's middle in a plain halo. The beads near the hand take a tap
    (`RosaryStrand.canTap`): any bead behind, and ahead only as far as the
    next Our Father, so a tap never passes over a meditation unheard.
    Nothing needs a tap; the voice and Next do it all. The first time a
    bead can be tapped, a one-time line under the prayer says so
    (`OneRosaryTapHint`). There is no swipe anywhere on the player.
  - **Show words and beads** (`userSettings.rosaryShowsWordsAndBeads`, on
    by default) is a switch in the player's Aa sheet: off, the prayer's
    words and the rail stand down, and the pill and the mystery's name
    stay, for someone who prays with the voice and the painting alone.
    The same switch stands on a set's own page. Muting the voice turns
    the words and beads back on, since the Rosary cannot be followed
    without one or the other; turning them off never mutes.
  - **A switch row carries no icon** (Abraham, 17 Nov 2026: "on case
    case bases but gearing torwards no"): Show Words and Beads, Follow
    the narration and the After the Rosary switches stand bare
    (`ToggleRow.icon` is optional). Settings' own rows keep theirs, since
    every Settings row has one; navigation rows and buttons keep theirs.
  - **On a mystery's Our Father**, READ THE MEDITATION (`OneRosaryReadLink`,
    with the meditation's title) opens it as text in `MeditationReaderView`
    over the player, the voice going on beneath. The reader follows the
    voice by its real timed lines alone, the paragraph holding the line
    being said kept in view (`SimpleRosary.paragraph(of:in:)`, matching its
    first words); untimed, it stays where the reader leaves it. A set read
    as text opens on that same reader as the Rosary itself.
  - **Speeds.** The prayers are said at one of six steps, 0.8× to 1.3×
    (`PlaybackSpeedChoice`, "Prayer Speed", in the playback sheet and the
    Voice & speed sheet), and **a meditation is always read at 1×**: the
    spoken Rosary borrows 1× for its meditation segments
    (`SpokenRosaryPlayer.playsAtNaturalPace`, `setPace(for:)`) and gives
    the prayers' speed back after, and a set's own narration claim borrows
    1× too. Both sheets say so beneath the speeds ("Meditations are always
    read at 1×.").
  - **The opening and closing prayers** are said by the voice. A set read
    as text begins and ends on the pendant unless Settings → The Rosary
    skips them (`userSettings.showsOpeningPrayers`, `SilentPendant`): the
    spoken script's own opening and closing segments
    (`SpokenRosaryScript.build`), a prayer a step, the pendant drawn where
    the painting stands.
  - **The Seven Sorrows** pray on the same player: seven sorrows on the
    pill and the rail, seven Hail Marys to a sorrow, a Glory Be with no
    Fatima Prayer (`RosaryStrand.saysFatimaPrayer`).

  **The beginner's path.** Someone who said in onboarding that they came
  to learn the Rosary (the learning intention) begins, from Home's
  card or the Pray button's Today's Rosary, on St. Alphonsus Liguori's meditations for the day's mysteries
  with the helps on (`BeginnerRosaryView`, `SimpleRosary.beginnerSet`):
  one plain line on each step saying what to pray and which bead the hand
  is on (`RosaryHelps`, from the Guided Rosary's steps, never a toggle;
  the chaplet has none). The set's own page says so over PRAY
  (`RosaryConfirmPrompt`), with a plain way to say no, which opens the
  day's mysteries' page and is remembered
  (`userSettings.declinedBeginnerRosary`,
  `SimpleRosary.offersBeginnerPath`): the path is not offered again.
  Abraham, 5 Nov 2026: "the default for new is st alphonsus meditations
  with the helps".

  **The Rosary's own page has rows, not choices.** Every form is confirmed
  on one page (`RosaryConfirmPage`): the painting dissolving into the
  page, the name, then YOUR ROSARY TODAY as ruled rows — Mysteries (not
  for a set, which belongs to its mysteries; "Joyful · today", to a sheet
  of the five sets and the chaplet, where a tap chooses and closes) and
  Voice & speed ("Male · 1×", to a sheet holding the voice, the prayers'
  speed and, but for the chaplet, the prayers after the Rosary). The
  Audio Rosary's audio is a plain row, "Every prayer aloud · pause
  anytime". The Audio and Counting pills that stood on this page went
  with the switch.

  **A set's page is for choosing how to pray it** (Abraham, 17 Nov 2026:
  "the main part of this page is ... to choose the settings and before
  you pray"; design's option B). Under the name stands one italic line,
  the book its meditations are from ("From …"), or, for a set with no
  source, the opening sentence of its description when it is short
  enough to stand there (`MeditationSetDetailViewModel.subtitle(from:)` —
  its own splitter, since the system's sentence tokenizer ends sentences
  at "St." and "Fulton J."). Then one card of settings
  (`SetSettingsCard`): Voice and speed, Show words and beads (the
  player's switch), and Save for offline as a switch ("Saving, 40
  percent" while it saves, the "Some of it didn't download" line and Try
  again under it on a failure; off removes the copy). The list of the
  set's mysteries, its About and the painting credit left the page (the
  credit stands on Sources); "Read the first meditation" is a quiet link
  under PRAY (`RosaryConfirmFootLink`) that opens it in a sheet. No "Pray
  with · Audio" row: the page decides nothing about audio. The page's pin went with the design: sets are
  pinned on the shelf's tiles and rows. PRAY's foot turns solid faster
  than `PrayFootScrim`, the long scrim these pages once stood on, which
  now stands only in the Prayer Book's `PrayFootGround`: the ledger
  scrolls under this foot, and at that scrim's pace its lines read
  through beneath the button.

  Resume keeps `(mysteryIndex, beadIndex)` (`InProgressPrayer.beadIndex`,
  optional for older snapshots) and the spoken script's step, once the
  hand has moved; opened and backed out of, the Rosary pins nothing. The
  painting, its frost and its scrim are `PrayerPaintingStage`, shared by
  both players.
- **Audio** — narration for meditations, and chant from the Chant
  Library (below).

  **Narration comes in voices.** Each meditation carries `narrations`
  (`[Narration]`: a voice slug and a presigned URL, the server's default
  first) beside the legacy `audio_url`, which is the default voice's
  URL. The voices themselves come from `GET /api/voices`
  (`NarrationVoiceCatalog`, refreshed on foreground and kept in
  UserDefaults, with the built-in pair as the first-launch list), and
  the choice is `UserSettings.narrationVoiceSlug`, resolved through the
  catalog: a retired voice with a successor moves to it when the settings
  load (`NarrationVoice.successors`, the original male voice to the
  `frederick` slug, still shown by its server name, Male),
  and only a withdrawn voice with none falls back to the default. The player
  reads the chosen voice at every load (`PrayerSessionViewModel.
  audioSource`), plays the meditation's default when it lacks the
  chosen one, refreshes links with `?voice=`, and reloads the mystery
  under the hand when the choice changes mid-Rosary. Offline files are
  `meditation_<id>_<voice>.mp3`; the library download saves one voice
  (the chosen one) per meditation, and a copy in another voice is
  played before silence when no link will.

  **Who holds the player is a claim** (`Services/AudioClaim.swift`).
  Every flow sounds through the one `AudioService`, and each used to
  decide for itself whether the player was still its own — from the file
  it loaded, the load generation it loaded under, and whether it held the
  Lock Screen arrows — and was never told when it had been displaced. A
  flow now asks `AudioService.claim(_:rate:ifIdle:onRevoked:)` for the
  player. One claim holds it at a time: a new claim, or an older flow's
  `loadAudio` or `setTrackNavigation`, ends the one before with notice
  (`onRevoked`), and a claim takes off the arrows an older flow left,
  which is how that flow learns it has lost the player
  (`isTrackNavigationOwner`). The flow loads, plays, seeks and reads
  through its claim, and once the item in the player is not the one it
  loaded (`holdsItem`) every act is a no-op and every readout is at rest,
  so no surface narrates or drives someone else's audio; two claims that
  load the same recording are two loads, the second from its top. A load
  whose claim ends while the recording is still arriving drops it rather
  than leave it in the player for nobody. A speed the claim borrowed
  (`AudioRatePolicy.borrowed`) comes back however the claim ends, unless
  another flow has borrowed one since. `ifIdle` declines while the
  player is in use (`AudioService.isInUse`): something playing, or a
  recording a phone call has stopped, which the player takes up again
  when the call ends. A recording paused by hand, still loading, or heard
  to its end counts as idle. Counted as idle through a call, a chant the
  library was singing was taken by a consecration day opened meanwhile,
  and never came back. The end of an item, or its failure, is
  told to the claim whose load put it in the player (`onFinish`,
  `onFail`), and only while that claim still holds it — told to whoever
  held the arrows, a chant's end once reached a flow that had taken them
  without loading anything. `release()` stops the claim's own item, or
  puts away the empty player its own `unload` left between steps, and
  gives the audio session back; a claim already ended releases nothing.
  Kept for the item alone, every consecration day whose chant was heard
  ended on a reading with the Veni Creator still on the Lock Screen over
  nothing, and the session held. The Chant Library, the consecration
  day and a meditation set's narration hold claims. The spoken Rosary,
  the reading shelf and the Prayer Book still use the older surface —
  owner tokens for the arrows (`setTrackNavigation(owner:)`),
  `setPlaybackRate(_:remember:borrower:)`, `currentURL` and
  `loadGeneration` — which keeps working beside claims until each moves.
  `appTests/AudioClaimTests.swift` covers how claims are given, ended
  and released, and the seam with the older surface, on a service of its
  own that keeps off the Lock Screen and the audio session
  (`AudioService(integratesWithSystem: false, defaults:)`) — though
  `play()` on it would still activate the session, so a test loads and
  plays only where it needs the wish to play (a chant stopped by a call),
  stopping in the same turn of the main actor, so nothing is heard.

  **Every recording is on the Lock Screen** (Oct 2026): a title, a
  second line, a picture and a moving scrubber, and play, pause and
  the arrows doing what the screen's own controls do. Every flow keeps
  a transport above the player's and hands it to the Lock Screen
  (`onTransport`, on its claim or its arrows; a claim's answers even
  before it has arrows), so a pause taken there, or headphones pulled
  out, holds what the flow would have done next: the Rosary's next
  mystery coming on by itself, the pray-along's next prayer after its
  breath (play then goes on to it), a set of chants' silence, the
  shelf's place written. The arrows stand where a flow steps tracks and
  the ten-second skips where it has nowhere to step (a prayer opened
  alone), and a set's silence cannot be scrubbed. A flow that names no painting,
  or one the catalog lacks, gets `AudioService.fallbackArtworkAsset`;
  a chant hangs its library painting, a prayer its pray-along painting,
  a consecration day its period's. A set's silence is named for the
  chant it leads to ("Next, after a pause"), never "Silence", and its
  scrubber shows the whole silence at the clock's pace
  (`NowPlayingTimeline`), not the five seconds looping under it. The
  entry is cleared when the flow ends. What would be published, and
  which controls stand, can be read off a service that keeps off the
  system (`nowPlayingInfo`, `remoteCommandAvailability`,
  `handleRemoteCommand`), which `appTests/LockScreenPlayerTests.swift`
  does. The Angelus bell and the reminder sounds are sound effects and
  stay off the Lock Screen.

  **The prayers' speed is six steps** (`PlaybackSpeedChoice`, "Prayer
  Speed", in the playback sheet and the Voice & speed sheet): 0.8×, 0.9×,
  1×, 1.1×, 1.2× and 1.3× as capsules, the chosen one lit
  (`PlaybackSpeedChoice.isChosen`, which lights the nearest step for a
  speed stored between them). A tap sets the app's own speed
  (`AudioService.appRate`, `setAppRate`), never a speed a chant or a book
  borrowed, and the Voice & speed row on the Rosary's own page names the
  same speed. A meditation is always read at 1×, whatever is chosen, and
  both sheets say so beneath the steps (see The simple Rosary). A slider
  of 0.7× to 1.7× in twentieths stood here until the simple Rosary
  (Nov 2026).
  `AudioService.resolvedRate` brings any speed into range and
  onto the twentieths wherever one is read or set — it used to turn
  anything off the preset list into 1× — and the remembered speed keeps
  to 0.7×–1.7×, while a speed borrowed with `remember: false` (a book on
  the Spiritual Reading shelf) may still reach the shelf's 2×. The Lock
  Screen and CarPlay, which draw their speed control from a list, and
  the shelf keep the presets (`supportedRates`); 2× chosen on the Lock
  Screen during a Rosary plays at 1.7×; chosen there while a book or a
  chant plays at a speed of its own, it is that flow's loan, never the
  app's — taken as the app's, a LibriVox reading set the Rosary's pace,
  and a book asked for at 2× played at 1.7×. The spoken Rosary's breaths
  between prayers are wall-clock pauses and do not follow the speed:
  a Hail Mary runs about 21 seconds at 0.7× and 8.6 at 1.7×, each with
  its 0.9-second breath, which is a twentieth of the prayer at the one
  end and a tenth at the other.
- **Persistence** — SwiftData holds prayer sessions, journal entries,
  consecration progress, and reading progress (True Devotion's and the
  shelf's) — the five `@Model`s registered in `appApp`; UserDefaults holds
  settings, favorites, the resume snapshot and small per-page marks
  (lessons opened, St. Carlo's candle).
- **Progress** — streaks, history, and milestones, reached from the
  Chapel's Prayer Streak and Library tiles, Settings → Devotion, and
  Explore's search, and pushed with the gold Back over the tab it was
  opened from. Under the streak, MILESTONES AHEAD lists the next five of
  `StreakMilestone.all` (`StreakMilestone.ahead(of:)`) — each its sign,
  its days and the Church's name for them, and its blessing — the
  nearest marked NEXT: what is to come, never what was missed; past the
  last milestone the section stands down.
- **Journal** — entries after a Rosary or consecration day, written
  freely from the Journal page, or kept from a book as a note; searchable,
  editable, and entirely on device. It has no place in the bar (Prayers
  took it): its main door is the completion screen — THE ROSARY IS
  OFFERED over Amen (THE SEVEN SORROWS ARE OFFERED for the chaplet;
  its streak chip reads "12 DAYS IN A ROW" or "1 DAY SO FAR" beside
  "12 ROSARIES PRAYED") —
  which asks "What stayed with you in this prayer?" over WRITE A
  REFLECTION, an outlined gold pill, and NOT NOW; once a reflection is
  kept (an entry written since the screen came up, so one opened and
  cancelled does not count) NOT NOW reads RETURN HOME, and both go home
  whatever tab the prayer began on. The screen scrolls only when it must,
  on a small phone at the largest text size on a milestone day. The page
  itself is pushed (`AppRoute.journal`, with the gold Back) from the
  Chapel's Journal tile and the Library tile's YOUR PAGES, and from
  Explore's search, which finds it by name and does not list it in Learn
  More, as Progress does. The page and every door to it say **Journal**
  and wear `ph-book-open` (the Chapel's tile included); the things written in it stay reflections.
- **33-day Consecration** — feast-day selection, per-day scripture and reading,
  bilingual prayers, journal prompts, and a completion rite. The tab's day page
  (`ConsecrationDayOverviewView`) is a column of gold-hairline cards. **Your
  journey** is one of them: the road of the five periods across the top,
  each segment as long as its days (the day of consecration given the
  width of three) with the days kept filled in gold and today's period
  marked beneath, then one period at a time — its name, its title, "Days
  13–19 · 3 of 7 prayed", and its days seven to a row. It opens on the
  period of the day being read; the others are a tap away on the road or
  the arrows beside the name. It replaced five stacked rows on the bare
  page, which crowded it. **The book behind this consecration** is Montfort's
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

  **The introduction** (`ConsecrationOnboardingView`, the "Consecration
  intro" handoff for pages 2, 3 and 5) is five pages under one bar: a
  44pt round Back, five capsules (the page you are on drawn long), Skip
  until the chooser. The tab bar steps aside while the introduction is
  walked and stands on the page the tab opens on — the welcome for a
  first visit, the chooser for a returning reader — since the welcome
  has no Back and a reader who only looked in must still be able to
  leave. Page 2 (THE DEVOTION) is the Annunciation from the top of the
  glass, the bar in cream over it, and three numbered lines beneath;
  page 3 (EACH DAY) previews Day 1 from the bundled plan — its title,
  its prayers by their English names, its readings, the reflection — in
  the order the day's page sets them, with "Miss a day?" under it (it
  was page 4's). The handoff titled page 3 "About fifteen quiet minutes";
  it says "The same three steps each day" instead, because the app gives
  no estimate of time, and the second week adds a whole Rosary to every
  day. The chooser (`ConsecrationDateSelectionView`, Abraham's pick,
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
- **True Devotion reader** — the full bundled book with per-chapter progress.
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
- **Reminders** — daily notification at a chosen time and sound, with copy drawn
  from the pool matching the user's stated intentions.
- **Bundled meditation sets** — one per set of mysteries, compiled in
  (`Data/BundledMeditationSets.swift`: the Gospel for the Joyful and the
  Glorious in the Douay-Rheims, Emmerich's Dolorous Passion for the
  Sorrowful, Liguori's reflections on the seven dolors for the Seven
  Sorrows, and the Luminous set written for the app), on a mysteries'
  page only when nothing else can stand there (no signal and nothing
  downloaded): beside the server's they read as the same set twice
  (Abraham, 17 Nov 2026: "if so just get rid of these"). They are served
  under negative sentinel ids that `MeditationSetResolver` serves from the
  binary and `recordCompletion` never posts, and the beginner's path and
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
- **Onboarding** — seven slides, skippable, re-runnable from About in
  debug builds (`Views/Onboarding/OnboardingView.swift`). The order asks
  before it shows and gives before it asks: welcome → what brings you to
  the Rosary (someone who comes to learn it is given the beginner's path,
  above) → what the app holds for the reasons chosen → colors → language → a
  reminder with evening already chosen ("Remind Me at 8 PM"), which says
  before it is pressed that the iPhone will then ask → the Sign of the
  Cross, whose button takes the first step it names (today's Rosary, or
  How to Pray for someone learning) through `OnboardingFirstStep`. The
  slides that asked what you would hear (Meditation Only or Whole
  Rosary) and where you would count (On the Screen or On My Rosary) went
  with the One Rosary switch, Nov 2026: every Rosary is said aloud and
  the beads always hang. Every position — the strand of progress, the
  paintings, the ground under the words — is a place in
  `OnboardingStage.sequence`, never a slide's own number, and a painting
  is known by its slide. Every choice sits on one card
  (`OnboardingChoiceCard`: a radio where one choice excludes the
  others, a check for the reasons). A reminder never asked about is left
  off: a first run that skips or swipes past the reminder slide turns
  `remindersEnabled` off while notifications are still undetermined, so
  Settings never shows a reminder switched on that cannot ring. The
  paintings hang in the top of the glass and dissolve to clear, so no
  word is set across a face.

  **The pages travel and nothing else does.** The painting and the dark
  ground under the words are one layer each, standing still while the
  slides pass over them, and both are drawn from where the pages
  actually stand (`OnboardingStage.progress`, in page units, measured
  off the scroll) rather than from the slide that has settled — so the
  painting crossfades under the thumb instead of after the swipe. The
  slides sit in a paging `ScrollView`, not a `TabView`, for that
  measurement, `.viewAligned(limitBehavior: .always)` so a flick can
  never skip a question, and the paintings are masked **once**
  over the pair being crossfaded, never one mask each, or the painting
  underneath reads through the dissolve and pops as it leaves. Skip is
  the one move that is not a scroll: six slides whipping past the eye
  is no transition, so the pages are put down and taken up on the other
  side while the paintings dissolve. The ground was once drawn behind
  each slide's own words, 60pt wider than the slide so it would have no
  edge; side by side during a swipe, two of them overlapped in the
  gutter and read as a black band between the slides. One ground,
  interpolated between the slide being left and the one arriving.
  `ViewThatFits`'s scrolling last resort takes
  `.scrollBounceBehavior(.basedOnSize)`: a scroll view with nothing to
  scroll still swallows the sideways drag that turns the page, and the
  tallest slide could not be swiped off. The head
  keeps Skip's height after Skip has gone, or the strand rose as the
  last slide arrived. Slide titles are headings, and a slide a button
  turns to takes VoiceOver to its title (`focusRequest`); a turn made by
  the hand leaves VoiceOver where it is. The slides' staggered entrance
  drops its rise under Reduce Motion and keeps the fade.

  The copy
  is plain on purpose: say what a thing is before anything beautiful
  about it — the consecration as "a 33-day preparation to give yourself
  to Jesus through Mary", the mysteries as "scenes from the lives of
  Jesus and Mary" — a Church word only where it is explained, a book's
  own name in full (*True Devotion to Mary*), Scripture from the
  Douay-Rheims with its
  numbering, and noon is the only reminder hour that claims the Angelus.
  Intention wording lives in `PrayerIntention.displayName`/`detail`;
  the raw values are what is stored and never change.
- **What's New and the first-use tour** — the two first looks, one for
  each kind of reader, each shown once, on the home page itself (never
  over a prayer, never while a page is pushed or a tray is up), decided
  in `ContentView.presentFirstLook`. **What's New**
  (`Views/WhatsNew/`) is for someone updating: `WhatsNewStore.
  decideAtLaunch()` runs in `appApp.init`, before the introduction can
  finish, and owes the notes only to an install that had already
  finished it and whose `whatsNew.lastVersionSeen` differs from the
  bundle's CFBundleShortVersionString — so a new install records its
  version and never sees them. The sheet is the sheet grammar: the
  version as kicker ("LUMEN VIAE 4.0") over "What's New", one ruled row
  per thing added — its own glyph and name, one plain line, a caret —
  each row a door that closes the sheet and pushes its page, and one
  gold Continue; it stands only as tall as its notes and Continue (a
  measured detent), not full height over an empty band. No counts, no
  durations, no marketing gloss. The version is marked seen the moment
  the sheet is shown. **To write the next version's notes**, add a
  `WhatsNewRelease` to `WhatsNewRelease.all` whose `version` is the new
  MARKETING_VERSION exactly ("4.1"); a version with no entry shows
  nothing (a point release included) and is still recorded as seen, and
  someone who skips a version sees only the notes of the one they
  arrive at. The 4.0 notes name what CHANGELOG.md's 4.0 section adds —
  Prayers (the Prayer Book, in the tab bar where the Journal was, its
  line saying the Journal now opens from the Chapel and after each
  Rosary, since every row is a door and the Journal is a tab, not a
  page; it turns to the Prayers tab), the Chant Library, the Rosary said aloud (with the
  speed slider; its row is "The Audio Rosary", the form's own name,
  and opens that form's own
  page on today's mysteries, `.rosaryAloud(today)`), and How to Pray
  with Your First Rosary — and not the
  Scriptural Rosary or the voices, which came in 3.0; if a named
  devotion is renamed or its route moves, change its row too. **The
  first-use tour** (`Views/FirstUseTour/`) is for a new reader: marked
  due (`firstUseTour.due`) when the introduction is first finished, and
  begun once home is reached — if the introduction's first step opened a
  prayer, or a prayer is still being fetched, it waits for the reader to
  come back; if anything pushes a page while it runs (a notification, a
  shortcut) it stands aside (`pause()`), still owed, and begins again
  from its first stop when home returns. Six coach marks over the real
  controls, one at a time: Today's Mysteries (the featured card, named
  as it names itself), the Pray
  button (a tap and a hold), the Prayers tab, the Consecration tab ("A
  33-day preparation to give yourself to Jesus through Mary. Choose the
  feast it ends on."), the Chapel tab, and
  Explore's glass. Each control reports where it
  stands with one appended modifier, `.firstUseTourStop(_:)` (HomeView,
  HeaderView, CustomTabBar); move a control and its stop follows it, and
  a stop scrolled off the glass keeps its card on the glass rather than
  sending it, and "Leave the tour", off the screen. The page is dimmed in
  the theme's deep ground with the control left in the light and ringed
  in gold, and hidden from VoiceOver while the tour runs; a small card
  beside it carries the tour's strand of beads, one or two plain
  sentences, a quiet NEXT (DONE on the last) and a quiet "Leave the
  tour"; its acts are never filled gold, because home keeps its own one.
  A tap elsewhere does nothing, so it cannot be lost by accident, and
  leaving or finishing ends it for good. The light travels from control
  to control (the step is taken in `withAnimation`: the implicit
  animation alone left the lit window jumping); under Reduce Motion one
  mark fades out and the next fades in. Chosen over a deck of cards
  before the app because tutorials read before the app is seen do not
  help people use it (NN/g, "Mobile Tutorials: Wasted Effort or
  Efficiency Boost?"), and help given on the control itself, one at a
  time, does (NN/g, "Instructional Overlays and Coach Marks"; Apple HIG,
  "Offering help").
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
  third-party outage never looks like a Lumen Viae failure. The header is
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
  behind it — never bring that back. Only the chrome's crossfade of the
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
  Officium engine — in production a private, self-hosted Fly app
  (`lumenviae-office`, via `DIVINUM_OFFICIUM_BASE_URL`; see the backend's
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
  same content-space coordinates, for the same reasons.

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

- **Scriptural Rosary** — a verse of Scripture for every Hail Mary bead:
  one of the Rosary's three forms (`Views/Scriptural/`). It was a Prayer
  Experience toggle that grew a verse band on the meditation's player;
  that put two readings on one screen. Then it became a devotion of its
  own, with doors of its own on home, in Explore and in the tray, and
  looked like a second Rosary beside the first. Now it stands where the
  Rosary is chosen.

  **Doors:** THE SCRIPTURAL ROSARY ("A Bible verse for every Hail
  Mary") under OTHER WAYS TO PRAY on every
  mysteries' page, opening its own page with those mysteries chosen;
  the `PrayerShortcut.scripturalRosary` act — Pray tray ("Joyful
  Mysteries · a verse for every bead"), quick tap, Daily Prayers, the
  Chapel's focus — which goes straight to the day's mysteries the way
  Today's Rosary does; "Pray the Scriptural Rosary" in In Scripture —
  its gold button and each passage page's row — straight to prayer in
  the set being read; How to Pray's Going Deeper tile; and typed search
  in Explore, which opens the day's mysteries' page. The home card's
  quiet line (THE SCRIPTURAL ROSARY · THE ROSARY ALOUD under PRAY WITH A
  MEDITATION) and Explore's two banners are gone: home shows one act,
  PRAY THE ROSARY, which opens the day's mysteries' page, where every
  form stands together. The card over it is TODAY'S MYSTERIES over the
  devotion's name — it once headlined the first of the five mysteries
  with its passage, which made one decade the subject of a button that
  prays all of them — and nothing stands between the title and the
  button. (The Chapel's focus block says Pray the Rosary too, but its
  act goes straight to a set's Rosary, where home's goes to the page.) A new install's tray has it third, under
  Today's Rosary and Today's Mysteries (`UserSettings.defaultPrayTray`,
  the "Rosary ways to pray" design's order), and a tray saved before it
  existed is given it once, under Today's Rosary
  (`userSettings.prayTrayOfferedScriptural`). An install keeps the tray
  it has: with none saved, it saves the default at launch, or, if its
  reader had finished the introduction before the change, the earlier
  order, this act second and Today's Mysteries fourth. The
  Chapel's rule counts it by name (`ScripturalRosaryViewModel.devotionName`,
  which is what `PrayerSession.meditationType` records); it also counts
  as the day's Rosary, since it is one.

  **`ScripturalRosaryView`** is the Rosary's own page
  (`RosaryConfirmPage`) for the Scriptural Rosary and the Audio
  Rosary: A VERSE FOR EVERY BEAD / LISTEN AND PRAY ALONG over the
  name and one
  line, the chosen mysteries' painting crossfading as the Mysteries row
  changes them (nothing remembered: tomorrow's page opens on tomorrow's
  mysteries), the rows, and past them a ledger — About, The first
  mystery (The first sorrow in the chaplet: the Scriptural Rosary's
  first mystery and its first verse), From. The Mysteries row opens a
  sheet of the five sets and the chaplet (`MysteriesChoiceSheet`,
  "Choose the Mysteries", over a line saying what they are), the
  chosen one lit and checked and today's
  marked TODAY; when today's are the chosen ones, as they usually are,
  the check takes the trailing edge and the line under the name says it
  instead ("Today · Jesus' birth and childhood"). A tap chooses and closes. PRAY is
  guarded against a second push (`isOpening`, cleared when the page
  shows again), as the mysteries' page guards its sets, so a double tap
  before the push covers the page cannot open the Rosary twice. `SetSection`
  is shared with the set's page.

  **`ScripturalRosaryPrayerView`** is the simple Rosary's player (see
  The simple Rosary under Core prayer flow), the same as a set's: the
  mystery's painting under a veil (`PrayerPaintingStage(style:
  .veiled)`), the words in the column, the rail at the right edge, the
  pill and the speaker at the head, Back, play and Next at the foot.
  Every prayer is said aloud; the Scriptural Rosary's voice reads each
  bead's verse before its Hail Mary, its citation beneath it and the
  fruit on an Our Father (ASK FOR · HUMILITY, as In Scripture names it),
  and the decade prayed reads the doxology and then, except in the
  chaplet, the Fatima Prayer (`BeadReading.closingPrayer`). **The Audio
  Rosary** is this screen (`SpokenForm.plain`), its column carrying the
  prayer where the Scriptural Rosary's carries the verse, the pendant's
  prayers included; a rubric line ("[Let us pray.]") is set as a
  rubric, red and italic and out of its brackets, since the voice does
  not say it. The form is named on its own page, the Lock Screen and the
  ⋯ tray; there is no meditation and no reader.

  On the last bead the cue gives way to AMEN; completion records locally
  through `CompletedPrayer` (the completion screen takes that value now,
  not a set) and never posts to the API. An interrupted one resumes from
  Home's card (`InProgressPrayer.kind`), on its own screen, at its bead.
  The screens name the form by `ScripturalRosaryViewModel.displayName` —
  the header, the Lock Screen, a share, the resume card, the ⋯ tray and
  the feedback form say The Audio Rosary (`holyRosaryName`, which
  keeps its old symbol) — while `CompletedPrayer` records
  `devotionName`, still "The Rosary Aloud" for this form (above, the
  rule's vocabulary). Home's card names a snapshot by its kind, never
  its stored name, so a card saved as "The Rosary Aloud" or "The Holy
  Rosary" comes back as the Audio Rosary.

  The 249 verses are **bundled** (`Data/ScripturalRosaryData.swift`,
  keyed `"<category>_<order>"` like MysteryData's fruits) — prayer must
  never need a signal. The file is GENERATED by
  `Tools/ScripturalRosary/generate.py` from the Original Douay-Rheims
  API (thedouayrheims.com, CC0): the curated verse references live in
  the script; edit there and rerun, never hand-edit the Swift.
  Narrative mysteries walk their Gospel scene; the Assumption and
  Coronation use the liturgy's own typology (Canticles, Psalms, Judith,
  Ecclesiasticus, the Apocalypse).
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
  volunteer never sets the pace of a Rosary.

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
  would read II. The list opens at the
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

- **The Prayer Book** — the Church's common prayers, kept by the server
  with a copy in the app, with a
  tab of its own, **Prayers**, in the Journal's old place in the bar (the
  "Prayer Book Rethink" design, its Combined boards). Every other door
  turns to that tab rather than pushing a second copy of the book (an
  order page's prayer-book door stands down when it was opened from
  the tab itself, where Back already goes there):
  home's hour row, Explore's section (titled Prayers) and search (which finds prayers by
  name, Latin name or words), the Chapel's Prayers tile, a prayer's
  order page and What's New all `push(.prayerBook)`, which
  `AppRouter.push` answers with `switchTo(.prayers)`. The Pray tray (the
  Angelus, offered once) and every existing door to a prayer
  (`.devotionPrayer(id:)` opens it on the pray-along screen) are unchanged.
  `Models/PrayerBook.swift` is the model: eighteen **topics**
  (`PrayerBookChapter`, still named for the chapters they were), in the
  order of *Blessed Be God* (Callan and McHugh, 1925) and gathered into
  its five parts (`PrayerBookPart`: Every Day, the Sacraments, God, Our
  Lady and the Saints, Through the Year, For Others and in Need) — The
  First Prayers, Daily Prayers, Short Prayers; Holy Mass and Communion,
  Confession, the Blessed Sacrament; the Holy Trinity and the Holy
  Spirit, Our Lord, the Blessed Virgin, St Joseph, Angels and Saints;
  Feasts and Seasons, Thanksgiving, Litanies; For the Church and the
  Living, the Sick and the Dying, the Faithful Departed, In Time of
  Need. Each prints its prayers under the book's own sub-headings
  (`sections`: Before Mass, At Communion, After Communion, After Mass),
  a prayer standing in as many topics and sections as it belongs to,
  and every one of the 152 in at least one (`PrayersPageTests`). Each
  hangs a painting of its own (`PrayerBookPainting.topic`, sourced in
  `Tools/ContentSourcing/sources.py`) and names the orders of prayer
  that belong to it (`orderIDs`), each
  keeping its numeral and Latin title for its own page, a `topic` for
  search ("Prayers to Mary") and `searchWords` that include the names it
  once printed (Our Lady, the Holy Ghost, Penance, the Faithful
  Departed), so a reader who knew them still finds it; and eleven
  **orders of prayer** said together — Morning Prayers, the Angelus,
  Night Prayers, At Meals, Before Mass, After Communion, Before
  Confession, After Confession, Visiting Jesus in Church (the visit to
  the Blessed Sacrament), For Those Who Have Died (at the head of the
  Faithful Departed), In Time of Trouble. The
  texts are **the server's** (see The Prayer Book's and the Chant
  Library's content, below): every prayer, the Rosary's and the
  consecration's among them, and each topic's number, names, line,
  sub-headings and prayers, in `PrayerText`'s grammar, English always and
  Latin only where the Church prays in Latin, paired line for line.
  What the app keeps in Swift is how it sets them: a topic's glyph, its
  shelf and its orders (`PrayerBook.layouts`, by topic id; a topic the
  server adds that the app does not know stands on the last shelf), the
  orders of prayer, the paintings. `BookPrayer.bundled` is now only a
  fallback for a prayer id the book lacks. The texts were Swift files
  under `Data/PrayerBook/` until Oct 2026; their source notes are kept in
  `Tools/PrayerBook/SOURCES.md`. The Oct 2026 additions (about 60
  prayers: the Sacred Heart's acts, Christ
  the King, the Precious Blood, the Divine Mercy chaplet, the saints'
  prayers, the Litany of the Saints and four more litanies, prayers for
  the day, the Church and the dead, and short aspirations) each name
  their sources there: a public-domain edition (the 1910
  Raccolta, the Ritual, the Missal, Newman), or our own literal
  rendering from the original Latin, French, Spanish or Polish where the
  English in print is modern. None is a new composition; ones that
  would have been were left out. Most were written from memory of the
  originals and await a check against a scan. Hymn translations are plain literal renderings, not
  Caswall or Hopkins.

  **The words are plain** (the plain-language pass, Oct 2026,
  `copy-audit/GLOSSARY.md` on its branch): a title says what a thing is
  in everyday English, a Church or Latin name stands small beside it,
  and a Church word in a sentence is explained where it stands. So a
  prayer known by a Latin name has an English title over it — Down in
  Adoration Falling over Tantum Ergo, I Confess over Confiteor, Queen of
  Heaven over Regina Cæli — except the Memorare, set over its English
  (`PrayerBook.englishNames`), and `BookPrayer.secondTitle` is the line
  beneath, never the name said twice. That Latin is drawn only for a
  prayer that goes by it (`PrayerBook.latinNamesKnown`: Salve Regina,
  Anima Christi); a Latin that only translates the title (Actus Fidei,
  Litaniæ Lauretanæ) is kept for search and not drawn. **The small print
  is held to one rule** (the small-print trim, Oct 2026; the catalog is
  `.claude/runs/prayer-copy-trim/catalog.md` in the workspace): a line
  under a title stays only if the reader needs it to act — what this is
  where the title does not say it, when it is said, whether it is prayed
  today — in one short plain fact. No devotional flourish or closing
  sentiment, no Latin second name on an order of prayer, no line that
  repeats the title or the headings beneath it. The four seasonal antiphons are
  "the season's song to Mary" (`MarianAntiphon.name` is English,
  `latinName` the Latin), their seasons plain dates ("Pentecost to
  Advent", "Advent to February 2"). Centuries are numbers ("13th
  century"); the hours of the Office are named as the Office names them
  ("Compline"); "Benediction" is
  explained in place; the Missal and the Breviary are "The Mass" and
  "The Hours of Prayer"; done is PRAYED, never OFFERED, though "offer"
  stays where it means offering the day to God; the ribbon's words are
  Save, Saved and Remove from Saved, though the silk is still drawn;
  and the reader's mark that a prayer is known by heart is LEARNED, as
  the Chant Library says it.

  The book has one name wherever the reader sees one, **Prayers** —
  the tab, Explore's section, the pray-along's kicker over a single
  prayer, its question before it first speaks, the Settings row, the
  Lock Screen's album line, the offline download's stage, What's New's
  4.0 notes, which had not yet been shown to anyone — while types and
  files keep "PrayerBook".

  **Prayers** (`PrayerBookView(isTabRoot:)`, the tab's root; pushed it
  draws a Back, but nothing pushes it now) is a home page read top to
  bottom, drawn as the Chant page is (the "Prayers Tab Redesign",
  option A, Oct 2026), with what people come for first. The head is
  PRAYERS centred over the book's count ("152 prayers",
  `PrayerBook.prayerCount`, each prayer once however many chapters print
  it) with a glass at the trailing edge (`PageSearchHead`, which the
  Chant page wears too), opening the app's one search with prayers
  leading (see Explore above). Then **six shortcuts**, two by three, each a painting and
  a name on the card ground (`PrayersShortcutTile`): Morning Prayers,
  the Angelus (Queen of Heaven in the Easter season), Night Prayers,
  Saved (`.prayerBookSaved`, `PrayerBookSavedView`: the prayers kept with
  Save in the pray-along's ··· menu, newest first, two to a row,
  each under its painting with the ribbon hung from it and its name and
  topic beneath (`SavedPrayerPainting`: the scene the book names for the
  prayer, else its topic's), a hold offering Remove from Saved; empty,
  the Saved shortcut's own painting, one sentence on how a prayer comes
  there, and the First Prayers as a painted door; the how-to line stands
  only while the page is empty), Before Mass and Before Confession. Then
  **Now**, the order for the hour (`PrayerBook.dayOrder(at:)`) as one
  wide card (`PrayersNowCard`): its painting, NOW · NIGHT (or NIGHT ·
  PRAYED), the order's name, its line (`PrayerBook.daySummary(of:on:)`)
  and PRAY on an outlined disc (PRAY AGAIN once offered); the card opens
  the order's page, the disc prays it. The page has no filled gold act.
  The Angelus is offered for its bell, not its day
  (`PrayerBook.isOfferedNow`, read from `PrayerBookStore.lastOffered`),
  so one said at noon leaves the evening's still to pray, while
  `wasOffered`, which the Chapel's rule reads, counts an order once a
  prayer day. Then **Everyday Prayers** (the Our Father, the Hail Mary,
  the Glory Be, the Apostles' Creed, each a row with its painting,
  `PrayersPictureRow`, SEE ALL to The First Prayers); **Prayers to Mary**, a
  shelf of square cards that scrolls sideways, the season's song to Mary
  first (`PrayerBook.antiphon(on:)`) then the Memorare and the Litany of
  Loreto, SEE ALL to the Mary chapter; and **All Topics**, a shelf of
  square painted cards for each of the book's five parts, each card the
  topic's painting, name and count. A topic's page
  (`PrayerBookChapterView`, the "simplify the prayer topic" pick, option
  B, Painted Doors, Oct 2026) opens on its painting, 0.47 of the glass,
  with the topic's name and, where the name does not say what it holds
  (`PrayerBookChapter.epigraph`, optional), one line set over its foot on a scrim at
  full strength behind the words (at a larger text size they grow up
  over the painting, never cut, and the painting grows with them rather
  than let them under the clock or the Back). Then, where the topic
  has orders said together, one painted card, Pray together, a row per
  order with when it is said (`PrayerOrder.occasion`); then the
  prayers under the book's sub-headings in the Prayers tab's shelf
  heading (`PrayersShelfHeading`, none for a one-section topic), each a row
  (`TopicPrayerRow`, the "Holy Cards" pick, B4, Oct 2026) with a small
  arched picture of the prayer's holy card (`MiniHolyCard`, the painting
  its page hangs, 34 x 44 points), its name and the reader's marks, which
  drop under the name where both will not share a line (the second name
  the row once carried stands on the card); then the next topic as a painted
  card over "or back to" the one before, which turn the page in place.
  Once the painting has scrolled away a dark ground stands under the
  clock and the Back, so no prayer runs beneath them. It once stacked a
  kicker (part and count), a strip of the sub-headings to jump to (it
  repeated the headings below it, and its jump left the heading under
  the clock), gold capital sub-headings with rules, and Roman numerals
  down the whole topic; all four went. The page once ended on For an
  Occasion, the orders as ruled rows with glyphs, and All Topics as
  twelve plain rows; the orders now
  stand at the head of their topics. Each painting is chosen in
  `PrayerBookPainting` (`.order`, `.prayer`, `.saved`, `.hour`,
  `.antiphon`, `.topic`). The page once opened on three parts chosen on a bar
  (Today, Occasions, All Prayers), Today a 300-point painting for the
  hour with a strip of its three hours and a gold PRAY: the prayers
  people look up most stood two taps away, and the bar said little of
  what was behind it. Lists name a prayer as people say it
  (`BookPrayer.listTitle`: Hail Mary, Memorare, Litany of Loreto, St
  Michael); its own page keeps its full title.
  **The book's search** (now the one search's Prayers section): a topic
  the words name
  (`PrayerBook.topics(matching:)`: every word searched must begin a word
  of the topic's names, the small words — "the", "prayers", "to" —
  counting for nothing, so "mary" finds Prayers to Mary and "hail mary"
  only the prayer), an order of prayer they name
  (`PrayerBook.searchOrders`: "blessed sacrament" finds Visiting Jesus in
  Church), and the prayers found. A prayer answers the same way
  (`PrayerBook.search`): every word searched begins a word of its title,
  Latin title or the other names it is looked for by
  (`BookPrayer.searchWords`: Salve Regina, Litany of Loreto), "st", "st."
  and "saint" read as one word (though a lone "st" searched also begins
  a word, so it finds the Stabat Mater beside the saints), æ and œ read
  as ae and oe ("regina caeli"), and a prayer whose text holds the whole
  search comes after the names. It once matched the whole search as one
  string, and "St Michael", "Loreto" and "St Joseph" found nothing.
  Morning and Night Prayers
  have no mystery of their own: their cards name paintings
  (`hour_morning`, `hour_night`) and, while one is missing from the
  catalog, hang the Presentation and Gethsemane
  (`PrayerBookPainting.resolvedAsset`, looked up once per name in the
  asset catalog and remembered, so a missing painting is not looked for
  again at every redraw, and no painting is kept whole for it). The
  ribbon is the prayer page's red
  silk.

  The book's hour turns at four, eleven, three and eight
  (`PrayerBook.nextTurn`), none of them an hour of the Office, so the
  surfaces that name it — Prayers itself, home's hour row, the Chapel's
  Prayer Book tile — redraw on `PrayerBookHourSchedule` rather than on
  `CanonicalClock`, which slept through them and kept home on the
  Angelus until midnight. A chapter's foot turns to the next chapter in
  place, as a book's page is turned; it once popped and
  pushed a route in one tick, and the next chapter opened scrolled to
  wherever the last was left. The seasons are computed: the Angelus is
  Queen of Heaven (the Regina Cæli) from Easter to the Saturday after
  Pentecost, and Night Prayers close on the season's song to Mary
  (`PrayerBook.antiphon(on:)` — Loving Mother of the Redeemer, Hail,
  Queen of Heaven, Queen of Heaven, Hail, Holy Queen), which the Mary
  chapter marks THIS SEASON.

  **An order's own page** (`PrayerOrderView`, `.prayerOrder(id:)`, the
  "Saved and Prayer Orders" design, option A, Oct 2026) opens on the
  order's painting (`PrayerBookPainting.order`), run up under the bar's
  Back and dissolving into the page, then when it is said (with ·
  PRAYED TODAY beside it once `wasOffered`) and its name (its Latin
  name, `PrayerOrder.latinTitle`, is kept for search, not drawn), and its
  prayers as a list numbered 1, 2, 3 (the Holy Cards
  pick; Roman numerals before, and the line saying what
  the order is, `PrayerOrder.detail`, is no longer drawn), each a door
  that prays the order from that prayer (`PrayAlongLaunch.order(_:on:startingAt:)`); in Eastertide a sentence under the Angelus's list says
  Queen of Heaven is said in its place (Night Prayers' song to Mary is
  named by its own row, and no sentence explains it). The foot is PRAY alone, at the
  inline size; aloud or in silence is the pray-along's choice (its head,
  and its question before the first sound). A round speaker beside PRAY
  and a line saying "Aloud, in the male voice" stood there until the
  "Chant shelves and prayer cards" pick (Oct 2026). It once stood as type
  alone: a glyph, an ornament, a paragraph, a kicker counting the
  prayers, a Latin line under every prayer and a two-line switch row.

  **A prayer has no page of its own** (Oct 2026): every door to one
  (`.devotionPrayer(id:set:)`) opens the pray-along screen on it
  (`PrayAlongLaunch.opening`), alone, or, from an order's page, as the
  order from that prayer on. The holy card that stood there
  (`BookPrayerView`: a card dealt through the prayer's topic, SAID IN,
  the dots, PRAY between Learn by heart and Hear it sung) was taken out
  at the CEO's word, so there is one way to pray a prayer; what it held
  besides the words is in the pray-along's ··· menu (below). "Said in",
  the prayer's note (when it is said) and its source stay in the book
  and are not drawn anywhere. `SavedPrayerPainting.of` is the painting
  a prayer hangs on its rows and the search's cards.

  **Praying** is `PrayAlongView` (`.prayAlong(PrayAlongLaunch)`, a
  player: bar hidden, its own ×): one prayer at a time, aloud or in
  silence (`PrayerBookStore.praysAloud`, remembered). **The page is the
  prayer** (the "simplify Pray Along" pick, option A, Oct 2026), over
  the painting the Prayers page hangs over the order (`PrayerBookPainting.
  order`; the Angelus's read from its prayer, the Resurrection for the
  Queen of Heaven and the Annunciation otherwise; `.prayer` for one
  opened alone), fixed behind the whole page from the top edge to the
  foot under one veil of the page's ground with no edge anywhere
  (`PrayAlongGround`: 0.55 at the top, 0.80 a third down, 0.88 from the
  middle; Abraham, 16 Nov 2026: "i like having the picture behind"). The
  plain dark page under Reduce Transparency and for a prayer of the
  reader's own with no picture. On 15 Nov a feathered veil riding on the
  words (`WordsVeil`) met the ground in a hard band under the head ("it
  cuts at the top and that doesnt look good"); don't bring it back.
  Under the title stands only a short credit naming an author
  (`creditUnderTitle`); the prayer's origin stands once at the foot
  (`creditAtFoot`), never "Western Church · 13th–16th century" under the
  title ("no need to say western church 13-16th century"), and at the
  foot only where it credits an author, a book or a publisher (the
  book's `origin_credit`; a Spanish prayer shows its translation's
  own `foot_credit`, the exact line ("Según el Compendio del Catecismo de
  la Iglesia Católica" where only the Spanish wording's source is a
  credit; none for the team's own translations), and from a book before
  that field the whole Spanish origin, since a missing field never hides
  a credit; Abraham, 17 Nov 2026: "if no souce needed for credits leave it
  like 13 centry church is odd"). A tradition and a century alone is
  said on the Sources page and in the share text, not on the page; a
  book from before the flag keeps the foot. A quiet head — ×, the
  order's name, and the **Silent | Audio switch**, one capsule of two
  halves (Abraham's pick, option B, 16 Nov 2026), the chosen half filled
  gold with dark text, drawn 30 points tall and touched at 44, one
  control to VoiceOver with the chosen half selected; the name gives
  way first (it shrinks and truncates), never the switch, at large text
  or in Spanish (En silencio | Audio). A speaker glyph, then VOICE or
  SILENT as one word in a capsule, stood there before — over the
  order's beads, each a door answering to 44 points where the width
  allows ("6 of 9, The Act of Faith" to VoiceOver). Beside the switch a ··· (`ph-dots-three`, "More" to VoiceOver) is a `Menu` of
  what is done less often with the prayer on the page: its language
  (English, Latin, Both, only where it has Latin, written to the app's
  prayer language), Save or Remove from Saved (its words said for three
  seconds on a dark capsule under the head, and to VoiceOver), Learn by
  Heart (`LearnByHeartSheet`) and Hear It Sung (where the Church sings
  it, its first setting's page). The head's name stands in the room
  between × and the two, no longer centred on the glass. The head names what
  was opened: the order, or PRAYERS for a prayer opened alone, and for an
  order of one prayer bearing its name (the Angelus), so it never repeats
  the title beneath it; the Angelus's once named its hours. The scroll
  dissolves a whole line (`topChromeFade`, 38 points) before it reaches
  the head. The Latin name
  stands small over the title, the Angelus's bell above both. A stanza of plain verse is set a line at a time
  (`PrayAlongStanza`): a line too long for the measure hangs its
  overflow in by about an em (`HangingIndentRenderer`, iOS 18; flush on
  17), since wrapped flush it read as a line of its own, and its rubrics
  stand apart at full strength while the verse beside them dims under
  the voice; litanies, canticles and translations are `PrayerText`'s.
  The text is a point under the reading size, as the holy card set it. And one way on at the
  foot, the same aloud and in silence: NEXT with the next prayer's name,
  an outlined pill, or AMEN, the page's one gold act, on the last.
  Aloud, a pause disc stands beside it, and a note above it while the
  recordings are fetched or when a prayer has none. A swipe across the
  page turns it, as the beads and the Lock Screen's arrows do. The page
  once carried "3 of 9" under the order beside the beads, a ⏮ ▶︎ ⏭
  transport and a progress line aloud, and a different foot in silence:
  position said twice, progress said twice, and a music player where a
  prayer book should be. The Amen brings the painting forward in full,
  where a seal once stood, under "NIGHT PRAYERS · PRAYED" over Amen.
  and nothing more (a closing sentiment stood under the Amen until the
  small-print trim — "The day is given back. Rest in His peace." — and
  must not come back), DONE,
  Save this prayer (one prayer, not yet saved) and Pray again.
  **The book is silent until Audio is tapped**: these are prayers for
  the pew, the tabernacle and the bedside, and it once began reading the
  examination of conscience aloud the moment PRAY was touched. A reader
  who has never chosen (`hasChosenAloud`) prays in silence, and nothing
  asks: the first time, a question stood in the foot where NEXT stands
  (`howToPrayQuestion`, two answers, In silence and With a voice), and a
  sheet over the first prayer before that; Abraham found both cluttered
  ("id rather it just say silent , audio"), and neither should come
  back. The same choice stands in Settings → Prayers Tab as its Audio
  row, in the same two words;
  it never follows the Rosary's Audio. Aloud,
  each prayer is the server's ElevenLabs
  recording in the chosen narration voice (below), the stanza being said
  lit and followed by proportion, the next prayer turning in after a
  breath; the Angelus rings `church_bell.caf` — aloud only, since in
  silence the book makes no sound at all. The page's words dissolve
  under its head and beads (`topChromeFade`) rather than being
  cut mid-line. An order prayed to its Amen is offered for the prayer
  day (see The Prayer Day), which turns at four in the morning
  (`PrayerBook.dayBeginsAtHour`) as the book's hours do, not at
  midnight: Night Prayers said at half past twelve are that night's,
  as a Rosary said beside them is, and the next evening still asks for
  its own.
  Nothing is carried forward. **Saving**
  is Save in the pray-along's ··· menu, a bookmark, and a silk ribbon
  (`RibbonMark`) on the saved prayer's painting (`PrayerBookStore.ribbons`), its words Save and Saved — the saved
  prayers stand on Saved, a page of its own opened from the Prayers
  page's shortcuts (`.prayerBookSaved`).
  **Learning** is `LearnByHeartSheet`: four steps (read, some hidden,
  first letters, by heart), in English or Latin, a hidden word shown by a
  touch, and at the end the reader's own LEARNED mark — never scored.
  It is laid out as a holy card (the "Learn by Heart" redesign, Option
  A, Oct 2026): the prayer's painting (`PrayerBookPainting.prayer`),
  196 points and dissolving into the page, scrolling away with the
  prayer, which is set centred (`WordFlow(centred:)`); EN · LA (only
  where the prayer has Latin) and DONE on dark capsules over it; and a
  fixed foot of four beads (each a door to its step; the first is how
  to start over), the step's name, one italic line on the two middle
  steps only ("Touch a word to see it." / "Say it from the first
  letters."), and a quiet back disc beside the next step's name and a
  gold disc. The last step's act is the gold I know it by heart; once
  learned, the foot is the LEARNED seal over "Kept as yours. Practise it
  here any time." and a small UNMARK, and the painting's veil lifts a
  little. It once opened on a sentence of instructions per step, a bar
  of four 7.5-point labels and the language chips, three rows of chrome
  before the prayer's first word; don't bring them back.
  **The Angelus bell** (Settings → Devotion) rings at 6, noon and 6
  (`PrayerBookStore.setAngelusBell`), its notice saying what the
  Angelus is ("The noon bell: time for the Angelus, a short prayer to
  Mary. Tap to pray it."), and a tap on it opens the Angelus
  (`PrayerNotificationRouter`, which claims only its own notifications).

  **The recordings** are `LumenViae.Rosary.PrayerAudio`'s `book` kind,
  served by `GET /rosary/audio?include=book` and kept by
  `RosaryAudioPack` (`ClipID.book`) beside the spoken Rosary's; a prayer
  the Rosary also says plays its `prayers` recording, and a prayer not yet
  recorded in the chosen voice plays in the default voice
  (`PrayAlongVoice.prepare`), as a meditation does. The words reach
  the server as `Tools/PrayerBook/prayer_book.json`, written by
  `Tools/PrayerBook/export.py` (litany responses said after every
  invocation, marks and gestures silent) and copied verbatim to the
  server's `priv/rosary_audio/`: change a prayer, re-export, copy, record
  (`mix lumen_viae.generate_rosary_audio --kind book`) before deploying.
  The library download fetches the book's recordings too.

- **Novenas** — nine days of the Rosary with a meditation and the
  novena's prayer (Mary, Undoer of Knots first), from the Prayer Book's
  document (`PrayerBookDocument.Novena`). A novena's page
  (`NovenaPageView`, design's option B, 17 Nov 2026) opens on its
  painting as a framed plate (`NovenaPlate`, 128 by 196, a gold
  hairline) beside NOVENA, its title and "Nine days, with the Rosary";
  then THE NINE DAYS as nine dashes over the novena's own one-line
  description; then one card of two rows, Your intention (Add, or its
  first four words) and Daily reminder (Off, or the time), each opening
  its sheet; then Begin today (Pray it again once prayed) with the
  credit as plain text beneath. Begin today begins at once: an
  intention or a reminder chosen before it is held on the page and
  given to the novena as it begins. Begun, the dashes run under the
  title and the card stands above the days. There is no Begin
  tomorrow. In the prayer, an intention written stands in place of the
  "… your intention" prompt, in light gold italic and whole, and the
  line "Pause, and name it in your heart." goes; with none written the
  prompt stays (`PrayerIntentionPause`). It is never sent anywhere and
  never read aloud.

- **My Prayers** (4.1) — the reader's own prayers and playlists, kept on
  the device only (`MyPrayersStore`, `Application Support/MyPrayers/
  library.json`; an unreadable file is set aside, never written over). A
  prayer of their own has a `my_<uuid>` id (`CustomPrayer.prayerID`) that
  `PrayAlongLaunch.resolve` and `PrayerBookPainting.prayer` find as they
  find the book's, so the pray-along, Saved and the playlists take it
  unchanged; with no recording it is read in the device voice. A
  playlist (`PrayerPlaylist`) is an ordered list of book and `my_` ids,
  the same id allowed twice, prayed through `PrayAlongLaunch.playlist`
  (order id `playlist_<uuid>`, kept out of the recent prayers), each page
  hanging the prayer's own chosen image, else the playlist's, else the
  prayer's book painting. Images are an asset name or `photo:<uuid>.jpg`,
  a photo from `PhotosPicker` scaled to 1600 px (`UserPhotoStore`); every
  by-name painting loader reads both (`PaintingSource`), and photos
  nothing hangs are swept at launch. The Prayers tab's My Prayers shelf
  stands under the shortcuts (`MyPrayersShelf`), SEE ALL to `AppRoute.
  myPrayers`; a playlist's page is `.myPlaylist(id:)`. The painting
  picker's list is `MyPrayersPaintings`. TestFlight builds add the
  family's Family Morning Prayer once (`FamilyPrayersSeed`, App Store
  transaction environment `.sandbox`; Debug only with
  `-seedFamilyPrayers`). The look is a first pass, to be redesigned.
- **The Chant Library** — the Church's own songs, each with its
  recording and its score, kept on the phone so they sound in a chapel
  with no signal once they have come down (see The Prayer Book's and the
  Chant Library's content, below): 104 chants in twelve sections that follow the table of
  contents of the Parish Book of Chant (CMAA, 2nd ed., 2012), in its
  order: Asperges me and Vidi aquam, the Ordinary of the Mass (under a
  subheading per Mass, as the book's Kyriale: Mass VIII, De Angelis and
  Mass XI, Orbis factor, each saying when it is sung), the Creed,
  Sequences, the Mass for the Dead, General Hymns and Chants
  (alphabetical, as the book has them), the hymns to Our Lady (the four
  songs to Mary first; its id stays `ourLady`, the section alone: the
  home's Songs to Mary shelf and Explore's door read
  `ChantLibraryData.songsToMary`, through `ChantBrowseScope.songsToMary`
  for Explore's), Seasonal Hymns and Chants (Advent to the Ascension, a
  subheading per season), Gospel Canticles and Litany of Saints,
  Litanies, Benediction, and the Rosary in Latin. A section the app has
  no chant for yet (the Communion chants, the guides) is left out. Each
  section (`ChantGroup`) lists its chants in `parts`
  (`ChantGroupPart`: a subheading, when it is sung, the chant ids),
  which is its order on the All Chants page; the catalog's own order is
  untouched, since `chants(forPrayer:).first` reads it. The sections
  choose a painting for a chant that names none
  (`ChantLibraryData.groupPaintings`). Doors:
  the Chapel's Chant tile, Explore (Chant, and search), and **Hear It Sung**
  in the pray-along's ··· menu, for a prayer that has a chant.

  **The library speaks plainly** (the Oct 2026 plain-language pass,
  `copy-audit/GLOSSARY.md` on `claude/copy-audit`): a title says what a
  thing is in everyday English, and a Church or Latin name stands beside
  or beneath it, never alone. The four seasonal antiphons of Our Lady
  are "songs to Mary" (the SONGS TO MARY shelf, the Chapel tile's
  "tonight's song to Mary"); any other antiphon is a "short chant", a sequence a "feast
  poem" (the kinds' kickers say the tile's own word, `ChantForm.singular`);
  the cantor is "the singer", a tone a "melody" (the data's settings read
  "Simple melody", the pill still "Simple | Solemn"), the score "sheet
  music"; Benediction is "Adoration and Blessing" with "Benediction" in
  its line; keeping is "Save"; the seasons are said in plain words
  (Pre-Lent, the Easter season, February 2 (Candlemas)); numbers are
  figures. A Latin title goes with its English: beneath it on a row and
  a card, "Praise, O Sion (Lauda Sion)" where one line holds both, the
  English alone where only one fits (a chip, a kicker), and both to
  VoiceOver (`Chant.spokenName`; every play disc in the library is
  labelled with `Chant.spokenNameAndSetting`, the setting added where
  neither title says it, so the two Salve Reginas' discs are told
  apart, and a length is said rounded as its label shows it,
  `Chant.spokenLength`). The prayers, chant texts and
  the words a score is captioned with are not chrome and keep their
  Latin. An occasion's title or red note reworded is kept in
  `ChantLibraryData.formerWords`, old words to new, and the shelf reads
  a kept set's name and notes through it (`currentWording(of:)`), so a
  copy kept as "Benediction" is still the occasion's own.

  **The library is one home page, read like a music app's** (the
  "Simpler Chant Library" design, round 9, Oct 2026):
  `ChantLibraryView` (`.chantLibrary`) has Back, "Chant" over "104
  recordings" with the glass beside them, the Prayers page's head
  (`PageSearchHead`), set in the page under the bar, the glass opening
  the app's one search with chants leading. Then, 40 points apart: six tiles, two by three — the chant
  sounding or sung last (Learned until anything has been), Your
  favourites, A Sung Rosary, Adoration and Blessing, the Mass of the
  Angels, Before Bed; PLAYED LATELY, the last three as a song list (painting,
  names, length, and moving bars, `ChantSoundingBars`, on the one
  sounding, still under Reduce Motion; ··· for play, favourite, add to a
  set); SONGS TO MARY as square cards, each with its length and its own
  play; SETS OF CHANTS, the occasions and then the reader's own sets, each a
  card of its painting, "4 chants · 7 min" (the recordings' lengths,
  never a guess) and its numbered chants with their lengths, ending on a
  dashed Make your own set that opens the Sets of Chants page (where empty and
  changed sets of the reader's stand too); and ALL CHANTS, "104 CHANTS"
  beside it, the book's twelve sections two by six (`ChantSectionsGrid`, the
  All Chants page's own grid), each opening its shelf; then the credit, one line, "Recordings and scores by
  Verbum Gloriae" (`ChantCatalog.libraryCredit`), a link to their site.
  Every card says how long it plays and has its own play,
  so the page reads as a library of songs rather than of prayers. The
  page was asked for when the six sections left a reader not knowing what to
  do. The page has no filled gold act; its plays are the dark discs.
  Nothing on it stands behind SEE ALL (the "Chant shelves and prayer
  cards" pick, Oct 2026): the sections close the page as All Topics close
  the Prayers page, where they once waited behind BROWSE ALL 104 CHANTS,
  and Songs to Mary and Sung sets had SEE ALL doors.

  It replaced a strip of six sections (Today, Seasons, Occasions, Types,
  Learn, Saved); the day's arc, the year wheel, the kinds and the
  learning course went with them, and a chant is learned from its own
  page. A stored `chantLibrary.section` is let go on opening
  (`ChantLibraryView.forgetLegacySection`); whatever it held, the same
  page opens. The library's other pages are pushed: a sung set's own page
  (`.chantSet(ChantSetSubject)`, `ChantSetPage`, below), which every set
  opens on, an occasion or the reader's own, from the tiles, the Sets of
  Chants cards, the index and Your Chants; the index of the sung sets
  (`.chantSets`, `ChantSetsPage`); every chant under its topic, a topic,
  the Mass of the Angels or Songs to Mary (`.chantBrowse(ChantBrowseScope)`,
  `ChantBrowsePage`), which is how every chant stays reachable without a
  search; and the reader's own chants, Your Chants
  (`.chantSaved(ChantSavedShelf)`, `ChantSavedPage`, below).

  **The shelf pages** (`ChantLibraryPages.swift`, the "Chant shelf pages"
  design, option B, Oct 2026) are what Explore's Chant doors and the
  library's sections open. **All
  Chants** is the book's twelve sections as painted cards, two by six,
  each its name and "8 chants" (no note), opening that section's own shelf
  (`.chantBrowse(.group(id))`), as the Prayers page lists its topics. A
  card hangs its section's painting (`ChantGroup.painting`, chosen in
  `ChantLibraryData`), the hymns' the Ascension, Benediction's the
  Blessed Sacrament and the Latin Rosary's Our Lady of the Rosary, so no
  two cards hang the same one (`ChantShelfPagesTests` holds it). Our Lady's card and shelf read "Hymns to Our Lady", and
  Benediction's "Benediction" (`cardTitle(of:)`; "Adoration and Blessing"
  is the sung set's name, and the library must not say it twice). **A shelf**
  (a section, the Mass of the Angels, Songs to Mary) opens on its
  painting run up under the bar, 200 points below it and dissolving into
  the page, rising with the scroll; over its foot the name, when it is
  sung (the section's note; the Mass of the Angels' part note without its
  own name, "For feasts, and any Sunday"), "29 chants · 114 min"
  and one outlined PLAY ALL, which is the shelf's Pause and Resume once
  under way. A section with parts (the Masses, the seasons) adds a strip
  of them that scrolls to each, over the small gold part headings. Where
  the chants hang paintings of their own (Songs to Mary, the seasons,
  the hymns) each row's painting is the disc that plays it, as on Your
  Chants; where they all share the shelf's painting (the Mass of the
  Angels, the Ordinary, Benediction) the rows are numbered with the disc
  at their end (`numbersItsChants`). A row is its names and length, or
  the bars and the gold title while it sounds; no caret; a hold offers
  favourite and add to a set. A row names its setting ("· simple
  melody", "· feast poem") unless the shelf's name or the part's heading
  already says it (`rowSaysSetting(of:under:)`): four times "Mass of the
  Angels" under a shelf of that name said nothing. The three pages set
  the bar inline (`navigationBarTitleDisplayMode(.inline)`): left
  automatic, it kept a large title's room and every page began under an
  empty band. All Chants was once one scroll of 104 rows under headings of
  three sizes with no painting, and every shelf a centred title over a
  filled gold Play all. **Sets of Chants** (once "Sung Sets", a name that said little) keeps its line ("Chants sung one
  after another, for a time of prayer.") over the occasions as wide
  painted cards (painting, name, line, "4 chants · 7 min", the bars while
  one is sung), then Your sets, the reader's own, a copy kept from an
  occasion among them once the reader has changed it (an untouched copy
  is the occasion's card; the page once left every set of the reader's
  out, though the home's Sets of chants shelf shows them),
  then the dashed Make your own set, named first and opening on its page.

  **A set's page** (`ChantSetPage`, the "simplify the sung set page"
  design, option A, Oct 2026) is one component for every set, drawn as a
  shelf page is: the set's painting (an occasion's own, else the first
  chant's) run up under the bar and dissolving into the page, rising with
  the scroll; on its foot the name, the occasion's line and "7 chants · 53
  min" ("Nothing in it yet" while it holds no chant), centred; an outlined
  PLAY ALL, which is the set's own Pause and Resume once it is under way
  (through `ChantPlayer.pauseOrResume`), and not drawn at all for a set
  with no chant; then the order, what happens between chants in red
  (`ChantRubricText`) over the chants it leads to, an occasion's chants
  numbered (they mostly share its painting) and the reader's hung with
  their paintings, the one sounding lit with `ChantSoundingBars`. A row
  opens its chant (`ChantTap`). What is used less stands out of the way:
  an occasion's bookmark and the ··· stand in the bar, and the ···
  (`ChantSetPage.MoreItem`) holds Pause Between Chants, the one
  library-wide switch, with "The next chant waits until you tap" beneath
  it, and for the reader's own set Share, Rename and Delete; saving an
  occasion is the bookmark's alone. A hold on a row offers Play from Here
  and, in the reader's own set, Move Up, Move Down and Remove
  (`ChantSetPage.RowAction`), the same acts as its VoiceOver actions; the
  reader's set ends on + ADD A CHANT in gold and + ADD A PAUSE in red, as
  words. A new occasion needs only its data. The page once stacked nine
  pieces at one weight before the first chant: a 136-point painting beside
  a SUNG SET / YOUR SET kicker (gone, since the bookmark or the ··· with
  Share and Rename already says which kind of set it is), PLAY ALL beside
  the bookmark or share and ···, a settings row for Pause between chants
  (`ChantPausesBetweenRow`, which nothing else drew, gone into the ···), a
  ··· on every row and two capsules to add. Before that the set opened as
  an order of service under the index of every other set, below the fold,
  and the reader's own as a card under the Saved shelf. **The occasions**
  (`ChantLibraryData.occasions`): Adoration and Blessing (Benediction), A
  Visit to Jesus in Church, a Sung Rosary, Before Bed, Before Work or
  Study, For Those Who Have Died — each a card on Sets of Chants opening its
  page. The bookmark is a toggle: filled while the occasion
  is kept as a set of one's own (`ChantSet.occasionID`), a second tap
  letting that set go — but only while the set is still the occasion's
  own copy (`ChantShelfStore.isUntouchedCopy`); any other kept set is let
  go only after the question before a delete (`toggleKeeping` answers
  `.askFirst`). **Your Chants** (`ChantSavedPage`, the "simplify saved
  chants" design, option A, Oct 2026): the painting of the first chant on
  the shelf shown hangs at the head and dissolves into the page (an empty
  shelf's own painting until something is kept); under it a pill of two
  halves, Favourites | Learned with their counts (`ChantShelfSwitch`),
  the tile's shelf lit (`ChantSavedShelf.shown`); the shelf as the
  library's song rows with a play disc laid over each row's painting, or, empty, a faded
  painting and one line; Your sets as square covers ending on a dashed
  New set (`ChantSavedSetCover`, `ChantNewSetCover`, "+ NEW SET" in the
  heading while any set exists); Played lately as quiet rows, when, then
  the chant's Latin over its English; and Words as one line at the foot. It once opened on a
  shelf of book spines, two of which switched the list and the rest
  opened pages, under a paragraph saying what the page was. A new set is named first (`ChantNewSetSheet`), stands on
  the shelf only once made, and opens on its page. **The sheets that
  build a set** (`ChantSheets.swift`, the "Building a sung set" design,
  option A, Oct 2026; shared pieces in `ChantSetBuilding.swift`) each
  carry one title and no explaining lead or field labels. Add a chant
  (`ChantPickerSheet`) is the book's sections under 64-point painted
  bands with a strip of their short names to jump between them, each
  chant with its painting and length; a search gives one flat list, the
  bands and strip hidden. Its ring (`ChantAddRing`) says how many times
  the chant is in the set ("×2"), never a check, since a tap always adds
  it again; the foot counts the set and holds the one DONE. Add a pause
  (`ChantPauseSheet`) writes the note in red, sets the six lengths
  (None, 1, 2, 5, 10, 15) as beads on one line, and shows the pause as
  it will read under the set's last chant, only once the set holds a
  chant (in an empty set it would repeat the red line above it); until a
  note or a silence is chosen, Add the pause waits as a hairline capsule
  drawn in the sheet, not the shared gold button. A new set hangs the painting
  an empty set wears (`ChantSet.emptyPainting`) over its name; Add to a
  set shows each set by its painting with the same ring, "Already in it"
  on its line, and counts it as the picker's foot does (`sungCount`). The curation — every chant's kind,
  seasons, feasts, weekdays, months, occasions with their rubrics,
  paths and paintings — is `Data/ChantLibraryData.swift`, hand-written;
  `ChantLibraryTests` fails if it names a chant the catalog lacks or
  leaves one without a kind. The counts the boards print are read from
  the data, never typed.

  **Nothing on the Learn and Saved boards counts against anyone**
  (`ChantShelfStore`, UserDefaults): a step is the learner's own to
  take, a chant is learned when they say so, practising a learned chant
  again never takes its mark away, and the boards show what has been
  done — "4 learned", "1 under way" — never "not started". The board's
  "59 not started" was left out for it. Opening a practice is not
  beginning: nothing is kept as under way until the learner takes a step
  in it, and a chant under way can be put down quietly (Stop Learning,
  in the chant page's ⋯ and any chant's held menu), after which nothing
  says it was begun. The store reads each list an entry at a time and
  keeps what it cannot read — an entry a later build wrote — writing it
  back beside the rest; data that is no list at all is set aside under
  its key's `.unreadable`, never written over. An entry it can read keeps
  the fields a later build gave it, a set's items' included: each
  entry's stored form is held by its key (`ShelfEntry`), and the fields
  this build does not know go back with it on every write. An entry gone
  from the list lets its stored form go, and `setStep` and `notePlayed`
  write their list once, so an entry updated in place keeps its fields
  and one put down and begun again inherits none. The app's shelf
  gathers its list writes for 400 ms and encodes and writes them off the
  main actor, the last change winning (`ChantShelfStore.Writes`); what is
  still gathered is written when the app resigns or ends, and a change
  made while the app is not in front (a Lock Screen play) is written at
  once. A test's shelf writes at once unless it asks to gather.

  **The rubrics are set in `Rubric.text`** (`FixedColors`, a lighter red
  at 4.6:1 or more on every theme): the sentences of an order of
  service, the occasions' numerals, the kinds' counts, a set's pauses,
  the month card's kickers and the pause sheet's field. `Rubric.red`
  measures about 3.2:1 on the page, too faint to read instructions by,
  and stays for glyphs, marks and the score's initials. Every time the
  boards print is heard in words (`ChantPlayer.spoken`), never "0:21 of
  3:05".

  **Search** is the app's one search (see Explore), opened from the
  head's glass with chants leading: chants are found by name
  (`ChantCatalog.search`), then by the prayer they sing and a line of
  what is sung (`ChantSearch.chants(singingPrayerMatching:)`,
  `ChantSearch.chants(withWordsMatching:)`, in
  `Views/Chant/ChantSearch.swift`, over every chant's names and lines
  folded once), each row the library's own with its
  play disc and length; a chant found only in its words is never the
  top card. The library's own search page (`ChantSearchView`: Try,
  Refine, the scopes All · Names · Words · Prayers and the filters) and
  the Tonight card at the top of the page were taken out at the CEO's
  word (Oct 2026).

  **The chant's page is Now Playing** (`ChantView`, `.chant(id:)`, the
  "simplify the chant page" design, option C, Oct 2026), a painted page
  like an order's or a set's: the chant's own painting
  (`ChantCatalog.painting(for:)`, the library rows' one) hung from the
  top of the glass and dissolving into the page, under a veil for the
  bar's Back and ⋯ (`topChromeFade` would cut the painting, so the
  order page's veil is used); over its foot the
  names (the setting after the English only where neither title says it,
  and mid-line in lower case but for a name, `Chant.settingMidLine`:
  "Lord, Have Mercy · Mass of the Angels", never "· mass of the angels",
  and Credo III
  never "The Nicene Creed · credo iii"); the score, unboxed, in a 132pt
  window dissolving at its foot, with a small enlarge mark beneath the
  dissolve, the whole window a door to `ChantScoreSheet`; the line being
  sung with its English; the scrubber; three controls, back, the gold
  play and forward; and one quiet hairline capsule of the tools used
  less (`NowPlayingTools`): repeat, speed (1× | ¾×), Take turns (two
  arrows passing, since nothing listens — it once wore a microphone;
  timed chants only) and the sleep timer (`ChantSleepSheet`). The ⋯
  holds Favourites, Add to a Set, Words (`ChantWordsSheet`), Enlarge the
  Sheet Music, Stop Learning while under way, and the source
  (`ChantView.MoreItem`). A scroll away: Learn as an outlined card with
  the step beads ("Learn this chant", "Continue learning" or "Practise
  again", `ChantView.learnWords`), The prayer it sings and Also sung as
  the library's rows (`ChantSongRow` for the other settings), and the
  credit. The page once stacked twelve controls at one volume — a
  "Learn this chant" capsule in the bar's title slot, five controls
  around the play, three pills under them, a hairline box round the
  score and kicker-and-rule sections — and showed no painting. The
  speed reads as the chant is sounding
  (`ChantPlayer.speed`), so one chosen on the Lock Screen shows as 1.5×.
  The score window draws a part at its full
  width and cuts it at the window's foot: fitted to the window, a tall
  score (the Magnificat) was drawn some 58 points wide. **Practice** (`ChantPracticeView`, full
  screen) learns a chant in four steps — Listen, Read along, Sing along
  (the singer sings, then your turn), On your own (you first, then the
  singer) — ending on the learner's own "I know it by heart". It is two
  quiet screens (the "Chant practice" design, option C, Oct 2026). It
  opens on **the path**: the chant's painting dissolving into the page,
  LEARN BY HEART over its name and "9 lines", and the four steps as
  beads on a thread, each saying once what it is, over BEGIN on a first
  visit, CONTINUE once begun (back to the step and the line left,
  `PracticePlace`, kept beside the shelf's step only while it is still
  that step, and let go when the chant is put down or learned, so BEGIN
  after Stop Learning starts at the first line; a whole chant left
  paused is taken up where it was) or PRACTISE AGAIN once learned; the path carries the ✕, and
  a step tapped begins it. **The singing screen** is the line and little
  else, over the painting veiled and a scrim deepest where the words
  stand (`PracticeGround`): the step's name and "LINE 4 OF 9", the one way
  back to the path; a thread of the lines; the Latin over its English
  (the English alone in Listen); Again, the play disc and Score (the
  score sheet, without its transport) with their names beneath; and one
  gold act, NEXT LINE, NEXT STEP on a step's last line, I KNOW IT BY
  HEART on the last of all. The learner's turn is the disc itself: the
  seconds left in a ring of gold running down (`PracticeTurnDisc`, a tap
  holds it), the words lit, the painting stepping back, and SING IT BACK
  or YOU SING FIRST beneath. Repeat (each line once or three times, or
  the whole chant on or off), Speed (Normal | Slower) and Hide words
  (None | Half | All, every other word or all cut to its first letter,
  Half from step 4) stand behind the faders (`PracticeOptionsSheet`).
  Opening the practice, or BEGIN, starts nothing kept: the shelf hears of
  it at the first act on the singing screen. Learned, the page is the
  painting, the seal and "Kept in Your Chants, under Learned." It once stood
  as one screen of eight framed shapes, the step said three times and
  the three settings as large as the act. Leaving gives back the
  pace and the Repeat it found, and stops the singer only if the
  practice set it singing: a ¾× chosen to learn by once stayed on every
  chant after. A chant the practice loaded itself, sounded or not, it
  puts away (`relinquish`), a load still arriving included; one the
  library already held is paused where it was. Paused, a chant the
  practice had only loaded stood in the mini player at 0:00, over the
  foot of every page.

  **A chant steps by the line only when its lines are timed**
  (`Chant.lines`, `ChantLine`: Latin, a plain English line, start and end
  in the recording, and the score part it is engraved on). Line 2 of 9,
  back and on by the line, the line again, Take turns, the practice a
  line at a time and a Words hit's time all stand only then; every other
  chant steps by ten seconds (the system's ±10 glyphs), repeats whole,
  takes its words from the Prayer Book, and is practised whole. No
  timing is ever guessed. The lines come from
  `Tools/ChantLines/<chant id>.json`, derived from the chant's recording
  and checked before a file is added (its README says how), which the
  generator folds into the library's document (below). As of Oct 2026
  all 104 chants are timed, 3,181 lines in all — each file covers its whole
  recording, the versicles, collects and repeats included, and its words
  follow the recording where it differs from the app's prayer text (the
  Litany of Loreto's later invocations, the 1909 Litany of St Joseph).
  The whole-chant ways stay for a chant added before its timings;
  `ChantLibraryTests` names the 104 timed today, so a new chant without
  lines fails nothing, and checks every timed chant's lines run in order
  within its recording. The player meets a line's end within
  a tenth of a second by carrying the clock forward between
  AudioService's half-second ticks.

  **What the library is singing stands at the foot of the whole app**
  (`ChantMiniPlayer` in `ContentView`, above the tab bar or at a pushed
  page's foot, with a ✕ that puts the chant away; it stands aside on a
  chant's own page, a prayer under way and its page before PRAY, the
  readers, the Chapel's arranging, the tour and a consecration day,
  read from `AppRouter.topRoute`): painting, chant, where it stands ("Hail, Holy
  Queen · 0:21 of 3:05", the time kept whole however long the English
  runs, "Adoration and Blessing · 2 of 4", "Silence · 9:12 left", "Next: Tantum
  Ergo"), its pause, and a gold hairline of progress; a tap opens the
  chant — waiting between chants, the next one, whose page's play goes
  on with the set rather than sing the last again. A chant that would
  not play is said there too, wherever it was started ("The chant
  couldn't be played."), and a tap on its disc tries again; the mini
  player stays up for it (`ChantPlayer.isActive` counts the error, where
  `holdsAChant` does not). Under Reduce Motion
  it fades in rather than rises. It is a filled surface, because it floats over a page that scrolls
  beneath it: every page in the stack takes its height as a bottom
  safe-area inset, so every scroll runs on beneath it and bring their last row
  clear of it at its real height, where a fixed 112 points was a guess. The inset is laid on the stack's root and on every pushed destination (`ContentView`'s `ChantPlayerRoom`), since one on the NavigationStack itself reaches the root alone; a page keeps no room of its own. The consecration day's transport plays the same
  recording for its Veni Creator, Ave Maris Stella, Magnificat, litanies
  and Glory Be, with a SCORE door and the credit beneath it. Its chant
  is the first the catalog lists for the prayer
  (`ChantCatalog.chants(forPrayer:).first`, as the Prayer Book's "Hear it
  sung" takes it), so the Ave Maris Stella is the feast-day melody
  (`ave_maris_stella_feasts`, the Mode I hymn of her feasts' Vespers,
  which Abraham chose for the consecration), listed before the Saturday
  Office's (`ave_maris_stella`, which Saturday's row in Today keeps);
  `ChantCatalogTests` holds the order. The same rule decides every
  work in two settings: the one people sing is listed first — the simple
  Salve Regina, Alma Redemptoris, Ave Regina, Regina Cæli and Te Deum —
  so tonight's song to Mary, the Prayer Book and Sunday's row play it,
  and the solemn waits on the chant's page beside it. It reads
  and drives the shared player only through its own claim, taken on a
  step with a chant. A step with none takes nothing, and the Lock Screen
  stays with whatever holds it (it once took the arrows there, over audio
  it had never loaded); a claim the day already holds from a step before
  keeps its arrows, so the day can still be stepped from the Lock Screen.
  It loads ahead only while the player is not in use (`ifIdle`) — a
  chant the library is singing, or one a phone call has stopped, keeps
  the player, and its Lock Screen arrows, until the day's own play is
  pressed, where loading ahead silenced it the moment the day opened; a
  chant left paused is taken. The day's chants are sung at 1×, as the
  Chant Library first plays them (`ConsecrationDayFlowView.chantRate`, a
  borrowed pace): a Rosary read at 1.5× has not chosen a speed for sung
  Latin, and the app's narration speed comes back untouched when the
  claim ends. Leaving the day releases it.

  **Everything is Verbum Gloriae's** (verbumgloriae.es), a Spanish
  apostolate of Gregorian chant: one cantor's voice, sung for learning,
  and engraved scores. **Licence:** their copyleft licence
  (verbumgloriae.es/licencia-copyleft), covering everything they publish
  on the site and their YouTube channel — share, adapt, any purpose,
  commercial included, *no attribution required*; the one condition is
  that an adaptation is shared under the same licence (their own
  gloss: CC "ShareAlike" 4.0 without BY). The app's files are
  adaptations — the Ogg recordings re-encoded as HE-AAC, the SVG scores
  rewritten as recolourable drawings — so they carry that licence, and
  `ChantCatalog.credit` says so on the chant page, the consecration
  transport and the Lock Screen (its album line), with `licenceNote` and
  the licence's link beside it on the chant page; the library says it in
  one linked line (`libraryCredit`); the Chapel's
  Chant tile and Explore's Chant section carry neither. Each chant's own
  source page is its `sourceURL`. Nothing else may be added to the library
  without the same record: the three chants the app sang before (Sept
  2026) were files on S3 with no licence — the Magnificat a YouTube
  download — and were disconnected for it. Older builds still ask for those
  files through `GET /prayers/:id/audio`, which the server now answers with
  410 Gone; this app reads the chant library from `GET /api/v2/chant-library`
  and its files from S3 (see The Prayer Book's and the Chant Library's content).

  **The files are made by `Tools/Chants/generate.py`** from the
  curated `Tools/Chants/chants.json` (which chants, their English titles
  and lines, the prayers each sings) and staged in `Tools/Chants/out/`
  (never committed) for the server: recordings as `<id>.m4a` (mono
  HE-AAC 32 kbps, four and a half hours of chant, about 68 MB), scores
  as `Scores/<name>.lvscore`, and `chant_library.json`, the server's
  document, with each chant's timed lines from `Tools/ChantLines/` where
  it has a file — checked against the recording's length and the score's
  parts, a file that does not hold together stopping the build. A file
  the library already has is taken from the server and checked against
  its hash, never encoded again, so its URL stays. The API's
  `mix lumen_viae.upload_chants --source <out> --from
  <out>/chant_library.json` puts new files on S3 and writes the server's
  document; then `Tools/dev library-seed` brings it into the app.
  `--text-only` (or `--lines-only`) writes the document from chants.json's
  words and the line files alone, with no network, each chant's files as
  the library has them; `--check` (gen-check's `chants`) compares that
  with the app's copy. Never hand-edit out/; edit the JSON and rerun
  (ffmpeg and macOS's afconvert are needed only for a recording the
  library does not have yet). A change to titles or captions alone
  reruns with `--keep-assets`, which encodes and redraws nothing.
  Since Sept 2026 the site serves those pages with the
  header alone, and the generator reads each page's content from
  WordPress's REST API instead — the page builder's shortcodes, with the
  same files and alt text, their quotes typeset (» at both ends, “ ”, and
  the inch mark ″ after a figure), which `plain_quotes` puts back as
  plain ones before an alt is read: read as they stood, the Memorare's
  alt ran on into the next attribute ("Memorare 1″ show_bottom_space=»off").
  A part's caption is the Latin words it begins with, stripped of the
  site's filing ("simple", "solemne", "la secuencia", a melody's "I", a
  Mass's number and name, a litany named again on its own page, an
  editor's note); a page that files its parts by number ("1 de la
  Antífona O Oriens y el Magnificat") has them named in chants.json
  (`captions`: O Oriens, Magnificat, O Oriens — the Magnificat's part is
  the image the site shares with O Sapientia's, the same tone II, as all
  seven O antiphons are). A caption still holding markup or filing stops
  the generator, and `ChantCatalogTests` fails if any comes back. **Scores are not asset
  catalog images**: the catalog stores SVG uncompressed (30 MB) and CoreSVG
  would not read every one, so the generator rewrites each SVG as its
  ordered drawing operations — fills in ink and red, the white shapes
  that erase, stroked staff lines — DEFLATE-compressed (7.6 MB), which
  `ChantScoreDrawing` reads (its own SVG path-data parser, arcs included)
  and `ChantScoreImage` replays on a Canvas: the notes in cream, the
  initials in `Rubric.red`, vector at any zoom. A score not yet on the
  phone is fetched when its page is drawn (`ChantScoreStore.load(_:)`,
  through `ChantAssetStore.fetchNow`), and offline its place says
  quietly that the sheet music comes with a connection. Parsed, the paths are kept
  in an NSCache of 32 scores (`ChantScoreStore`) that lets them go when
  memory runs short; held every one, they came to some 60 to 75 MB. A score with live text or
  transforms stops the generator rather than ship half-drawn (Maria Mater
  Gratiæ was left out for its live text; the Litany of Loreto's Easter
  collect is served by the site as a 404 and is skipped).

  **The score sheet is the leaf of the page it opens from**
  (`ChantScoreSheet`, the "simplify the chant score sheet" design,
  option A, Oct 2026). The chant's own painting
  (`ChantCatalog.painting(for:)`) heads it, darkened under the title as the
  library's cards are and dissolving to the ground, with the Latin title
  over its foot, the English beneath (the setting after it, "· simple
  melody", where neither title says it) and DONE on a dark capsule. The
  head stands above the score's glass, so no staff ever scrolls or zooms
  over the painting. The score starts 14 points under the English: a
  scroll view that moves both ways centres what is smaller than itself,
  so the score's content is held at least as tall as the glass and
  top-aligned (a short chant once floated some 85 points down the sheet).
  From a chant's page a small opaque pill floats over the score's foot:
  the play disc, the thread and the time, with room beneath the last
  staff to scroll clear of it. From a practice or a consecration day,
  whose own transport sounds beneath, there is no pill and no strip kept
  for one. It once opened on a SHEET MUSIC kicker and the title with its
  setting, over a toolbar under a hairline.

  **The enlarged score zooms about the phrase under the finger.** A pinch
  scales the drawing as the fingers move and lays the score out afresh at
  its new width when they lift, so the engraving is sharp again at the
  size it is read; a double tap animates the same way. Laid out afresh
  with nothing more, the score grew from its top-left corner and carried
  the phrase being read off the glass. The captions and the gaps between
  parts keep their height at any zoom, so a point on the whole score does
  not scale with it: the sheet keeps the part and the point on that
  part's engraving (`ChantScoreMark`) and scrolls it back under the finger
  once the mark reports where the new layout put it — scrolled any
  sooner, it landed on the old layout. Where the scroll view's edge holds
  the score back (always across, coming back to the width of the glass),
  the double tap's scaling is drawn about the point that brings the
  score to where it will rest, not the tapped one. The page's and the
  sheet's transports are views of their own (`NowPlayingTransport`,
  `ChantScoreSheetTransport`): read in the page's body, the progress they
  show twice a second re-evaluated the page, score and all, on every
  tick. The scrubber is heard as time ("1 minute 5 seconds of 3 minutes
  20 seconds"), ten seconds at a swipe.

  **`ChantPlayer`** (`Services/`) is the library's hold on the shared
  AudioService, above the views like `LibraryListeningSession`: one chant
  at a time for the tile, the library, the pages and the Lock Screen
  (whose arrows step through the library, or through the set being
  sung). It sings a set (`ChantQueue`: an occasion, a reader's set, a
  weekday's chants), keeping a set's silences and, with Pause between
  chants, waiting for a tap before the next; a chant chosen on its own
  puts the set down. It keeps the line clock (`lineEnd`: on, again,
  take turns, and practice's stop and your-turn-then-stop), the sleep
  timer (minutes, or the chant's end), and notes each chant sung for
  Played lately on Your Chants. A set's silence plays `Resources/chant_silence.m4a` —
  five seconds of silence, AAC, kept beside the other bundled sounds (the
  one chant file the app still ships) — on a loop through
  the set's own claim for as long as the silence lasts: timed by the
  clock alone, it never ended on a locked phone, whose app iOS suspends
  with nothing sounding. The Lock Screen and the headphones reach the
  set's own pauses through the claim's `onTransport`: a pause holds a
  silence, a wait or the reader's turn with what is left of it, play
  goes on with the set, and headphones pulled out in a silence never let
  the next chant begin from the speaker. A set takes the player at the
  tap, and a silence that ends with another flow holding it ends the set
  rather than claim over it. An entry that loads the recording already
  in the player — the next Ave of a decade — begins it from its top; it
  once moved the count while the same Ave sang on. A pause asked for
  while a chant is still arriving — headphones pulled out as the set's
  next chant loads — is kept (`pauseAskedWhileLoading`), and the chant
  arrives held. Play from the Lock Screen during the reader's turn never
  starts the singer over them: a turn keeping its time is going on, as a
  silence is. On screen it is drawn so (`chantGoesOn`, a chant sounding
  or its turn running): the chant page's gold play and the mini player's
  disc show pause through the turn, and a tap holds it, where they once
  showed play and a tap paused the turn unseen; a silence still shows
  play on the disc, since a tap there goes on to the next chant. A chant
  whose recording is missing takes a set's silence out of the player
  rather than leave it looping as if it were the chant. A chant chosen during a silence takes the Lock Screen
  straight from the silence; only a set that really ends clears it.
  Practising a chant, by the line or whole, puts down a set it was being
  sung in. The line clock and the reader's turn keep the speed sounding
  (`speed`). It holds the player by a
  claim (`AudioClaim`), taken at the tap, so another flow taking the
  player is never narrated as its own: the progress line and the pause
  glyph read the claim, and come to rest when it ends. The consecration
  day holds a claim of its own, and a recording the two share — the Veni
  Creator — is two loads, the second from its top. Decided by the file
  and the load generation, as it once was, a second load of the file
  already in the player was no new load, so both believed they held it
  and closing one silenced the other. Its practice pace is borrowed
  (`.borrowed(rate)`), never remembered as the app's narration speed,
  and comes back however the claim ends — `relinquish()`, or another
  flow taking the player. Repeat is the claim's `onFinish`, told only
  for the chant the library loaded, and only while its claim holds the
  player. Earlier builds
  saved the unlicensed chants offline as `prayer_<slug>.mp3`;
  `OfflineContentService.retireUnlicensedChants()` deletes them once at
  launch (`appApp.init`) and corrects the saved library's size.

- **Widgets** (`LumenViaeWidgets/`, the `LumenViaeWidgets` extension,
  `com.lumenviae.app.widgets`; mission ios-widgets, Abraham's Yes on
  design's frames 16 Nov 2026) — nine: Today's Mysteries, Continue Your
  Rosary, Novena, Today in the Church, The Angelus, A Word for Today,
  Prayer Record, Hours of Prayer and Consecration, on the Home Screen,
  the Lock Screen and StandBy, each opening its page by a `lumenviae://`
  link (see Links). **The widgets compute nothing and say nothing of
  their own**: the app writes everything they show into
  `WidgetSnapshot` (`Models/WidgetSnapshot.swift`, the one app file the
  extension compiles, through the project's exception set), every word
  already in the app's language, for today and the seven days after it
  (`days`, each with its mysteries, quote, Angelus, feast, novenas,
  record and consecration as that day finds them), the eight hours of
  the Office and the Rosary left off. `WidgetSnapshot+App.swift` builds
  it; `WidgetSnapshotStore` writes it into the App Group's container
  (`group.com.lumenviae.app`) when it changes, with each painting it
  names copied beside it at 900 px (`paintings/<name>.jpg`; the asset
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
  history and reading places live only on the device; the one thing sent
  is an anonymous completion when a meditation set's Rosary is finished
  (`POST /completions`, see API Endpoints)
- Per-meditation artwork (the API has set paintings only), and
  `intentions` on a set for the picker's deferred "Find a set for what you
  are praying for" row

## Design System

### Colors

Every theme colour — gold included — comes from the active theme's
`ThemePalette` (`DesignSystem/Theme.swift`), read through `AppColors`;
never write a hex at a call site. Only `AppColors.textPrimary` (white) is
the same in every theme. A colour that belongs to a thing rather than to
the page — a vestment's dot, the sky at each hour of the Office, a set of
mysteries' card, a stage of the consecration, a book's cloth, St. Carlo's
portrait — is the same in every theme too, like `Rubric.red` and
`AppColors.marianBlue`, and is written once, named, in
`DesignSystem/FixedColors.swift`. Any other hex belongs to a theme's
palette, or is one of those two. There are three themes, and **new installs
default to Candlelit**:

| Token | Candlelit (default) | Midnight | Marian Blue |
|-------|---------------------|----------|-------------|
| background | `#0A0A15` | `#131324` | `#0D1730` |
| card | `#151521` | `#1F1F38` | `#17284E` |
| gold | `#E3BC5B` | `#D4AF37` | `#D9B84A` |
| goldLight | `#F3D89A` | `#E8C547` | `#E9CC6E` |
| cream | `#F6F1E4` | `#F5F0E1` | `#F4EFE2` |
| textSecondary | `#8B8BA5` | `#9C9CB5` | `#93A5C8` |

### Typography
- **Display and headlines:** Cinzel (`AppFonts.titleFont` Regular,
  `headlineFont` SemiBold); small tracked capitals are Cinzel too
  (`labelFont`).
- **Body:** EB Garamond Medium (`bodyFont`; `semiboldBodyFont` for
  emphasis); **reading:** EB Garamond Regular (`readingFont`).
- **Quotes/Scripture:** EB Garamond MediumItalic (`italicFont`) or Italic
  (`readingItalicFont`).
- **Bundled fonts:** Cinzel (Regular, SemiBold) and EB Garamond
  (Regular, Medium, SemiBold, Italic, MediumItalic). Always go
  through `AppFonts` — never `Font.custom` at a call site.
- **Long-form text:** render through `ReadingText` (prose: paragraph splitting
  on blank lines, `─────` rules become ornament dividers, a paragraph opening
  `# ` is the reading's own title — set in the display face, never as a first
  sentence, and never given the versal, which falls to the prose beneath it —
  optional drop cap)
  or `PrayerText` (verse/stanza text, including the `|||` bilingual line-pair
  format) in `DesignSystem/ReadingText.swift`. Long-form reading —
  `ReadingText`, `PrayerText`, and the book readers' `ReaderProseParagraph`
  — takes its spacing from `ReadingTypography`, which scales with the font
  size; short blocks (a title, a card's blurb, a verse under a heading)
  set their own `lineSpacing`. Reading blocks are 15–16pt
  minimum in cards, 17–18pt in immersive readers; tap targets stay ≥44pt.
- **The text follows the phone's Larger Text up to `.xLarge` and no
  further.** Every `AppFonts` face is `Font.custom(_:size:)`, which
  scales with the body style, so the whole app grows with the phone's
  setting until the root's `.dynamicTypeSize(...DynamicTypeSize.appMaximum)`
  (`appApp`; the constant is in `DesignSystem/Typography.swift`) holds it.
  Past that the display type broke mid-word and the pages stopped reading
  as designed; `.xxLarge` was tried first and still cut the home page's
  Today's Prayer rows short. At every accessibility size (AX1–AX5) the app
  draws exactly as at `.xLarge`, so no layout is designed for those sizes,
  with one exception: **the Rosary's player follows the phone to
  `.accessibility1`** (`DynamicTypeSize.playerMaximum`, Abraham, 10 Nov
  2026: "Yes, build it"). `PhoneTypeSizeRoot` in `appApp` reads the
  phone's size above the root's clamp (`phoneTypeSize`), both players
  wear `.followsPhoneTypeSize(upTo: .playerMaximum)`, and their Voice,
  Text, Go to and More sheets cap at `playerMaximum` (the journal editor
  and the feedback form keep `appMaximum`). At an accessibility size the
  player makes room (`playerIsLarge`): the painting folds at 48 percent,
  the words begin at 38 percent under a taller head, the rail is three
  beads, the words' trailing inset is 80 rather than 104, clear of the decade's numeral, Back, play and
  Next stand 56 points tall, and the Text sheet opens as tall as its rows measure (`fittedSheetDetent`). Elsewhere:
  the `isAccessibilitySize` and `>= .accessibility1` branches that remain
  (the Chant Library, a set's ledger, the Prayer Book's grid and its
  aloud-or-silence sheet) are unreachable, kept only in case the cap is
  ever lifted. A sheet or a cover takes its text size from the phone, not
  from the view that presents it, so each one carries the same modifier on
  its content (see Lines and Edges). A book's cloth (`BookCover`) holds its
  lettering at Large, since the lettering is sized to the cloth. The
  readers' own Aa sizes are separate and stand on top of the phone's: the
  meditation text's 16–24, the missal's and the Office's 15–21, the
  shelf's 15–26.
- **Prayers are set in a prayer-book grammar** that `PrayerText` reads from
  the text itself (`PrayerMarkup`, same file), so a prayer is written the way
  a printed book prints it and never as a wall of text: ℣ ℟ ✠ in rubric red
  (`Rubric.red`, the missal's vestment red, shared with the missal and the
  Office); a litany states its response once at the head of each group after
  its ℟ — "Holy Mary, ℟. pray for us." — and every invocation beneath answers
  it, the invocations one to a line and the response stepped back into
  italic; a canticle's verses are pointed at the mediant with ` * ` (the
  asterisk red, the verse broken there, the second half hung in); a line in
  [square brackets] is a rubric ("[Let us pray.]"); a stanza of one long line
  is prose, takes the reading face, and the first such paragraph can open on
  a versal (`showsDropCap`); a stanza of short lines is verse at the tighter
  quote leading. The consecration's prayers (`Data/BilingualConsecrationPrayers.swift`,
  `Data/ConsecrationData.swift`) are written in it, with the Liber's accents
  on the Latin. The English and Latin of a bilingual prayer pair **line for
  line, blank lines included**, or the bilingual modes fall back to two
  blocks. The Litany of the Holy Ghost, Montfort's two prayers and the Act of
  Consecration exist in English alone — no Latin has been invented for them,
  and none should be.
- **The versal (`DropCapText`) is laid over a first-line indent**, never set
  in the first line's text box: Cinzel's descent at 1.6× the body is twice
  EB Garamond's, and in the line it opened a hole under the first line of
  every reading that opened on one. The indent is a single space kerned to
  the measured width of the letter, and the initial's baseline sits on the
  first line's.

### Icons

Three families in `Assets.xcassets/Icons`, all drawn through `AppIcon`
(never `Image("ph-…")` at a call site) and all rendered as templates:

- **`ph-*`** are Phosphor Light (MIT), plus `ph-*-fill` for a selected
  tab: the app's chrome — carets, ×, search, transport, faders, the
  readers' controls — at the weight of 1.125 on a 24 grid.
- **`ch-*`** are the devotional glyphs, `stroke-width="1.5"`, round caps
  and joins, on a 24×24 viewBox. Most are Christicons (christicons.com,
  its licence page: free for commercial use and to modify, no
  attribution; never redistributed as a set, and never the primary
  element of a logo or brand mark — so never the app icon's subject).
  `ch-lily`, `ch-consecration`(`-fill`), `ch-sacred-heart` and
  `ch-window-fill` were drawn for this app and only share the prefix.
  The published set has 61 glyphs; the ones not vendored are worth
  checking before drawing a new one.
- **`lv-*`** are drawn for this app where no glyph with real meaning
  existed, at 1.5 to stand with the `ch-*` glyphs. All but
  `lv-breviary` are written by `Tools/IconAudit/draw.py` — edit a glyph
  there and rerun it, never the SVG. `lv-star` is Christicons' star with
  its four short rays left off (with them it read as a sparkle), and
  `lv-stella-maris` and `lv-jordan` set that star and Christicons' dove
  over the same waves.

The rule the icon audit (Sept 2026, `Tools/IconAudit/contact-sheet.png`)
holds every glyph to: one metaphor per concept, taken from the Church's
own iconography, legible at 12–16pt, the Chapel kickers' size. Never the
vocabulary of other apps standing in for a devotion — a sparkle ("new",
"AI"), a sun or sunrise (weather), a moon (Do Not Disturb), a rating
star, a prize medal or laurel (gamification), an account avatar, a chat
bubble, the ☰ list. Where no emblem is traditional (the Luminous
Mysteries date from 2002) take the first scene's. Known and unsettled:
Phosphor Light is a third lighter than the 1.5 glyphs, so a list that
mixes a Phosphor door (True Devotion's crown, the Office's clock, the
Chant's note, the scroll, the flame) with `ch-*` glyphs stands uneven.

The app icon is the painted Madonna with the Miraculous Medal's
monogram and a rosary (`AppIcon.appiconset`: `AppIcon-1024.png`; the
dark and tinted appearances are left empty, so iOS derives them). The
logo suite's arch and star (Oct 2026) is everywhere else: the launch
mark, the in-app splash, the website, and the four alternate icons in
the same mark on other grounds (`AppIconMarianBlue`, `AppIconMidnight`,
`AppIconSorrowful`, `AppIconVellum`, named in
`ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`), each with a 180px
`icon-preview-*` for the picker. The art is the designer's, final: it is
copied in, never redrawn or recoloured. A fifth alternate,
`AppIconGilded`, is in the binary only for an App Store Product Page
Optimization test against the painting (Abraham, 16 Nov 2026): the
picker never offers it, and the launch reset that puts any other
alternate back leaves it alone (`appApp.storeTestIcons`), since a
reader who installs from the test's page arrives with it set. The Gothic, Monstrance and
Wreath alternates are retired, and so are the scripts that made the
painted icon; its original stays in `Tools/IconAudit/app-icon/` for the
audit's contact sheet.

The launch screen is the system's, drawn from the `UILaunchScreen`
dictionary in `Config/Info.plist` (no build setting can fill it):
`LaunchMark` (a vector PDF at its own 48 x 75 points) centred on
`LaunchBackground` (#0A0A15). The in-app splash
(`Views/Launch/LaunchView.swift`) opens on the same ground with the
same mark at the same size and place, so the hand-over does not show,
then fades in the theme's gradient and the app's name beneath the mark.

SF Symbols appear only where the system's own vocabulary is the point —
the transport's ±10s skips (glyphs that carry a number), the spoken
Rosary's failure notice, the Prayer Record calendar's prayed-day marker,
swipe and menu actions (`Label(…, systemImage:)`) — never as a devotional
or door glyph. Note that `qlmanage` cannot preview these faithfully: it
renders a stroke-only SVG blank and *fills* path data meant to be
stroked, so check a new glyph in the running app, or render it in a
browser as `make_sheet.py` does.

A gold act's glyph names the act: `GoldCTAButton(glyph: .play)` for one
that begins a prayer, `.chevron` (trailing) for one that goes on to a
page, and a trailing check (`trailingIcon: "ph-check"`) for one that
completes something. Play leads the word at either prominence: the
guided Rosary's inline Begin and Continue once trailed theirs, the one
Begin in the course that did. A Latin cross once led
every page-level act and named nothing; the cross now stands on the tab
bar's Pray medallion alone. The `OrnamentDivider`'s centre cross is an
ornament, not a control, and stays; `lv-lozenge` is its diamond stud,
for a flourish set beside a word (MILESTONE REACHED), and means nothing.

One glyph per door. The same door wears the same icon everywhere it
appears:

- **Doors** — the Rosary `lv-rosary` (beads, medal and crucifix: a ring
  over a cross, as `ch-rosary` drew it, is the sign ♀); the Missal
  `ch-altar` on every surface (the Liturgy tile, which holds the Missal
  and the Office together, wears it too); the Office `ph-clock`; the
  Marian Library `ch-lily`; In Scripture `lv-breviary` (the Scriptural
  Rosary keeps `ch-bible`); the Prayer Book `lv-prayer-book`, a closed
  book with a cross on its cover and its ribbon (the Prayers tab, lit in
  gold alone since no fill weight is drawn, Explore's door, an order
  page's door back to the book, Settings' Prayers Tab row, What's New);
  it replaced the joined hands (`ch-praying-hands`), which read as the
  emoji, and which still mark a single prayer's door and Pray aloud;
  the Consecration `ch-consecration` (the Marian monogram, a cross over
  an M; the crown is True Devotion's alone).
  The Devotion in Summary, the book's digest, wears `ph-scroll` on
  every door. Saving is a bookmark (the prayer's silk ribbon, a chant
  set's `ph-bookmark-simple`); `ph-push-pin` is the meditation shelf's
  pin to the top, a different act.
- **The mysteries** (`MysteryCategory.iconName`) — Joyful `lv-star`,
  the Star of Bethlehem; Sorrowful `lv-crown-of-thorns`, a plaited
  ring; Glorious `lv-banner`, the Resurrection's vexillum; Luminous
  `lv-jordan`, the dove over the Jordan; the Seven Sorrows
  `lv-pierced-heart`, Mary's heart pierced by Simeon's sword, wherever
  they appear.
- **The hours** — Morning Prayers `lv-rooster` (the cock of Lauds'
  hymn, *Aeterne rerum Conditor*), the Angelus `lv-bell` (a church bell
  on its yoke; `ph-bell` is the Daily Reminders' notification bell and
  the Altar Bell sound, `ph-flame` the Candle Chime), Night Prayers
  `lv-lamp` (Vespers was the *lucernarium*, the lighting of the lamps).
  The moon is left to the reader's sleep timer.
- **The Prayer Book's topics** — Our Lord `ch-chi-rho`, the Holy
  Spirit `ch-dove`, Angels and Saints and St Joseph `lv-saint` (every saint: the Marian
  Saints shelf, a saint's reading, the Saints kind of meditation),
  Daily Prayers `lv-hourglass`, Confession `ch-keys` (the keys of
  absolution; the confession orders and Carlo's confession too),
  Litanies `lv-procession-cross` (they were sung in procession), Short
  Prayers `lv-dart` (*iaculatoriæ*, prayers darted out), Holy Mass
  `ch-altar`, Feasts and Seasons `ch-window`, Thanksgiving `lv-wheat`,
  the Sick and the Dying `ch-chalice` (the Viaticum), In Time of Need
  `lv-stella-maris` (the star over the storm).
- **The Marian Library's shelves**, whose glyph the doors to their
  readings wear — the dogmas `lv-twelve-stars` (Apoc 12:1), Scripture
  `ch-bible`, the apparitions `lv-rose`, the saints `lv-saint`, the
  Rosary `lv-rosary`, her titles `lv-stella-maris`.
- **Milestones** — a count is its numeral (③ ⑦ ⑨); a named devotion its
  sign (33 `ch-consecration`, 54 `lv-rosary`, 100 `lv-wheat`, 365
  `ch-chi-rho`). Never a prize medal.

A door's glyph may also mark content of its own kind inside a page,
never a different door: `ch-lily` is Mary's lily, so it also marks the
Memorare, Our Lady's Psalter and the Cana reading; `ph-clock` is the
hours, so it also marks the reminder's time. A glyph standing for a
devotion is the one that devotion's own iconography uses:
`ch-sacred-heart`, the heart aflame, marks the heart of the Marian
consecration — True Devotion's "The Spirit of This Devotion" and the
consecration onboarding's "The Gift".

Choose How to Pray Today (the Pray tray's row, `PrayerShortcut.chooseMeditation`,
once named Today's Mysteries, which read as the same thing as Today's
Rosary stacked above it) is the one door whose glyph follows the day: it wears the day's own
mysteries' emblem (`MysteryCategory.iconName`, through
`PrayerShortcut.icon(today:)` and `ScheduleService.categoryForToday()`,
so the schedule and Sunday's season decide it, as they decide the row's
subtitle) — the banner on a Wednesday, the star on a Monday. The row
names those mysteries and opens their page. It wore `ph-book-open`, as
the "Rosary ways to pray" handoff specified, which Spiritual Reading's
door and the Journal also wear; a new fixed glyph, a triptych, was
drawn and passed over (`Tools/IconAudit/candidates/`). The player's
speaker is `ph-speaker-high`, and `ph-speaker-slash` while muted.

### Motion

`DesignSystem/Motion.swift` holds the app's named motions — the `Motion`
enum. A motion that recurs — a press, a crossfade, a panel arriving,
anything the prayer screens do — takes a named one; a choreographed
one-off sequence (onboarding's slides, the Chapel's arrange mode, the
completion screen's seal, a reader's fades) times itself with literal
curves, as about a hundred call sites do. The named motions:
`beadSlide` and `beadSettle` (the strand), `words` (a bead's
name, verse or cue changing), `decadeTurn` (painting, kicker and title
crossfading to the next mystery), `chrome`, `panel` (a reader or tray
arriving), `settle` (a press or toggle landing), `crossfade` (content
changing in place), `choice` (a choice pill's lit segment and its note
changing — `ease(0.25)`), `pageFadeOut`/`pageFadeIn` (a page put down
and taken up in place — a prayer in the pray-along, a topic, a prayer
card under Reduce Motion — with `pageFadeGap` between), and
`ease(_:)`/`travel(_:)` — the design system's
cubic-bezier curves the missal and office readers use. Springs settle:
the named ones damp at 0.74–0.86 and any other at 0.7 or more, so they
barely overshoot. Only a celebration bounces — the milestone card and
the seal's check on the completion screen, the consecration's
completion, the streak widget's flame (damping 0.5–0.65); nothing a
person uses to pray does. The two press styles (`SacredCardButtonStyle`,
`GoldCTAButtonStyle`) share one beat, and bare glyphs — the header's
glass, a month arrow, a tab — take `QuietGlyphButtonStyle` so no chrome
tap feels dead. A segment of a Rosary choice's pill is not a bare
glyph: it takes `SacredCardButtonStyle`, since half the pill dipping to
0.9 read as a jolt under the thumb.

Four rules, learned the hard way:

- **Words that change crossfade in place.** A `Text` whose value changes
  gets `.contentTransition(.opacity)` (or `.numericText()` for a count,
  which rolls its digits) under an `.animation(Motion.crossfade, value:)`.
  Re-identifying a block with `.id()` to fade it is wrong inside a
  `VStack`: the old and new blocks are laid out *together* for the
  length of the transition, and the foot stands twice as tall for half
  a second. The exception is a **block of several lines that changes
  wholesale** — a bead's verse — where `contentTransition` re-wraps the
  lines as they fade and nothing can be read until it is over: that
  block is one view identified by what it shows, crossfading inside a
  `ZStack` slot with nothing laid out beneath it, so its height can
  change without moving anything.
- **Exclusive branches share a slot.** Two views that replace each other
  (`if loading … else …`, a `switch` over states, browse ⇄ results) are
  wrapped in a `ZStack` with `.transition(.opacity)` on each branch and
  `.animation(…, value:)` on the stack, so they crossfade over each
  other. A `@ViewBuilder` branch that emits *several* views must be
  wrapped in its own `VStack` inside the slot, or the `ZStack` stacks
  its sections on top of one another (Explore did this once).
- **A tab turns through the ground, never across it.** `ContentView`'s
  `tabTurn` fades the leaving page out fast and the arriving page in a
  beat later (with a 6pt rise), over `AppColors.appGradient` laid
  *inside* the NavigationStack: while neither page is opaque the
  stack's own white background shows through, and a crossfade of two
  full pages ghosted one through the other. **Never fade a view that
  holds its own NavigationStack** — its white ground blends to grey;
  the Consecration tab arrives whole under a veil of the gradient that
  lifts (`consecrationArrivals`) instead.
- **Reduce Motion is honoured** at every scripted sequence (the completion
  seal, the rail's descent, a lit line's crossfade) and every drift: scale, blur and offset
  fall away, timings shorten, crossfades remain. (The
  completion screen's `MilestoneCelebrationCard` still ignores Reduce
  Motion; it is the one to fix.)

The player's motion: the rail slides a bead at a time on
`Motion.beadSlide` as the voice, Back, Next or a tap moves the hand, the
ring passing from the bead leaving the hand to the one arriving. The
decade turning — the one move where the rail itself stays put, since the
Glory Be is said on the next decade's Our Father bead — sends a ripple out
from the bead under the hand (`DecadeTurnRipple`). The prayer's words
change on `Motion.words`, and a lit line passes on `Motion.crossfade`
(none under Reduce Motion).

**Verify motion with a recording, not screenshots**: `Tools/MotionSheet`
lays a simulator recording out as a contact sheet of timestamped frames.
Single screenshots run at three or four a second and miss a 0.3s
transition entirely.

### Lines and Edges

- **Every hairline is `AppLine.hairline`** (`DesignSystem/Theme.swift`):
  two device pixels, whatever the screen's scale. The app once drew its
  card borders and rules at `0.5` — a pixel and a half on a 3× screen,
  which can never sit on the pixel grid: it straddled two rows at half
  strength and swelled wherever a rounded corner's curve flattened into
  the edge, so a card's border read thick at its corners and faint along
  its sides. Never write `lineWidth: 0.5` or `frame(height: 0.5)` for a
  rule or a border. A stroke that is part of a *drawing* rather than a
  rule — the tooled frame on a book's cloth (`BookCover`), the pendant
  cross's metalwork (`PendantCrossView`), the rim of Explore's small
  arched paintings — is drawn at the weight the drawing needs (0.6–0.8).
- **A pushed page's scroll runs to the screen's foot.** `topChromeFade`
  (`DesignSystem/SacredComponents.swift`) dissolves the scroll under the
  Back capsule with a mask, and the mask ignores the bottom safe area:
  sized to the safe area, it once cut every page that uses it off in a
  hard line above the home indicator, a title or a gold button halved
  over a flat band.
- **Every `.sheet` carries a `.presentationBackground`**:
  `AppColors.backgroundDeep` through `.sheetGround()` and on the
  players' sheets, `AppColors.background` elsewhere. A sheet's own container is the
  system's white; the content's dark ground is clipped by the same
  rounded rim, and at that rim's anti-aliased edge the white shows
  through as a hairline around the top of every tray. The background
  goes on the sheet's content view, beside its detents. Under a short
  sheet the gradient ends before the glass does, and a lighter
  `background` showed beneath it as a band of another blue (Abraham, 17
  Nov 2026), so the gradient's own deep end is the ground there.
- **Every `.sheet` and `.fullScreenCover` carries
  `.dynamicTypeSize(...DynamicTypeSize.appMaximum)`** on its content,
  beside its background. A presentation takes its text size from the
  phone rather than from the root, so without it a sheet opened at an
  accessibility size drew at AX5 over a page drawn at `.xLarge`.
- **Every sheet is set in one grammar** (`DesignSystem/SheetChrome.swift`,
  taken from the consecration day's index, which read well where the
  others did not): `.sheetGround()` — the page gradient, the system drag
  indicator (never a grabber drawn by hand), and the background above —
  then `SheetHeader`, a gold kicker over the Cinzel title with room under
  the indicator (the kicker says where or when, the title what), then
  ruled `SheetRow`s: glyph, name, italic line, and at the trailing edge a
  caret, a check, a small tracked state (HERE, QUICK TAP, PLAYING) or the
  row's own control. The current or chosen row is lit on a faint wash of
  gold; no filled card stands around the rows. Groups take
  `SheetSectionLabel`, explanations `SheetNote`, header acts
  `SheetHeaderAction` (DONE, CLOSE, CANCEL — never a ✕ in a disc). A sheet
  that is something other than a list — the month grids, the journal and
  feedback forms, the reading and footnote pages, the share card, the
  now-playing transport — keeps its own body and takes the ground and the
  header only. The chant's score sheet is the one exception to the
  header: it opens on the chant's own painting with the title over it
  and DONE on a dark capsule (`ChantScoreSheet`, see The Chant Library).
  The Missal's one-time layout question keeps its indicator hidden,
  because it cannot be dragged away and a grabber would say it could.

### Visual Style
- Dark, contemplative theme on the page gradient (`AppColors.appGradient`)
- The app declares itself dark (`UIUserInterfaceStyle`, set as
  `INFOPLIST_KEY_UIUserInterfaceStyle = Dark` in the target's build
  settings), so the system's own chrome — the status bar, keyboards,
  alerts and dialogs, pickers and menus, a sheet's system parts, the
  launch screen — is dark whatever the phone's own appearance; all
  three themes are dark, and a phone set to Light once styled that
  chrome for a light app over dark pages
- Gold accents for sacred/important elements; one filled gold act per screen
- Ruled ledgers and 16pt hairline outlines at `gold@0.24` on the bare
  page — filled card surfaces only where a section above says so (the
  Chapel's sections, its arrange rows and tray — see The Chapel Tab —
  and the chant's play disc)
- Heroes and plates dissolve to clear, never to a flat slab
- Minimalist, distraction-free UI for prayer focus

## Technical Notes

- **Minimum iOS:** 17.0 (uses `@Observable`); newer APIs are gated behind
  `#available`. Building needs Xcode 26 (Swift 6.2 toolchain:
  `@concurrent`, approachable concurrency).
- **Framework:** SwiftUI throughout; the one UIKit view is the system mail
  composer (`MailComposeSheet` in the feedback form). UIKit is imported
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
  mysteries' page), `novena/<id>`, `missal/today`, `prayer/<id>` (or `prayers/<id>`)
  (`angelus` as the bell opens it; an unknown prayer stays Home),
  `record`, `office/now`, `consecration/today` (the tab), `chant` (the
  Chant Library) and `chant/<id>` (that chant's page over the library;
  an unknown chant opens the library; the O Antiphons' In-App Event).
  `home` and any
  other path is Home. Over a prayer or its completion screen
  (`AppRoute.isPrayerUnderWay`), a consecration day, or any sheet (an
  editor's words live only while it is up), a link only brings the app
  forward, as the Angelus notification does. There are no universal links.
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
  page (top, foot, learning, not found), the one search's results for
  "salve" opened from Prayers and from Chant, Your Chants with its
  shelves full, empty and at its foot, the chant score sheet with and
  without its player, on a fixed day, and a sung set's page (an
  occasion at rest, sung and at `.xLarge`, the reader's own set full and
  empty, a set that is gone)) from fixed data
  with swift-snapshot-testing (the
  test target's one package; the app has none) and compares them with
  the PNGs in `__Snapshots__/`, in the same `xcodebuild test`.
  `ScreenSnapshot.assertScreen` is the one way to draw one: an iPhone 17
  Pro frame, Candlelit, the look's settings at their defaults, the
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
  painting) and `FocalFill` (one crop rule for every size)
- Meditation narration audio (presigned URLs, ~24h; the set says when they
  die in `audio_expires_at`, and `GET /meditations/:id/audio` re-signs one)
- The spoken Rosary's and the Prayer Book's recordings, per voice (`GET /rosary/audio`)
- The narration voices, the server's default first (`GET /voices`)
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
  fruits (`Data/MysteryData.swift`). The server has `GET /mysteries`, but
  the app does not call it.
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
  page of sheet music is fetched when it is drawn. Settings → Offline
  says how far it has gone ("Chants: 41 of 104 saved", "All chants
  saved", `ChantsSavedLine`), and Save for Offline fetches every chant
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

**On device:**
- Preferences, favorites and the resume snapshot (UserDefaults)
- Prayer sessions, journal entries, consecration and reading progress
  (SwiftData). None of it is synced; the one thing that leaves the
  device is the anonymous completion below.
- Downloaded sets, audio, and set paintings (Application Support, excluded
  from iCloud backup). Paintings are `images/set_<id>_<hash>.jpg`, so a
  replaced painting is a missing file, never a HEAD; a library downloaded
  before paintings existed is not made stale — Download again fetches only
  what is absent

> A companion Phoenix web app owns the meditation content so it can be updated
> without an app release. Anything the user must be able to pray without a
> connection is bundled instead.

### Design Principles
- **Build for flexibility:** Even though Luminous mysteries aren't in the default schedule, data models and UI should support all five categories (the Seven Sorrows included) equally. Schedule logic should be configurable, not hardcoded.
- **Separation of concerns:** Keep schedule/calendar logic in `ScheduleService`, which holds both weekly schedules and is the one place feast-day overrides would go.
- **Content-driven:** Mystery data (titles, scriptures, meditations) should be stored as data files, not hardcoded in views.

## Content Requirements

> **Note:** Meditation sets and their narration are managed in the web app and served by the API; everything under "Bundled in the app" above ships in the app. The Prayer Book's words and the chant library are the server's, with a starting copy in the app, and the chants' recordings and scores are fetched to the phone.

### Meditation Content Structure (from API)
- **Sets:** five meditations each (seven for the Seven Sorrows), in all
  five categories. As of Sept 2026 there are 23: Joyful 6, Sorrowful 5,
  Glorious 5, Luminous 4, Seven Sorrows 3.
- **Labels (live in API):** Each meditation set carries a `labels: [String]` array. The controlled vocabulary lives in the web app (`LumenViae.Rosary.Labels`) and is currently Intentions, Saints, Scriptural, Contemplative, Considerations. The iOS picker builds its multi-select filter chips from these and groups unfiltered browsing by each set's *first* label, so order labels primary-first. If a set arrives without `labels`, the picker gracefully falls back to a flat list. Favorites are on-device (not API).
- **Label wording is a display concern:** filtering and grouping match the raw API string, but the picker renders labels through `MeditationLabel.displayName` (`Models/MeditationSet.swift`). "Considerations" currently shows as **Reflections**, "Contemplative" as **Inside the Scene** (the bare adjective could not be told from Reflections), and "Scriptural" as **Gospel**, so that one thing on a mysteries' page is called Scriptural: the Scriptural Rosary above the sets. Rename in that map, not in the database; Explore's search matches both words.

### API Endpoints (as implemented in `APIService`)
```
GET /mysteries[?category=]              # Implemented but unused — mysteries are bundled
GET /meditation-sets?category=:category # [MeditationSetSummary] for a category
GET /meditation-sets/:id                # Full MeditationSet with meditations + audio_expires_at
GET /meditations/:id/audio[?voice=]     # Freshly signed narration URL + voice + expires_at
GET /voices                             # [NarrationVoice], default first
GET /rosary/audio[?voice=][&include=]   # Recorded prayers: the spoken Rosary's (prayers, announcements, verses), the Prayer Book's (include=book) and the Consecration's readings (include=consecration)
POST /completions                       # { meditation_set_id, prayed_aloud } — a finished set's Rosary
GET /v2/prayer-book                     # JSON:API; bare: version, updated_at; ?fields[prayer_book]=…,prayers,chapters
GET /v2/chant-library                   # JSON:API; bare: version, updated_at; ?fields[chant_library]=…,groups,chants
```
**The completion is the app's one write, and it is not nothing.** When a
meditation set's Rosary is finished, `recordCompletion` posts the set id
and whether it was said aloud (`prayed_aloud`, true unless a set with no
recording was read as text; the Privacy Policy says "whether it was said
aloud"). The server stores it with the time, a
city/region/country looked up from the request's IP through a third-party
service, and the IP truncated to /24 — no account, device or install
identifier (the backend's `docs/COMPLETION_ANALYTICS.md`). The Scriptural
Rosary, the Audio Rosary and the Guided Rosary never post, and the
Privacy Policy names all three. The privacy manifest
(`PrivacyInfo.xcprivacy`: Product Interaction and Coarse Location, not
linked, not tracking, for Analytics) and the in-app Privacy Policy
(`PrivacyPolicySheet` in `Views/Account/AccountView.swift`, "What Reaches
Us") say so, and App Store Connect's App Privacy answers must match them —
keep the three in step with any change to what is sent.
The spoken Rosary (`SimpleRosary.praysAloud`: every Rosary, but for a set
with no recording) says every prayer aloud and moves the beads with the
voice, in both players. `SpokenRosaryScript` (Models/SpokenRosary)
builds the script, pure; `SpokenRosaryPlayer` walks it and takes track
navigation while it runs, so the screens' own narration loading stands
aside; `RosaryAudioPack` saves each voice's clips under
OfflineContent/rosary/<voice>/ by the server's hashed file names, so a
reworded prayer is a new file and the pack prays offline once fetched.
The words must stay the server's: the prayer text in `RosaryPrayers` is
copied in `LumenViae.Rosary.PrayerAudio`, and the verses reach the server
as `Tools/ScripturalRosary/scriptural_rosary.json` - change both together.
The manifest's clips may carry timed `lines` (`TimedLine`), decoded
leniently so a malformed list leaves the clip untimed rather than failing
the manifest; a meditation's timings come from
`POST /api/v2/meditations/audio`, fetched beside the voice and handed to
the player (`refreshMeditationTimings`). While the opening and closing
prayers are said, the mystery's painting steps back under a deeper veil
(`OneRosaryPendantVeil`) and the pendant is drawn at the rail's head;
`PendantPlace` on each script segment says where on it the voice is, and
the Lock Screen shows the cross, rendered once. After the last Amen the
Rosary ends on the closing prayers, AMEN beckoning, and goes to its
completion screen by itself a breath later. While the voice says
the opening prayers, or waits on its recordings, it holds the hand
(`voiceHoldsHand`): only Back and Next, the pill and the Lock Screen move
the Rosary. On arrival PRAY is the word to begin, and the voice begins.
The script's order is the server's (`PrayerAudio.script/3`), and the
recorded prayer ids are twelve: the Rosary's eight plus
`act_of_contrition`, `sorrows_closing_prayer`, `memorare` and
`st_michael_prayer`. The Seven Sorrows are the Servite chaplet: Sign of
the Cross and Act of Contrition; per sorrow the announcement ("The First
Sorrow of Mary: The Prophecy of Simeon"), meditation or verses, Our
Father, seven Hail Marys and a Glory Be with no Fatima Prayer (the rail's
Glory Be bead and the words say so on screen too); then three
Hail Marys "in honor of her tears", `sorrows_closing_prayer` and the Sign
of the Cross. The four Rosaries may add `RosaryClosingExtra`s after
`rosary_closing_prayer`, off by default and chosen in Settings (After the
Rosary) or in a Rosary's own page's Voice & speed sheet
(`UserSettings.prayForHolyFather`, `prayMemorare`,
`praySaintMichael`), always said in this order: for the Pope's
intentions (Our Father, Hail Mary, Glory Be, captioned "For the Pope's
intentions"; the switch's line says what the intentions are, and the
Memorare's quotes its first words), Memorare,
Saint Michael; never in the chaplet. `OfflineContentService.downloadAll`
also fills the pack for the chosen voice (`SpokenRosaryScript.everyClip()`),
best-effort, so the first spoken Rosary prays offline. The pack reuses its
saved manifest while the links have more than five minutes to live and
refetches before downloading once they do not; offline it says what is on
disk, and with nothing saved in the chosen voice it says the Rosary in a
voice it has (the default first) rather than not at all, as a meditation
saved in another voice plays before silence. A meditation that will not
load is given the silent player's two fallbacks before it is passed over
(`SpokenRosaryHost.spokenMeditationFallbackURL`): a fresh link, then a copy
saved in another voice. A recording broken off by an interruption is taken
back on its next play - to its first word when it is under a minute (a
prayer, a verse), five seconds otherwise - and resume after an interruption
reads whether playback is wanted now, so a recording heard to its end never
comes back. While the spoken Rosary owns track navigation it also takes
Lock Screen and headphone play and pause, and headphones pulled out
(`setTrackNavigation(onTransport:)`), and a stream that fails part-way is
passed over (`onFail`). A move of the hand, a prayer step or a Lock Screen
arrow while the voice goes on is said once, for the place it came to
(`SpokenRosaryPlayer.sayCurrentSoon`), and counts as the Rosary going on
from that moment, so a pause right after it holds; the recording it
replaces, still sounding while the next is found, is never taken as the
new prayer's end. Walked back across a decade's end - two moves in one
turn - the Glory Be was once cut off after a breath, and a meditation
stepped onto while its link was fetched was cut off two seconds in, when
the announcement before it ended. Resume keeps the script step (`SpokenStep` on `InProgressPrayer`,
kept current through `SpokenRosaryHost.spokenRosaryReached`), used only if
the rebuilt script still has that prayer at that place, and only while
the hand still stands on the mystery and bead the snapshot was saved at:
taken up after the hand had moved on, the voice would carry it back there. Completions post
`prayed_aloud` (`POST /completions`).
A debug build takes `LUMEN_VIAE_API_BASE_URL` to try an undeployed server;
it redirects `APIService` only, since `OfficeAPIService` hard-codes
production.
Meditation audio arrives as `narrations` (one per voice) plus the legacy
`audio_url` on each meditation; the prayer flow asks `/meditations/:id/audio`
for a fresh one only once the set's have expired or a load has failed. Errors come in one envelope,
`{ "error": { "code", "message", "details"? } }` — `APIService.send` decides on
the status code and carries `code` on `APIError.serverError`. There is no
journal endpoint and none is planned — journal entries are local.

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
`search` (or `search:prayers`, `search:chant`, led by that page's kind)
opens the one search, and `SIMCTL_CHILD_LUMEN_VIAE_SEARCH=<words>` types
words into it with the keyboard up: a simulator tap cannot type into the
search field, so walks of search use these.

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
`Tools/dev test`, which uses its own simulator ("LumenViae Dev"), never
the booted one. Fix a new `Tools/dev lint` error rather than baselining
it. Every tool is listed in `Tools/README.md`.

Releases go through `Tools/dev asc` (`Tools/AppStore/README.md`). Every
change it makes is a dry run without `--confirm`. Keep the version
current: at the start of release work run `Tools/dev asc versioning` and
apply what it lists. A build number is yours to raise, but ask Abraham
which number a new marketing version takes. Never run `asc submit
--confirm` without his yes in chat for that version.
