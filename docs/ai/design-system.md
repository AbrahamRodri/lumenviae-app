# Design system

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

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
  Both can be held to copy, a paragraph or a stanza at a time; the book
  readers' own passages are tapped instead, and `DropCapText(copiesWhole:)`
  gives a hold the paragraph with its first letter.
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
  the words begin at 38 percent, the rail is three
  beads, the words' trailing inset is 80 rather than 104, clear of the decade's numeral,
  and the Text sheet opens as tall as its rows measure (`OptionsSheet`).
  **Only the words grow there.** The player's furniture keeps the app's
  ceiling through `keepsChromeSize()` (`Typography.swift`): the pill and
  the header's buttons, the title, the place and the step over the words,
  Back, play and Next, the row of glyphs under them, and the Scriptural
  Rosary's verse reference and footnote under the words, all as at
  `.xLarge` (Abraham, 21 Dec 2026: "some things even on larger fonts need
  to just stay smaller to not make things weirder"). Any other page that
  is ever let past `appMaximum` puts the same modifier on its titles,
  labels, pills and controls, never a size of its own. Elsewhere:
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
mark, the in-app splash, the website, the completion screen (`LogoMark`,
the designer's own paths, so the arch can draw itself; a test holds it to
`LaunchMark`), and the four alternate icons in
the same mark on other grounds (`AppIconMarianBlue`, `AppIconMidnight`,
`AppIconSorrowful`, `AppIconVellum`, named in
`ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`), each with a 180px
`icon-preview-*` for the picker. The art is the designer's, final: it is
copied in, never redrawn or recoloured. A fifth alternate,
`AppIconGilded`, is in the binary only for an App Store Product Page
Optimization test against the painting (Abraham, 16 Nov 2026): the
picker never offers it, and the launch reset that puts any other
alternate back leaves it alone (`appApp.storeTestIcons`), since a
reader who installs from the test's page arrives with it set. A sixth,
`AppIconNativity` (Abraham, 17 Dec 2026), is the arch and star in the
logo's flat gold with a soft glow, centred over the top of the Nativity
(`joyful_nativity`: the angels above the arch, the Child at its foot).
It is the one alternate the picker offers, beside the painted Madonna
("in the app allow users to switch between the two"), and it is meant
for a Product Page test against her. It is named in `appApp.storeTestIcons` too, so a
reader who arrives from the test's page keeps it whatever becomes of
the picker. It was drawn from the logo's own paths, with the glow he
chose; the four grounds are no longer offered, their `icon-preview-*`
are unused until they are, and a device left on one is put back
(`appApp.keepsAlternateIcon`). The Gothic, Monstrance and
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
every page-level act and named nothing; it leads none now (the tab bar's
Pray medallion, which kept it, gave its place to the Routine tab). The `OrnamentDivider`'s centre cross is an
ornament, not a control, and stays; `lv-lozenge` is its diamond stud,
for a flourish set beside a word, and means nothing (nothing wears it now).

Settings and the pages behind it keep to the glyphs other apps use
(`ph-gear-six`, `ph-palette`, `ph-hands-praying`, `ph-bell`, `ph-globe`,
`ph-cloud`, `ph-info`, `ph-question`, `ph-envelope-simple`,
`ph-lock-simple`, `ph-book-open`; Abraham, 24 Dec 2026: "some are custom
and weird keep standards where possible"), so The Rosary's row there wears
joined hands, not `lv-rosary`. The voice keeps `lv-voice` ("the voice one
is fine").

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
  page's door back to the book, What's New);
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
completion screen's mark, a reader's fades) times itself with literal
curves, as about a hundred call sites do. `Stillness` is the quiet
before a prayer said aloud begins: `risesFromStillness(.ground)` and
`(.page)` fade a prayer's painting and then its page up as it opens,
opacity only, and `Stillness.voiceAfter` is when the first word may come.
The named motions:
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
barely overshoot. Only a celebration bounces — the star of the mark on
the completion screen, the consecration's
completion, the streak widget's flame (damping 0.5–0.65); nothing a
person uses to pray does. The two press styles (`SacredCardButtonStyle`,
`GoldCTAButtonStyle`) share one beat, and bare glyphs — the header's
glass, a month arrow, a tab — take `QuietGlyphButtonStyle` so no chrome
tap feels dead.

Five rules, learned the hard way:

- **A painting answers the hand** (`PaintingDepth.swift`). A painted card
  opens into its page: `.paintingDoor(_:)` on the card, the door passed to
  the router's `from:`, and the page grows out of the card and goes back
  into it (iOS 18 and later, not under Reduce Motion). A page opened any
  other way is pushed as before. Never on a page where a prayer is under
  way: pulling such a page down closes it. A page's painting takes
  `.paintingAnswersHand(height:)`: pulled down it grows from its foot,
  scrolled it lags the words. The card is clipped to a rounded rectangle
  (`cornerRadius`, 16 by default) at rest as well as in the zoom; Home's
  featured arch passes `cornerRadius: nil`, because the clip cut its halo
  in a straight line level with the apex.
- **A line shared as a picture** (`LineShareSheet`, `ShareLines`): one
  sentence on its painting, from the More menus of the Rosary's players and
  the pray-along page. A sentence too long is left out, never cut.
- **What is on its way stands empty in its own shape.** A painting, a
  shelf or a page still travelling is the card already there, empty,
  breathing a little light (`LoadingPlate`, `LoadingCard`,
  `LoadingLines`; `Motion.loadingBreath`, still under Reduce Motion and
  in snapshots), and what comes fades in once over it
  (`Motion.paintingArrives`) with no drift, since nothing moves. Never a
  stand-in painting that another replaces: the meditation shelf once
  stood the mysteries' painting under each set's own, and the swap read
  as a mistake (Abraham, 16 Dec 2026: "i like the look where the card is
  there already but like loading empty"). The stand-in painting is only
  for a picture that cannot come (offline). A spinner is left for a
  control that waits (a play button) and for a download that says what
  it is fetching.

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
  screen's, the rail's descent, a lit line's crossfade) and every drift: scale, blur and offset
  fall away, timings shorten, crossfades remain.

The player's motion: the rail slides a bead at a time on
`Motion.beadSlide` as the voice, Back, Next or a tap moves the hand, the
ring passing from the bead leaving the hand to the one arriving. The
decade turning — the one move where the rail itself stays put, since the
Glory Be is said on the next decade's Our Father bead — sends a ripple out
from the bead under the hand (`DecadeTurnRipple`). The prayer's words
change on `Motion.words`, and a lit line passes on `Motion.crossfade`
(none under Reduce Motion).

**Touch and sound** (Dec 2026, "the small details that make it feel
premium"). The gold act gives a soft touch as it goes down
(`GoldCTAButtonStyle`). Anything kept, from whichever door, gives one
touch, watched once at the root (`Touch.swift`, `keepingTouch()`: a set
pinned, a prayer's ribbon, a chant kept, the library's download
finished), and a reflection saved gives a success. The beads' touch is one
rule for both players (`RosaryTouch`): a bead the lightest tick, the
decade's last Hail Mary a little firmer, the decade turning heavier. The
voice is never cut by a hand: a pause lets it down over 0.18s
(`AudioService.pauseGently`), the speaker eases it out and back, and a
resume partway through a recording brings it up over 0.28s; a meditation
left paused for a minute or more is taken up at the start of its line
(`TimedLine.resumeTime`). While the voice prays untouched for 8 seconds,
the player's pill, speaker and foot rest at 0.22 opacity, still tappable,
and any touch wakes them (`RestingChrome.swift`, `ChromeRest`; never under
VoiceOver, a sheet or the reader). A title on two lines breaks near its
middle (`BalancedText`): the player's title and the shelf's tiles.

**Verify motion with a recording, not screenshots**: `Tools/MotionSheet`
lays a simulator recording out as a contact sheet of timestamped frames.
Single screenshots run at three or four a second and miss a 0.3s
transition entirely.

**A page that moves by itself goes through `ScrollDriver`**
(`DesignSystem/ScrollDriver.swift`), not a `scrollTo` under an animation
of its own. The page owns a driver, puts `scrollDriven(by:)` on its
ScrollView, `scrollDrivenContent()` on the one (not lazy) stack inside it
and `scrollUnit(_:)` on each line or paragraph, then asks for a named
behaviour from `ScrollMotion.swift`: `follow(.reading, clock:place:)` for
a page that follows a voice, `go(to:)` for one travel, `jump(to:)` for
none. Once a frame the driver steps a spring that never bounces
(`ScrollChase`, pure and unit tested) and sets the page there, so the
page keeps its speed when the target changes (the next line lighting, a
long paragraph being read down), stops with the voice, never leaves the
page, and reaches a far place (more than the rule's `snapBeyond`
windows away, three for reading) by fading out, being set there unseen
and fading in (`isFading`, drawn by `scrollDrivenContent()` with
`Motion.pageFadeOut` and `pageFadeIn`), never by a jump in plain sight. The voice's time comes from
`PlaybackClock` (the chant's clock, shared): the player reports twice a
second and the clock carries the time between reports, so the target
moves every frame. The page is set whenever it is a tenth of a point
from the chase (`ScrollWritten`), so a target that creeps from rest still
takes it along; the driver's link drops to ten frames a second after a
second of stillness, rests while the page is off screen and goes on when
it is come back to. The frame that leaves that idle pace steps the
chase by one frame, not the idle interval (`ScrollDriver.interval`), or
every move begins with a jump. A finger takes the page at once and the voice has it
back the preset's wait after the page comes to rest (`ScrollYield`; the
driver's `isYielding` is the only thing a view may watch). Reduce Motion
is built in: the page is set, never glided, and a unit taller than the
window is set down in fiftieths. Built 21 Dec 2026 as the core only; the
screens move onto it one at a time, so most still scroll their own way.
On it so far: the meditation page (`MeditationReaderView`) and the
Prayer Book's pray-along page (`PrayAlongView`). A page whose content the
driver holds no longer returns to its top by changing the content's
`.id`: ask `driver.jump(to: .top)`. A page that follows a voice does not
follow while VoiceOver is on. While a follow has nothing to follow (no
recording yet, or the voice not yet on the page's words) the chase stays
with the page, so a place the page was put at meanwhile is where the
follow begins.
**One travel to a section, everywhere**: `proxy.go(to:)`
(`ScrollMotion.swift`, on `ScrollViewProxy`) is how a page goes to a
named place when a strip, a contents row or a bookmark is tapped: the
Missal's and the Office's parts, the Chant Library's shelves and its
browse sheet, a book's earlier chapters, a lesson's parts, a bookmark in
the two book readers, Explore's results returning to the top. It takes
0.45 s on `Motion.travel`, rests the place at the top (`ScrollGoTo
.section`; `.item` centres), and with Reduce Motion sets the page there.
Where a page is moved by a `scrollPosition(id:)` binding, wrap the write
in `withAnimation(ScrollGoTo.section.animation)`. Do not write a
duration or a curve for such a travel at the call site. (The archived
Chapel's fold to its list keeps `Motion.chrome`: it moves with the mode's
own change.)

**A strip keeps its lit name in view one way**: `proxy.keepLit(id)`
(the same file) is how a sideways strip of names follows its lit one:
the Missal's and the Office's rail (`at: .leading`, so the names still
to come show beside it), the chant picker's sections and In Scripture's
tabs (centred). One glide, `Motion.follow`, and with Reduce Motion the
strip is set there. Do not write `withAnimation { proxy.scrollTo }` on a
strip.

To see it: a debug build launched with
`SIMCTL_CHILD_LUMEN_VIAE_SCROLL_LAB=1` opens a lab page (`ScrollLab`)
with a long text and a clock like the player's, and `-LVScrollTrace YES`
writes one row a frame (time, target, offset, speed, state) to
`scroll-trace.csv` in the app's temporary folder.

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
- **Every sheet is set in one grammar** (`DesignSystem/SheetChrome.swift`;
  redrawn 24 Dec 2026, Abraham: "polish and improve all the menus and
  slide ups for settings all over to be nicer more professional", then
  "closer to older colors"): laid out as Settings is, in the sheets' own
  gold on dark, never Settings' filled grey cards. `.sheetGround()` (the
  page gradient, the system drag indicator, never a grabber drawn by
  hand, and the background above), then `SheetHeader`, the Cinzel title
  with Done level with it. A kicker over the title only where it says
  what the title cannot ("Add chants to" over a set's name).
  - Rows stand on a `SheetGroup`: a gold hairline round them, no fill,
    gold rules between. A `SheetRow` is one line, its name and a check, a
    switch, a caret or a state (Here, Today); a second line only where
    the name does not say what the row does. The chosen or current row is
    lit on a faint wash of gold. A row that leads somewhere may carry a
    glyph; a choice or a switch does not. A book's contents, a long
    index, may stand on the ground without a card.
  - A choice of two or three words, or of short steps, is one track,
    `SheetSegments`, the chosen one filled in gold; longer names are
    `SheetChoiceRow`s.
  - A sheet that sets options is an `OptionsSheet`: it opens as tall as
    what it holds and scrolls past the glass, so its host sets no detent.
  - Words are in plain case at 14 points or more, never small tracked
    capitals: `SheetSectionLabel` over a group, `SheetNote` under it (only
    for what the rows cannot say), `SheetHeaderAction` (Done, Close,
    Cancel; never a ✕ in a disc).

  A sheet's title capitalises every word, as most titles do ("Voice &
  Speed", "Text Options", "Sleep Timer"; Abraham, 21 Dec 2026); the row
  or button that opens it keeps a row's plain case ("Pray for" opens
  "Pray For"). A title that is a question stays a sentence. A sheet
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
