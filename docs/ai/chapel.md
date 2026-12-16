# The Chapel tab (archived)

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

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
`StreakMilestone.title`; the completion screen sets the blessing, which
says what the Church calls it, under "9 DAYS IN A ROW"). The forms are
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
