# Built: the Prayer Book, Novenas, My Prayers

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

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
  only while the page is empty), Before Mass and Before Confession. Over
  the shortcuts, at the head of the page, **Now** (`PrayersHourHero`, Dec
  2026, Abraham: "prayers top needs to be like the chant one"): the order
  for the hour (`PrayerBook.dayOrder(at:)`), its painting behind the head
  and NOW (PRAYED once offered), its name with an outlined arrow and its
  line (`PrayerBook.daySummary(of:on:)`) over the painting's foot, drawn by
  the Chant tab's own `ChantTodayPainting` and `TabHero` so the two tabs
  open alike. The whole of it opens the order's page; it took the place of
  a card lower down. The page has no filled gold act.
  The Angelus is offered for its bell, not its day
  (`PrayerBook.isOfferedNow`, read from `PrayerBookStore.lastOffered`),
  so one said at noon leaves the evening's still to pray, while
  `wasOffered`, which the Chapel's rule reads, counts an order once a
  prayer day. In Advent (`AdventPrayerPlace.seasonPrayers`), after Your
  Novena, **Advent** (`PrayersThisSeasonShelf`, Abraham's pick of 17 Dec
  2026, design's B "as picked"): a hairline card for each prayer,
  `PrayersSeasonCard`, the O Antiphons first from 17 to 23 December. Each
  holds the prayer's name in Cinzel and one italic line from
  `AdventPrayerPlace.shelfNote` (the wreath's Sunday; the O Antiphons'
  antiphon by its opening words, "O Wisdom"), and opens the prayer at
  today's part. At the trailing edge its painting's face (the server
  hangs King David and Murillo's Immaculate Conception, drawn 1.25 and
  1.9 past filling and cut high enough to keep the whole head,
  `SeasonFace.faces`) dissolves into the card toward the words, so no edge
  of it shows, and settles from 1.06 as the tab shows it
  (`Motion.paintingSettles`; the fade alone under Reduce Motion). No
  kicker, no action line. Then **Everyday Prayers** (the Our Father, the Hail Mary,
  the Glory Be, the Apostles' Creed, each a row with its painting,
  `PrayersPictureRow`, VIEW ALL to The First Prayers); **Prayers to Mary**, a
  shelf of square cards that scrolls sideways, the season's song to Mary
  first (`PrayerBook.antiphon(on:)`) then the Memorare and the Litany of
  Loreto, VIEW ALL to the Mary chapter; and **All Topics**, a shelf of
  square painted cards for each of the book's five parts, each card the
  topic's painting and name. No card on the tab has a line under its name
  (Abraham, 1 Jan 2027: "the prayers without the 13 prayers or subtitles
  under the cards"): the topic's count, a Marian prayer's English, a
  playlist's count are VoiceOver's alone (`spokenNote`). A topic's page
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
  a prayer hangs on its rows and the search's.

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
  **The examination of conscience is prayed a Commandment at a time in
  silence** (Abraham, 22 Dec 2026: "A: A Commandment at a time"):
  `ExaminationSteps` cuts its text at the bracketed headings ("[First
  Commandment. Thou shalt not ...]", then a question a line), and
  `ExaminationStepView` draws a part, its words in gold italic and its
  questions, each with a small ring that fills when touched. NEXT names
  the next part and a swipe goes through them, still one bead; after the
  last, To Confess gathers what was touched, and is left out when nothing
  was. The marks are `@State` on the page, kept by place, never by their
  words: never saved, synced, logged or sent, and gone when the page
  closes. Aloud the prayer is read whole, and so is a text not in that
  shape (a phone may keep the one from before). The words are Blessed Be
  God's (1925, pp. 21 to 24), word for word ("Blessed Be God, 1925, word
  for word"), the book's opening paragraph at the head of the first
  step. It has no recording since: the two made said the old words
  (`NOT_RECORDED` in `Tools/PrayerBook/export.py`), and a phone that still
  holds one never plays it (`RosaryAudioPack.replacedFiles`).
  **The book is silent until Audio is tapped**: these are prayers for
  the pew, the tabernacle and the bedside, and it once began reading the
  examination of conscience aloud the moment PRAY was touched. A reader
  who has never chosen (`hasChosenAloud`) prays in silence, and nothing
  asks: the first time, a question stood in the foot where NEXT stands
  (`howToPrayQuestion`, two answers, In silence and With a voice), and a
  sheet over the first prayer before that; Abraham found both cluttered
  ("id rather it just say silent , audio"), and neither should come
  back. The same choice stands in Settings → Voice & Music as Say
  Prayers Aloud;
  it never follows the Rosary's Audio. Aloud,
  each prayer is the server's ElevenLabs
  recording in the chosen narration voice (below), the stanza being said
  lit and followed by proportion (the page goes with it on the shared
  `ScrollDriver`, `ScrollFollow.reading`: one steady motion, a touch takes
  the page and the voice has it back after the wait, and it is not
  followed while VoiceOver is on; `StanzaMeasures.Measure.place(at:)`), the next prayer turning in after a
  breath; opened aloud, the page waits out the stillness first (as the
  Rosary does, `Stillness`), once, never between its prayers (Abraham's
  pick, 16 Dec 2026), and Audio tapped later speaks at once; the Angelus
  rings `church_bell.caf` as the voice begins — aloud only, since in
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
  **The Angelus bell** (Settings → Reminders) rings at 6, noon and 6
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
  never read aloud. The row opens the Rosary's own `PrayForSheet`.

- **My Intentions** (4.7) — one private list of whom and what the reader
  prays for (`IntentionStore`, UserDefaults, and iCloud if things are kept
  there: `KeptKind.intention`), which a Rosary, a novena and a prayer that
  asks for a request all choose from in one sheet (`PrayForSheet`, in
  `RosaryIntentionViews`). Its page (`IntentionsView`,
  `AppRoute.intentions`) opens from the first cover on the Prayers tab's
  My Prayers shelf, with how many are prayed for and never their words,
  since others may glance at the tab (Abraham, Dec 2026: "I want D but not
  the intentions there"). Under Millet's Angelus: the ones prayed for now, a line
  each with the day it was written at its end, newest first, then Answered
  with its count, which folds open in place (Abraham, Dec 2026: "Just a
  list, but beautiful", then one line each). One marked answered turns gold
  where it stands, then goes down. A tap on one offers Mark as Answered (or Pray for It Again),
  Edit and Remove. A Rosary and a novena carry the words, never a link to
  the list, so removing one changes nothing already prayed; an edit is
  carried into the novenas under way (`NovenaStore.reword`). In a prayer,
  the pause for the reader's own request (`PrayerRequest`) is a tap to the
  sheet, and what is chosen stands there each time that prayer is opened,
  until it is answered. The first list begins with what the novenas under
  way are prayed for. Never in a report, a request or a log.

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
  (`MyPrayersShelf`; under the shortcuts once it holds anything, an
  intention included, after Prayers to Mary until then) sets My Intentions,
  the playlists, then the prayers the reader wrote, as square covers
  (`MyPrayersCover`, the name alone) in a row that scrolls, with a + second
  (`MyPrayersNewCover`) whose small sheet asks one thing, A Playlist
  or A Prayer of My Own (`MyPrayersNewChoice`); held, a playlist's cover
  offers Pray and a prayer's Edit. VIEW ALL goes to `AppRoute.myPrayers`.
  A playlist is made in one alert that asks its name and keeps it at once
  (`newPlaylistPrompt`), then opens on its page with Add Prayers up. A
  playlist's page (`.myPlaylist(id:)`, `MyPlaylistView`) is changed where
  it stands, with no editor and no Save: a tap on the name renames it,
  Change Picture over the painting and the ··· menu (Rename, Change
  Picture, Delete Playlist), a row held moves and swiped comes out, and
  ADD PRAYERS opens `MyPrayersPrayerPicker`, whose every tap goes into the
  playlist at once (its own, with Write One, then the orders, then the
  book; Done only closes). Every prayer's More menu on the pray-along
  holds Add to a Playlist (`AddToPlaylistSheet`): a tap puts the prayer
  at the end of a playlist and the page says so; New Playlist begins one
  with it. The painting
  picker's list is `MyPrayersPaintings`. TestFlight builds add the
  family's Family Morning Prayer once (`FamilyPrayersSeed`, App Store
  transaction environment `.sandbox`; Debug only with
  `-seedFamilyPrayers`). Simplified in December 2026 (one shelf, Add to a
  Playlist, the page edited in place).
