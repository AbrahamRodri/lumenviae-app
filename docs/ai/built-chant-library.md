# Built: the Chant Library

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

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
  the app's one search with chants leading. Behind the head stands
  **today's chant** (`TabHeadPainting`, `ChantTodayHero`, design C1
  of the Dec 2026 round, Abraham's pick): the day's painting, full
  width at 0.62, beginning under the title and dissolving in from its top
  edge and out toward the tiles, its subject landed a fixed depth into it
  from `TabHeadPainting.faces` (Prayers' hours and the Consecration's
  periods too), so a face stands below the title and never behind it
  (Abraham, 1 Jan 2027). It rises with the page one for one and never
  eases, and the tab arrives with a fade alone, not the other tabs' rise,
  so the painting never slides up as the tab is tapped. Over its foot
  TODAY, the chant's Latin name with an outlined arrow circle on its
  first line, and one italic line saying why today. The whole is one
  door to the chant's page; nothing plays there (Abraham, 21 Dec 2026:
  "i should take you into a regular chant page not play there"). The
  chant is `ChantOfTheDay`: on a feast the library sings for
  (`ChantLibraryData.feasts`, by the calendar day) the feast's chant and
  name, on the seven O days the chant's own `detail` (the feast's name
  only says the Latin title again); on any other day the first chant of
  the weekday's devotion (`ChantWeekday`, by the prayer day, which turns
  at four) and its headline ("Wednesdays honor St Joseph"). The month
  dedications are not drawn. Then six tiles, two by three — the chant
  sounding or sung last (never today's chant unless it is sounding, so
  the first screen names no chant twice; until anything has been,
  Learned, or tonight's song to Mary while learning is put away), Your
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
  Nothing on it stands behind VIEW ALL (the "Chant shelves and prayer
  cards" pick, Oct 2026): the sections close the page as All Topics close
  the Prayers page, where they once waited behind BROWSE ALL 104 CHANTS,
  and Songs to Mary and Sung sets had VIEW ALL doors.

  **All Chants is read by what is being prayed** (Dec 2026; Abraham: "a
  lot of the chants seem to be more for the mass"). The server's
  document still files the chants as the Parish Book of Chant does
  (`ChantCatalog.groups`, which the Mass of the Angels and a chant's
  fallback painting still read), but the page, a shelf's address
  (`.chantBrowse(.group(id))`) and the Add a chant sheet read
  `ChantCatalog.shelves` (`Data/ChantShelves.swift`,
  `ChantLibraryData.shelfPlans`): To Our Lady, The Blessed Sacrament, To
  Our Lord, The Holy Spirit, Praise and Thanksgiving, Angels and Saints,
  Advent and Christmas, Lent and Holy Week, Easter, Litanies, The Rosary
  in Latin, and From the Mass, which holds every Mass chant (the
  sprinkling, both Masses, the Creed, the Dies Irae) and nothing else.
  A plan's run is chants named one by one, a part of the document (with
  the server's title and note), or a whole section. A chant no plan
  names stands on the shelf that `takes` its section, and an address
  from before (`ourLady`, `seasons`) opens the shelf that took it. Where
  this file says "section" or "the book's twelve sections" of All Chants
  below, read these shelves. The Chant page's Songs to Mary shelf puts
  the season's song first (`ChantLibraryData.songsToMary(on:)`), and its
  square cards show the chant's own name alone on two lines, with SIMPLE
  or SOLEMN on the painting where a work has two melodies (Abraham, 16
  Dec 2026: "i also don't need for example the sub line just have it be
  latin names first if latin song").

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
  the Mass of the Angels, Songs to Mary or one day's sung Mass, from the
  Missal's list of parts (`ChantDoors`) (`.chantBrowse(ChantBrowseScope)`,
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

  **A set's page** (`ChantSetPage`) works as a playlist does (Jan 2027;
  Abraham on sets of chants: "not intuitive. It just doesn't feel like
  standard ... more like of a experience"). It is one component for every
  set: the set's painting (an occasion's own, else the first chant's) run
  up under the bar and dissolving into the page, rising with the scroll;
  on its foot the name and "7 chants · 53 min" ("Nothing in it yet" while
  it holds no chant), centred; one gold PLAY, which is the set's own Pause
  and Resume once it is under way (`ChantPlayer.pauseOrResume`), and not
  drawn for a set with no chant; then the chants, Latin and length, an
  occasion's numbered and the reader's hung with their paintings, the one
  sounding lit with `ChantSoundingBars`. PLAY begins the set, a tap on a
  row begins it from there, and both open its player. An occasion's
  directions ("The priest offers incense.") are shown nowhere ("i dont
  want to include the parts like 'the priest offers incense'", 1 Jan
  2027): they stay in the data, where a kept copy carries them as notes so
  it is still known for the occasion's own, and `ChantSet.shownItems`
  leaves them out of the page and of what is shared. The Rosary's decade
  says "Sung 5 times" once over its chants. The reader's own pauses and
  notes are shown, in red. The page is a `List`: the reader's own rows are
  held to move and swiped to remove (or to open the chant), as a playlist
  of My Prayers is, and the last row, Add chants or a pause, is a menu of
  the two. A hold on an occasion's chant offers Open the Chant. VoiceOver
  has all of a row's acts (`ChantSetPage.RowAction`). What is used less
  stands out of the way: an occasion's bookmark and the ··· stand in the
  bar, and the ··· (`ChantSetPage.MoreItem`) holds Pause Between Chants,
  the one library-wide switch, and for the reader's own set Share, Rename
  and Delete. A new occasion needs only its data. Before this a row opened
  the chant's page silently, and play there put the set down.
  **The set's player** (`ChantSetPlayer`, design A of four, "A player that
  carries you through") is a full-screen cover over the whole app, opened
  by `AppRouter.showsChantSetPlayer` from a set's page and from the mini
  player whenever a queue is under way (a shelf's Play all too; a chant
  sung alone still opens `ChantView`). The set's name stands over a dash
  for each part (`ChantQueue.parts`: an occasion's blocks, each round one
  of its own, so the Rosary's decades; a set's items; a count past twelve,
  `ChantSetDashes`); under it the chant's painting, name, score following
  the voice and English line, drawn by the chant page's own pieces, with
  "3 of 10" where a chant is sung several times over; then the scrubber,
  the gold play, which holds and takes up the set, and back and on by the
  chant (`ChantPlayer.stepBackInQueue` goes to the chant's top first, past
  its first three seconds). A set changed while it is sung goes on
  as it now stands (`ChantQueue.following`): an item taken out while it
  sounds stays until it ends. A chant's end fades in the next one's page; a
  silence of the reader's shows its words and the time left. The list
  glyph opens the whole set (`ChantSetListSheet`, one line for a chant's
  repeats, `ChantQueue.runs`), a tap going there. It is put away by its
  caret or a pull down, by itself when the queue is gone, and by
  anywhere gone beneath it (a link, the Angelus, a reminder). Turned on
  its side it shows the score large, as the chant's page does. **The occasions**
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
  the tile's shelf lit (`ChantSavedShelf.shown`), and while learning is
  put away no pill and Favourites alone; the shelf as the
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
  it again; the foot counts the set and holds the one Done. Add a pause
  (`ChantPauseSheet`) writes the note in red, sets the six lengths
  (None, 1, 2, 5, 10, 15) on one track, and shows the pause as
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
  folded once), each in the search's one row; a chant found only in its words
  stands after every name that answers. The library's own search page (`ChantSearchView`: Try,
  Refine, the scopes All · Names · Words · Prayers and the filters) and
  the Tonight card at the top of the page were taken out at the CEO's
  word (Oct 2026).

  **The chant's page is Now Playing, on one screen** (`ChantView`,
  `.chant(id:)`; Abraham, 16 Dec 2026: "should not need to scroll rid
  of the credits and the learn should be simple icon"), a painted page
  like an order's or a set's: the chant's own painting
  (`ChantCatalog.painting(for:)`, the library rows' one) hung from the
  top of the glass and dissolving into the page, under a light veil for
  the bar's Back and ⋯; over its foot the Latin name, once, with the
  melody under it only where the chant has more than one
  (`Chant.distinctSetting`); the score, unboxed, the whole window a door
  to `ChantScoreSheet`; one line of English under it, the name's meaning
  at rest (`Chant.secondTitle`, else its detail) and the sung line's
  while it sounds (`NowPlayingLine`: the Latin is set there only for a
  line engraved nowhere, a score whose rows are not known, or a reader
  who chose the Latin alone); the scrubber with its two times; three
  controls, back, the gold play and forward; and one quiet hairline
  capsule of the tools used less (`NowPlayingTools`): repeat, speed
  (1× | ¾×) and Take turns (timed chants only; the cap while Learn is put
  away, `NowPlayingTools.takeTurnsGlyph`, else two arrows passing). The
  sleep timer (`ChantSleepSheet`) and Learn (a cap, lit once learned, a
  bead under it while a practice is under way; `ChantView.learnWords` is
  its VoiceOver) are archived (Abraham, 17 Dec 2026: "get rid of sleep
  time chant and the learning part archive it however make the back and
  fourth the learning logo for now"): `ArchivedPages.chantSleepTimer`
  and `.chantLearning` keep them, the Learned tile and shelf, and Stop
  Learning out, their code, practice and tests kept. The ⋯ holds
  Favourites, Add to a Set and Words (`ChantWordsSheet`), and Stop
  Learning while under way when learning is back (`ChantView.MoreItem`).
  Enlarge the Sheet Music, the prayer it sings, Also Sung, the source and
  the licence left it the same day ("remove all of these"): the score
  opens with a tap, and the credit and the licence stand on the
  library's page and in Sources & Credits.

  **The score sideways** (`ChantSidewaysScore`; Abraham, 17 Dec 2026: "lets
  have a rotated view so that we can show one score line at a time pretty
  big"; he chose design C, the row and the next): on an iPhone, turning
  the phone on its side over a chant's page shows the row being sung
  across the whole width (about twice its upright size), and under it the
  next row fading toward the foot (`ChantScoreWindow.rowAndNext`), so a
  singer reads across the break; no English line. A part keeps one size
  and one window for all its rows (`ChantScoreWindow.sidewaysShare`: two
  usual rows, never less than the tallest), so as a row is sung the score
  glides up to the next (`Motion.decadeTurn`), as upright, and never fades
  (Abraham, 1 Jan 2027: "I want it to scroll"). Back and back, the gold play and on
  (`NowPlayingTransport`, `compact`) stand at rest; while the chant sings
  they leave three seconds after it begins or after a tap, and a tap
  anywhere brings them back (never under VoiceOver). The app stays upright, so the view is a
  full-screen cover drawn a quarter turned (`ChantSideways`), shown and
  put away by the phone's own orientation (`WatchesPhoneTurn`, UIDevice);
  Back while the phone lies on its side keeps it away until the phone is
  upright. An iPad turns itself and never shows it. Once, the first time
  a chant's page opens, `ChantTurnHint` stands in the English line's place
  for four seconds (`chant.sidewaysHintSeen`): a small phone turning on
  its side, "Turn your phone for a larger score"; a tap opens the view,
  for a phone whose rotation is locked. A debug launch with
  `SIMCTL_CHILD_LUMEN_VIAE_SIDEWAYS=left` opens it, for screenshots. Nothing stands below the capsule: the page's
  gaps take up what the phone's height leaves (`ChantView.titleTop`
  gives a short phone a shorter painting), and only where it cannot all
  fit (the largest text on the smallest phone) does `ViewThatFits` fall
  back to a scroll.

  **The score follows the voice** (Abraham, 16 Dec 2026: "highlighting
  of the score and it scrolls auto to follow it", then, of the lit
  phrase in the mock, "no highlighting", and on the card "Follow only,
  nothing lit"). The server names each score part's rows
  (`ChantScorePart.systemEnds`, where each staff-and-words row ends as a
  fraction of the part's height) and the row each timed line's first
  word is engraved on (`ChantLine.system`; nil for a line engraved
  nowhere, as a litany's invocations after the first and a canticle's
  later verses are). `NowPlayingScore` shows whole rows only, from the
  row being sung down, as many as fit two rows' room
  (`ChantScoreWindow`), and glides to the next row as the singing
  reaches it (`Motion.decadeTurn`; a jump under Reduce Motion). Nothing
  is lit or dimmed. A line with no row keeps the row before it
  (`Chant.scorePlace(atLine:)`). A part with no rows (a library kept
  from before they were served) shows its opening, dissolving at the
  foot, as before. The rows and places come from
  `Tools/ChantLines/place` (see its files: `prepare.py` numbers every
  engraved word of every part, a reader gives each line its words,
  `check.py` counts letters against shapes, `build.py` writes
  `Tools/ChantLines/places/`, and `Tools/Chants/generate.py` puts them
  in the document); a chant whose lines change must be placed again,
  and the generator stops until it is.

  The page once stacked twelve controls at one volume — a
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
  all 104 chants are timed, 2,770 lines in all — each file covers its whole
  recording, and its words
  follow the recording where it differs from the app's prayer text (the
  Litany of Loreto's later invocations, the 1909 Litany of St Joseph).
  Verbum Gloriae records many chants in their liturgical form (a song
  to Mary with its versicle, Oremus and collect, an "O" antiphon with the
  whole Magnificat, the Magnificat with an Easter Alleluia round every
  verse). Since Dec 2026 the library keeps the chant alone (Abraham:
  "not just the plain chant ... Cut plain versions on the server"): 27
  recordings are cut by `Tools/Chants/plain.py`, which copies the audio
  between two silences without re-encoding it and writes the cut chant's
  line file; `chants.json`'s `plain` says where, `Tools/Chants/full.json`
  and `Tools/ChantLines/full/` keep what the full recordings were. The
  Magnificat is the plain one sung inside "O Sapientia"; its source writes
  out two verses only, so its score, all twelve verses running on,
  is our own (`Tools/Chants/engrave.py`, `Tools/Chants/engraved/`; Abraham,
  21 Dec 2026: "the magnificat score should just be the prayer like the
  chant"). Stabat Mater,
  Veni Sancte Spiritus, Flos Carmeli and Lauda Sion keep their "Amen.
  Alleluia.", sung in one breath with nowhere to cut.
  A row of a shelf, of the library page and of the Add a chant sheet
  shows the Latin name alone, with no English line (Abraham, 16 Dec 2026,
  on the mock: "but yes this is good"). The melodies of one chant that
  stand together in a list (a shelf, search, the Add a chant sheet) are
  set under the name once, each row saying its melody alone, "Simple
  melody", "Solemn melody" (`ChantMelodyPlace`, `ChantMelodyHead`;
  "need an easier way to see that solemn and simple distinguish", then
  "lets do c"). A chant alone in a list (played lately, favourites, a
  set) says its setting as an italic line under the name
  (`Chant.rowLine`), the cards keep SIMPLE and SOLEMN, and the mini
  player says the melody where it said the English name. VoiceOver still
  says the English name and setting.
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
  Ergo"), its play and ✕ as bare glyphs, and a line of progress on its track inside
  the card (`FootCard`), which stands 8 points over the bar's hairline. **It
  opens under the hand** (`ChantRise.swift`; Abraham, 1 Jan 2027: "you should
  be able to drag it to open"): pulled up, the card follows the finger and
  grows into the page, its painting widening into `ChantHero` and the name
  (`ChantPageTitle`) coming up in the page's own place; let go a quarter of
  the way up, or flicked, it fills the glass, the page is put beneath it with
  no animation and the card fades off it. A tap makes the same move. For a
  set the page is `ChantSetPlayer`'s cover, held clear (`ChantCoverRises`,
  clear presentation background) until it stands over the risen card.
  `ChantRise.fold` is the way back: a pull down on the chant page's painting
  or the set player's, or its caret. Pulled down at the foot, the card is put
  away as by its ✕; in a set, pulled across it goes to the next chant or the
  one before (VoiceOver has both as actions). What letting go means is pure
  (`ChantRise.opens`, `putsAway`, `turns`; `ChantRiseTests`). `ChantFootStage`
  holds the gesture and the card, so a drag never redraws `ContentView`. Under
  Reduce Motion nothing grows: a tap or a pull up opens the page as usual. A tap opens the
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
  the library page's credit links the licence (`ChantCatalog.licenceURL`;
  each chant's more menu did until 17 Dec 2026) and Sources & Credits names it as
  share-alike; `ChantCatalog.credit` gives the credit in words on the
  consecration transport and the Lock Screen (its album line), and the
  library in one linked line (`libraryCredit`); the chant's own page
  carries no credit at its foot; the Chapel's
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
