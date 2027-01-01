# Built: the prayer flow, audio, the Scriptural Rosary

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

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
  - **The small row under the foot** (`OneRosaryUtilityRow`), a glyph
    each: READ in gold through a mystery with a meditation, the voice, the
    system's AirPlay button (`AirPlayButton`) while there is a voice to
    send, the text's size, and more.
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
    of text: it wraps and scrolls with the column, and is lit whole. One
    taller than the words is read down as it is said, from where it lit
    (its first words clear of the top fade) to its foot above the lower
    fade (`tallLineTop`, scrolled on the whole column through
    `readDownAnchor`), in one unbroken movement: each tick of the
    voice's clock starts a move three ticks long, and the overlapping
    moves add up to one pace (`readDownDuration`); with Reduce Motion they are set down in small
    steps.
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
    (`SettingsToggleRow` has none); doors and buttons keep theirs.
  - **On a mystery's Our Father**, READ THE MEDITATION (`OneRosaryReadLink`,
    with the meditation's title) opens it as text in `MeditationReaderView`
    over the player, the voice going on beneath. The reader follows the
    voice by its real timed lines alone: the paragraph being read
    (`NarrationPath`, built from `SimpleRosary.paragraphs(ofLinesOf:in:)`,
    which finds each line by its first words) rests about a third of the
    way down, and the page goes with it on the shared `ScrollDriver`
    (`ScrollFollow.reading`), keeping its speed from one paragraph to the
    next. A touch takes the page at once, and the voice has it back 4
    seconds after the page comes to rest. With Reduce Motion the page is
    set, not glided; with VoiceOver on it is not followed at all;
    untimed, it stays where the reader leaves it. A set read
    as text opens on that same reader as the Rosary itself.
  - **Speeds.** The prayers are said at one of six steps, 0.8× to 1.3×
    (`PlaybackSpeedChoice`, "Prayer Speed", in the player's Voice & Music sheet
    and the Voice & speed sheet), and **a meditation is always read at 1×**: the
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
  A learner who said in the introduction that they know the prayers
  keeps the path with the helps off (`learnerKnowsPrayers`), and one who
  chose to begin with a decade prays one (`docs/ai/built-first-run.md`,
  "One decade"). In Silence, chosen in the introduction, begins the
  voice muted (`rosaryBeginsMuted`); the player's speaker keeps that
  setting in step, so unmuting once is unmuting for good.

  **The Rosary's own page has rows, not choices.** Every form is confirmed
  on one page (`RosaryConfirmPage`): the painting dissolving into the
  page, the name with nothing under it but a set's book, then ruled rows
  with no heading (Abraham, 24 Dec 2026: "dont need the your rosary today
  title", "or the every prayer said aloud") — Mysteries (not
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
  (`SetSettingsCard`): Voice & speed, Show words and beads (the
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

  **What a Rosary is prayed for** (4.6). Every form's page has a quiet
  "Pray for" row, to a sheet (`PrayForSheet`) that chooses one or several
  from My Intentions (`IntentionStore`, see `built-prayer-book.md`) or
  writes another onto it. Never asked for: with nothing chosen, nothing
  shows anywhere. `RosaryIntention` keeps each one plain line of at most
  200 scalars; several go together a line each (`lines`, `joined`), read on
  one line where there is room for one (`onOneLine`), and a shared link
  carries as many whole ones as fit (`forLink`). It goes by value with the Rosary: `PrayerLaunch` or
  `ScripturalRosaryLaunch`, the resume snapshot
  (`InProgressPrayer.intention`), `CompletedPrayer`, then
  `PrayerSession.intention`. Both players show it over the painting as they
  open, for twelve seconds (`OpeningIntention`), the finish page under the
  mysteries' name, and the Prayer Record in "Prayed For"
  (`PrayedForSection`, there only when something was written), where it can
  be removed and the Rosary stays counted. **It stays on the phone:** never
  in `PrayerReport`, a request or a log. `PrayerSession.intention` is
  optional with no default, so the stores of 4.5 migrate by themselves;
  `PrayerSessionMigrationTests` holds that, because `appApp` falls back to
  an empty store in memory and would hide a failure.

  **Praying with others** (4.6). The share glyph on the finish page (not
  after a novena's day or a single decade) opens `InviteSheet`: include the
  intention (off until turned on), a day and hour (off), and the system
  share sheet. The Rosary's own page has one share glyph at the top right
  instead (Abraham, 30 Dec 2026: "they should just be combined together
  ... share should just simply be like a regular share, not where like send
  the invitation"): it hands the plain link, with no intention or hour,
  straight to the system share sheet, or, where the Rosary can be prayed
  together live, opens a menu of Share and Pray with Others
  (`RosaryConfirmPage.shareControl`). What is sent is a link
  (`RosaryInvitation`): the mysteries and the form in its path, the
  intention and the hour in its fragment, which no server receives. There is
  no account, no list, nothing stored. A link opens `RosaryInvitationView`:
  the same Rosary's page with the intention filled in and `InvitationBlock`
  over the choices, with an offer of one local reminder at that hour
  (`InvitationReminder`; it names the mysteries, never the intention, and a
  tap opens the page again). **Every link is untrusted:** a part that cannot
  be read is left out, so a form or set not known opens its mysteries' page,
  and mysteries not known open today's. The website's page reads a link by
  the same rules (the API's `docs/PUBLIC_SITE.md`, "The invitation"): change
  both together, and keep old links working.

  **A Rosary prayed together live** (4.7). One phone leads, up to twenty
  follow, and each plays the same recordings itself: no sound, name or
  account crosses the network. The messages are a contract with the server
  and with every installed build, the API's `docs/PRAY_TOGETHER.md`.
  - *The way in:* Pray with Others in the menu of the share glyph at the
    top right of a Rosary's page (it had a people glyph of its own beside
    the share glyph until 30 Dec 2026), or Pray with Others in the
    player's ⋯ for a Rosary already begun. A set with no
    recording, a novena's day and a single decade have neither.
    `AppRouter.leadTogether` opens the session and pushes
    `.rosaryTogether`, `TogetherWaitingView`: the share sheet by itself, the
    count, BEGIN, and the people glyph to send the link again. The link is
    the invitation's with `live=<code>` in its fragment; an app without this
    ignores it and opens the Rosary to pray alone. The page
    (`TogetherWaitingPage`) has nothing to set, so the painting takes most
    of it, drifting slowly nearer, with the words at its foot; someone
    joining is felt as a tap in the hand, and at BEGIN every phone's page
    goes down into the dark its prayer's stillness opens from. The host's intention
    never goes in it.
  - *A guest* waits on the same page and begins with the host; come late,
    JOIN. Ended or full, Pray It on My Own opens the ordinary invitation.
    The page keeps the screen on and fetches the recordings meanwhile, and
    gives way to the prayer (`AppRouter.replaceTop`).
  - *`TogetherSession`* (`.current`) holds the role, the host's choices and
    place, the count and the connection (`TogetherConnection`, a Phoenix
    channel over `URLSessionWebSocketTask`, with the server's clock). A lost
    connection never stops a Rosary: it is opened again and a guest prays on
    meanwhile. After a deploy the host's phone makes the same room again
    from its key, so a guest that was in waits three minutes for it. In
    joining, a host says its choices and place again: what it did
    meanwhile went unheard.
  - *`SpokenRosaryPlayer.pray(with:)`* is where it meets the voice. Leading,
    the player tells its place at every play, pause and move, and when the
    voice is off from what was last told. Following, only the host moves it:
    `TogetherRules` (pure, `TogetherRosaryTests`) says stay, seek, go, hold
    or finish, a third of a second off being left alone. A guest hears the
    host's voice, speed and prayers after the Rosary, never their own
    settings, and those are not changed; nor is their own unfinished
    Rosary (`PrayerResumeService`). A silence plays beneath a guest's Rosary
    (`keepsVigil`), or iOS would suspend a locked phone when the host
    pauses and it would never hear play. The Lock Screen gives a guest play
    and pause alone. A host tells a prayer still to be loaded as it begins,
    and waits for its guests' sake, paused, while a new voice is fetched.
    A host whose recordings cannot be had stops leading (`endLeading`), and
    the guests are told their host has left and may go on alone.
  - *On the player* the host sees how many are praying over Back, play and
    Next, and no line while nobody is, unless the connection is lost; a guest
    has the line in their place, no Go to and no bead to tap, and Music alone
    under Voice. A guest who pauses from the headphones gets play, which comes
    back in where the host is; so does one left paused by a host out of reach
    (`waitsForPlay`), whose play goes on alone until the host is back. The host's close asks
    before ending it for everyone; when the host has left, a guest is asked
    whether to go on alone.
  - *Other pages.* Waiting is a prayer under way (`isPrayerUnderWay`): the
    Angelus bell, a novena's reminder and other links leave it alone. A
    friend's live link opens over a finished Rosary or a guest's wait, never
    over a prayer being prayed.
  - Try it against a local server with `LUMEN_VIAE_API_BASE_URL`: the
    socket's address follows it.

  Resume keeps `(mysteryIndex, beadIndex)` (`InProgressPrayer.beadIndex`,
  optional for older snapshots) and the spoken script's step, once the
  hand has moved; opened and backed out of, the Rosary pins nothing. The
  painting, its frost and its scrim are `PrayerPaintingStage`, shared by
  both players.

  The stillness (Abraham, 16 Dec 2026: "lets start with just the
  stillness before"): both players open dark, the painting comes up, then
  the words and controls (`risesFromStillness`), and the voice's first
  word waits until three seconds after the page opened
  (`Stillness.voiceAfter`; the view model's `stillSince`, passed once to
  `SpokenRosaryPlayer.start`, whose `isStill` counts as playing and holds
  on a pause). The recordings are fetched during it. Only the first start
  of a page has it: a voice changed or a retry speaks at once.

  One Rosary is said at a time: a player that begins, or is taken up
  again, becomes `SpokenRosaryPlayer.underWay` and tells the one before
  to give way (`spokenRosaryGivesWay`), which pauses on its page, or, begun
  from the car, is put down (`docs/ai/carplay.md`). A pause while the
  recordings are being fetched holds the first prayer. A page closed
  late leaves the audio session to whatever has the player
  (`AudioService.isSounding`).

  The music beneath (Abraham, 16 Dec 2026: "piano and strings 20db and
  soft pad 18db no dip"): `BackgroundMusic` (`none`, `pianoStrings`,
  `softPad`, `sleepyHead`, kept as `UserSettings.backgroundMusic`, off by default) is
  chosen in the player's Voice & Music sheet (`BackgroundMusicChoice`) and in
  Settings' Voice & Music (`SoundSettingsPage`). Two of Kevin
  MacLeod's tracks (CC BY 4.0) and Tsorthan Grove's lofi "Sleepy Head"
  (CC0, also 20 dB under; Abraham, 17 Dec 2026: "sleepy head add it"),
  all credited in Sources & Credits, bundled as
  loops (`music_*.m4a`, -16 LUFS, a crossfade baked in), so they play
  offline. `BackgroundMusicPlayer` (an `AVPlayerLooper`) follows
  `SpokenRosaryPlayer.musicCue`: up over 3 s while the recordings are
  fetched and in the stillness, over 0.8 s when the voice begins at once
  (play on a Rosary opened paused, a new voice, a retry); down with a
  pause by hand or a mute (0.6 s), and 1.2 s out after the last Amen, done
  before the page closes itself at 1.5 s. The Rosary going quiet for any
  other reason waits `BackgroundMusic.settle` (0.35 s) before the music
  follows, so one recording handing over to the next never dips it, and
  the transport stopping at a recording's end is not taken as a pause
  (`AudioService.reachedEnd`). The music follows one Rosary at a time
  (`follow(_:for:)`, `stop(for:)`, `release(for:)`; a quiet cue from a Rosary that is not the owner is ignored): a page closing late cannot stop the
  next one's, and a change of voice keeps it playing
  (`stop(keepingMusic:)`). Each prayer begun starts it again if the
  system stopped it underneath (`keepGoing`). Never ducked
  under the voice; always 1x; never on the text version or the pray-along
  pages. The same raw values are used on Android and the web.
  On AirPlay (Abraham, 24 Dec 2026: "the audio breaks when using it can
  hear bg rosary but not the prayers"): `AudioService` says every
  recording through one kept AVPlayer (`keptPlayer`), its item replaced
  and emptied on reset, made again only after a media-server reset or a
  failure of its own; a player made afresh for each prayer never reached
  the speaker while the music's, made once, did (Apple's WWDC19 AirPlay 2
  advice: one player, its item replaced). The voice, the music and the
  onboarding's voice sample all set `allowsExternalPlayback = false`, so
  they go to the speaker as the app's own audio, mixed as on the phone.
  `AudioAirPlayTests` keeps that shape; only a real iPhone and speaker
  can hear it. That was not enough (Abraham, 1 Jan 2027, build 284: on
  first play one sound was heard, the music, and after a pause and a play
  the other): an AirPlay speaker plays one of the app's players at a time.
  He chose to keep both ("Try to keep both"), so `AirPlayMix` holds three
  ways, offered on TestFlight builds only under Settings, Voice & Music
  ("AirPlay test"), to be heard on a real speaker: A `mixedOnPhone`
  (`AudioService.applyAirPlayMix` makes the session `.mixWithOthers` while
  on AirPlay, so the phone mixes both; the Lock Screen's controls go
  meanwhile), B `musicOwnPlayer` (`BackgroundMusicPlayer` moves the music
  to an AVAudioPlayer while on AirPlay) and C `musicOff` (no music on
  AirPlay; `AirPlayMix.standard`, what the App Store build does until
  another is heard to work). Both follow every route change and a new
  choice (`BackgroundMusicAirPlayTests`).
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
  shelf's place written. The Rosary said aloud answers from PRAY, not
  from its first recording: a pause, or headphones pulled out, in the
  stillness or while its recordings are fetched holds the first word,
  and play lets it begin (a Rosary begun paused takes nothing until
  play, so what held the Lock Screen's entry keeps it). Its player is
  walked by `appTests/SpokenRosaryPlayerTests.swift`, on recordings
  kept on disk and a service that keeps off the system. The arrows stand where a flow steps tracks and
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
  Speed", in the Voice & Music and Voice & speed sheets): 0.8×, 0.9×,
  1×, 1.1×, 1.2× and 1.3× on one track, the chosen one lit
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
- **Scriptural Rosary** — a verse of Scripture for every Hail Mary bead:
  one of the Rosary's three forms (`Views/Scriptural/`). It was a Prayer
  Experience toggle that grew a verse band on the meditation's player;
  that put two readings on one screen. Then it became a devotion of its
  own, with doors of its own on home, in Explore and in the tray, and
  looked like a second Rosary beside the first. Now it stands where the
  Rosary is chosen.

  **Doors:** its tile at the head of every
  mysteries' page (a pen on the page, Guido Reni's Saint Matthew drawn
  close, beside No Meditation's folded hands: `OtherWayTile`), opening
  its own page with those mysteries chosen;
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
  not a set) and tells the server its form and mysteries (`PrayerReporter`). An interrupted one resumes from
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
