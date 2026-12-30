# Built: onboarding, What's New, the first-use tour

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

- **Onboarding** — a tree, skippable, re-runnable from About in debug
  builds (`Views/Onboarding/OnboardingView.swift`). Welcome (the name and
  one line), then one question, "What Brings You to the Rosary?", with
  **one** answer, and the answer chooses the road
  (`OnboardingPage.sequence(road:silent:)`, held by
  `OnboardingRoadTests`):
  - **Learning the Rosary**: Have You Prayed It Before (I Know the
    Prayers leaves the helps off, `learnerKnowsPrayers`), Begin With (One
    Decade or The Whole Rosary), and it ends on "Your First Decade" or
    "Your First Rosary".
  - **Praying Every Day**: When Will You Pray (the reminder, the only
    slide that asks the phone for anything, and only when Remind Me is
    pressed), and it ends on today's mysteries by name.
  - **Finding Peace**: How Do You Want to Pray (Listening hides the words
    and beads, Reading Along shows them, In Silence shows them and begins
    the voice muted, `rosaryBeginsMuted`, which the player's speaker
    changes afterwards), Choose a Voice (a tap chooses it and plays its
    Hail Mary from the Rosary's own recordings, `VoiceSample`; left out
    for In Silence), Would You Also Begin (a novena, the Consecration, or
    Not Now, already chosen). It ends on today's mysteries and turns the
    Rosary's background music on (Soft Pad, unless music is already
    chosen) with no question asked.
  - **Growing Closer to Mary**: Where Would You Begin (Today's Rosary,
    The 33-Day Consecration, The Seven Sorrows, A Novena), and it ends on
    the one chosen.
  - No answer: the short road, colors and then today's mysteries.

  Choose Your Colors stands on every road just before the last slide. The
  last slide names one thing and its gold button begins it through
  `OnboardingFirstStep` (today's Rosary, a learner's decade straight to
  prayer, the Consecration tab, the chaplet, the novena's page). The
  prayers' language is left to Settings. Nothing is kept until a last
  slide's button is pressed (`commit()`); only the colors and the voice
  change as they are tapped, and Remind Me sets the reminder at once,
  because the phone asks its question there (Not Now waits for
  `commit()`).

  His rules for every slide (Abraham, 16 Dec 2026), which a new slide
  must keep: a title and at most one line under it ("i really dont like
  have so mo many lines of text stacked on top of eachother"); no line
  explaining what the phone or the app will do next ("we should not have
  these kind of explanation"); two acts side by side, outlined on the
  left and gold on the right, never one under the other
  (`OnboardingActPair`); every choice a one-line card
  (`OnboardingChoiceCard`); no prayer words as decoration under a title
  and no road ending on the Sign of the Cross ("kind of cheesy"); no
  "Which Days" for someone who chose every day. The question slide is
  set against Our Lady of the Rosary, not the Finding in the Temple.

  Every position — the strand of progress, the paintings, the ground
  under the words — is a place in `OnboardingStage.sequence`, never a
  slide's own number, and a painting is known by its slide; the last
  slide's is the painting of what it names. A reminder never asked about
  is left off: a road without the reminder slide, or a first run that
  skips it, turns `remindersEnabled` off while notifications are still
  undetermined, so Settings never shows a reminder switched on that
  cannot ring. The paintings hang in the top of the glass and dissolve
  to clear, so no word is set across a face.

  A debug build opens the introduction on any road's slide, for
  screenshots: `SIMCTL_CHILD_LUMEN_VIAE_ONBOARDING=<road>[:<slide>[:<answer>]]`
  (`OnboardingView.launch`; `peace:voice`, `learning:ending:rosary`,
  `devotion:ending:consecration`), with `-hasSeenOnboarding NO` to show
  it on an install that has finished it.

  **Home keeps the next step for a week** (`HomeLead`, `HomeLeadCard`,
  held by `HomeLeadTests`). A learner who chose a decade is offered "Your
  First Decade" until one is prayed, then "The Whole Rosary"; a whole
  Rosary prayed ends a learner's steps. A devotion chosen on the Mary
  road, or as Finding Peace's "also", is kept the same way. The card
  stands where the resume card would (never both), is a door with a
  caret so the featured card keeps the page's one gold act, goes after
  seven days (`firstStepsStartedAt`) and is put away for good by its x
  (`firstStepsDismissed`).

  **One decade** is the beginner's set prayed to its first mystery
  (`PrayerLaunch.decades`, `PrayerSessionViewModel.decadeLimit`,
  `AppRouter.prayBeginnersRosary`): the opening prayers, one decade and
  the closing prayers, in the same player. It is not a Rosary: it is not
  reported to the server, not written into the Prayer Record, never
  saved to be resumed, and never followed by the rating ask.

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

  The copy is plain on purpose: say what a thing is before anything
  beautiful about it, a Church word only where it is explained, and noon
  is not called the Angelus on its card. Intention wording lives in
  `PrayerIntention.displayName`; the raw values are what is stored and
  never change. Every new string has its Spanish in
  `Localizable.xcstrings`.
- **What's New and the first-use tour** — the two first looks, one for
  each kind of reader, each shown once, on the home page itself (never
  over a prayer, never while a page is pushed or a tray is up), decided
  in `ContentView.presentFirstLook`. **What's New**
  (`Views/WhatsNew/`) is for someone updating: `WhatsNewStore.
  decideAtLaunch()` runs in `appApp.init`, before the introduction can
  finish, and owes the notes only to an install that had already
  finished it and whose `whatsNew.lastVersionSeen` differs from the
  bundle's CFBundleShortVersionString — so a new install records its
  version and never sees them. The sheet is up to three
  paintings (Abraham, 30 Dec 2026: "Let's do B, the 3 paintings"): the
  first thing large and the others under it, each its name and one short
  line over its painting, rising one after another, each card a door that
  closes the sheet and opens its page or its tab (`WhatsNewItem.Door`,
  `AppRouter.open`), and one gold Continue; it stands only as tall as its
  cards and Continue (a measured detent), and on a small phone or with
  large text the cards scroll over a foot that stays. The version is
  marked seen the moment the sheet is shown. Every version's notes stay
  in Help & About, What's New (`WhatsNewPage`), by painting and name.
  **To write the next version's notes**, add a `WhatsNewRelease` to the
  head of `WhatsNewRelease.all` whose `version` is the new
  MARKETING_VERSION exactly ("4.1"): three things at most, each its own
  name in the app, a painting the app carries and a line of 40 characters
  at most saying what it is; no counts, no durations, no marketing gloss.
  `WhatsNewNotesTests` fails when they run longer. What does not make the
  three is in CHANGELOG.md. A version with no entry shows
  nothing (a point release included) and is still recorded as seen, and
  someone who skips a version sees only the notes of the one they
  arrive at. If a named devotion is renamed or its route moves, change
  its card too. The App Store's text is written beside it
  (`Tools/AppStore/README.md`, "Two different What's New").
  **A thing a reader cannot see is there** (a hold, a swipe) is said once
  on the spot instead: `OneTimeTipLine` (`Components/OneTimeTip.swift`),
  one quiet line, there until it has been on the screen once. So far: "Hold a paragraph to
  copy it", under a meditation in the reader. Anything with a button of
  its own needs no tip. **The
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
