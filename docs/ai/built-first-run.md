# Built: onboarding, What's New, the first-use tour

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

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
