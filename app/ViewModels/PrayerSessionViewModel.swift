//
//  PrayerSessionViewModel.swift
//  Lumen Viae
//
//  State for the prayer flow through the 5 mysteries: position, audio
//  playback (delegated to AudioService), and session timing.
//

import Foundation

@Observable
final class PrayerSessionViewModel {

    // MARK: - State

    /// The meditation set being prayed (contains all 5 meditations)
    let meditationSet: MeditationSet

    /// Current mystery index (0-based, so 0-4 for 5 mysteries)
    ///
    /// The bead resets in `didSet` rather than in each caller: the index
    /// moves through `nextMystery`/`previousMystery` *and* directly from
    /// the Lock Screen / AirPods closures, and a new decade must always
    /// begin on its Our Father bead.
    var currentMysteryIndex: Int = 0 {
        didSet {
            currentBeadIndex = 0
            // A mystery reached is off the pendant, however it was
            // reached: the voice, the Lock Screen, a hand on the decades
            pendantStep = nil
        }
    }

    // MARK: - The Beads

    /// Which bead of the decade is under the hand: 0 is the Our Father
    /// bead, 1 through `hailMarys` that Hail Mary, and one past the last
    /// the decade prayed — the Glory Be. Kept here rather than in a view
    /// because the Rosary is prayed on two surfaces, and the count must
    /// be the same on both.
    ///
    /// Walked by the voice, by Back and Next, and by a tap on the rail.
    var currentBeadIndex: Int = 0 {
        // A hand that has moved past the Our Father — the reader's bead
        // row is never locked — has its beads for good: stepping back
        // onto the Our Father never locks them again
        didSet {
            if currentBeadIndex > 0 { unlockedMysteries.insert(currentMysteryIndex) }
            // The voice moving the hand along the decades leaves the
            // opening behind for good, so a voice put down
            // later never brings the Sign of the Cross back. The pendant's
            // own walk sets the bead before its step.
            if currentBeadIndex > 0, case .opening = pendantStep { pendantStep = nil }
        }
    }

    /// Hail Marys in a decade: ten, or seven for a sorrow of the chaplet.
    var hailMarys: Int {
        let category = currentMystery?.mysteryCategory ?? meditationSet.mysteryCategory
        return category == .sevenSorrows ? 7 : 10
    }

    /// The whole Rosary as one string, for the strand at the screen's
    /// edge and for where on it the hand is.
    var strand: RosaryStrand {
        RosaryStrand(
            decades: totalMysteries,
            hailMarys: hailMarys,
            saysFatimaPrayer: (currentMystery?.mysteryCategory ?? meditationSet.mysteryCategory) != .sevenSorrows
        )
    }

    /// Where the hand is on the string
    var strandIndex: Int {
        strand.index(mystery: currentMysteryIndex, bead: currentBeadIndex)
    }

    /// Where the hand is, as one value, for the screen's haptic
    var beadPosition: BeadPosition {
        BeadPosition(mystery: currentMysteryIndex, bead: currentBeadIndex)
    }

    /// What the bead under the hand is called
    var beadLabel: String {
        spokenBeadLines?.joined(separator: " ") ?? strand.label(bead: currentBeadIndex)
    }

    /// The bead's name broken for the strand's margin
    var beadLabelLines: [String] {
        spokenBeadLines ?? strand.labelLines(bead: currentBeadIndex)
    }

    /// True once every bead of the decade has been prayed.
    var isDecadePrayed: Bool {
        currentBeadIndex > hailMarys
    }

    /// The very first bead of the Rosary — nothing to step back to.
    /// With the opening prayers shown, the first of them; the first
    /// mystery's Our Father then has the Creed and the rest behind it.
    var isFirstBeadOfRosary: Bool {
        if pendantShown, let first = silentPendant.firstOpening {
            return pendantStep == first
        }
        return isFirstMystery && currentBeadIndex == 0
    }

    /// The last mystery's Glory Be — the final bead, where AMEN stands.
    /// With the closing prayers shown, the last of them, the Sign of the
    /// Cross: the last Glory Be then has the Hail, Holy Queen after it.
    var isLastBeadOfRosary: Bool {
        if pendantShown, let last = silentPendant.lastClosing {
            return pendantStep == last
        }
        return isLastMystery && isDecadePrayed
    }

    // MARK: - The Pendant, Prayed in Silence

    /// The Rosary's opening and closing prayers as steps, for a Rosary
    /// prayed in silence. Said aloud, the voice says them instead.
    let silentPendant: SilentPendant

    /// Where on the pendant the hand is, while it is there: an opening
    /// prayer before the first mystery (the mystery and bead then rest on
    /// its Our Father), or a closing prayer after the last (on its Glory
    /// Be). Nil on the decades. Read through `currentPendantStep`, which
    /// stands aside while the voice has the Rosary or the prayers are
    /// skipped.
    private(set) var pendantStep: SilentPendant.Step?

    /// The simple Rosary: the meditations' narrations from the v2 API,
    /// with their timed lines, by meditation id
    var timedNarrations: [Int: APIService.TimedNarration] = [:]

    /// Whether the opening and closing prayers are prayed on the screen:
    /// shown in Settings, and the Rosary not said aloud, whose voice says
    /// them on a pendant of its own
    var pendantShown: Bool {
        (showsOpeningPrayers ?? UserSettings.shared.showsOpeningPrayers) && spoken == nil
    }

    /// Whether the opening and closing prayers are shown, fixed for this
    /// Rosary; nil follows Settings, read live so a change there holds at
    /// once. Fixed only by the tests.
    private let showsOpeningPrayers: Bool?

    /// The pendant's step, while it is prayed on the screen
    var currentPendantStep: SilentPendant.Step? {
        pendantShown ? pendantStep : nil
    }

    /// The opening or closing prayer under the hand, as a step of the
    /// pendant, whether it is said aloud or prayed in silence: what the
    /// beginner's helps read on the pendant
    var helpsPendantStep: SilentPendant.Step? {
        if let step = currentPendantStep { return step }
        guard let spoken, spokenPendant != nil else { return nil }
        return silentPendant.step(at: min(spoken.index, spoken.script.count - 1), in: spoken.script)
    }

    /// The opening or closing prayer under the hand, prayed in silence
    var silentPendantPrayer: SpokenPendant? {
        currentPendantStep.flatMap(silentPendant.pendant(at:))
    }

    /// The opening or closing prayer under the hand, said aloud or
    /// prayed in silence: the screen draws the pendant in place of the
    /// painting for either
    var pendant: SpokenPendant? {
        spokenPendant ?? silentPendantPrayer
    }

    /// The words of the pendant's prayer prayed in silence, in the
    /// language the Rosary's prayers are set in
    var silentPendantLines: [String]? {
        silentPendantPrayer.map { SilentPendant.lines(of: $0.prayerID, in: UserSettings.shared.prayerLanguage) }
    }

    /// "1 of 7", where the hand is in the opening or the close
    var silentPendantCount: String? {
        currentPendantStep.map(silentPendant.count(of:))
    }

    /// The words of the bead under the hand on the decades, for the
    /// panel a tap on the bead's name opens over the painting
    var beadLines: [String] {
        SilentPendant.lines(ofBead: currentBeadIndex, strand: strand, in: UserSettings.shared.prayerLanguage)
    }

    /// One prayer on along the pendant: the next opening prayer, or after
    /// the last of them the first mystery's Our Father; on the close, the
    /// next closing prayer. False on the last, where AMEN finishes the
    /// Rosary and no move does.
    private func stepPendantForward(from step: SilentPendant.Step) -> Bool {
        if let next = silentPendant.step(after: step) {
            pendantStep = next
            return true
        }
        if case .opening = step {
            pendantStep = nil
            return true
        }
        return false
    }

    /// One prayer back along the pendant: the opening prayer before, or
    /// from the first closing prayer the last Glory Be
    private func stepPendantBack(from step: SilentPendant.Step) {
        if let previous = silentPendant.step(before: step) {
            pendantStep = previous
        } else if case .closing = step {
            pendantStep = nil
        }
    }

    /// Whether the last mystery's forward move finishes the Rosary: so
    /// unless the closing prayers follow it on the screen
    var lastMysteryEndsRosary: Bool {
        !(pendantShown && silentPendant.firstClosing != nil)
    }

    /// Off the beads the decade is counted on one's own rosary and the
    /// screen moves a mystery at a time. Forward: a prayer on along the
    /// pendant, the next mystery, or from the last the closing prayers.
    ///
    /// - Returns: false where there is nothing further, so the caller
    ///   finishes the Rosary
    func advanceOffTheBeads() -> Bool {
        if let step = currentPendantStep { return stepPendantForward(from: step) }
        if !isLastMystery { return nextMystery() }
        guard pendantShown, let first = silentPendant.firstClosing else { return false }
        currentBeadIndex = strand.gloryBe
        pendantStep = first
        return true
    }

    /// Off the beads, back: a prayer back along the pendant (from the
    /// first closing prayer, the last mystery), the mystery before, or
    /// from the first mystery the opening prayers
    func retreatOffTheBeads() {
        if let step = currentPendantStep {
            stepPendantBack(from: step)
            // Off the beads the hand rests on a mystery's Our Father
            if pendantStep == nil { currentBeadIndex = 0 }
            return
        }
        if !isFirstMystery {
            previousMystery()
            return
        }
        guard pendantShown, let last = silentPendant.lastOpening else { return }
        pendantStep = last
    }

    // MARK: - When the Beads Unlock

    /// Mysteries whose beads have unlocked this session: the meditation
    /// heard to its end, the hand moved past the Our Father in the reader,
    /// or nothing to hear in the first place.
    private(set) var unlockedMysteries: Set<Int> = []

    /// Whether the strand may be moved for the mystery under the hand.
    /// The meditation is prayed first: on a mystery's Our Father the
    /// strand hangs where it always does, greyed and locked, until the
    /// narration has played to its end — so the count never runs beside a
    /// voice still speaking, and the beads are seen waiting rather than
    /// missing.
    ///
    /// Nothing is held behind a wait that cannot end. A meditation with no
    /// narration, or one whose narration would not load, is unlocked at
    /// once; a narration can be skipped to its end; and the reader's bead
    /// row moves on regardless, because reading the meditation is the
    /// other way of praying it.
    var beadsUnlocked: Bool {
        // Said aloud, the voice moves the hand; there is nothing to wait for
        if spoken != nil { return true }
        // On the pendant there is no meditation yet to wait for
        if currentPendantStep != nil { return true }
        guard let meditation = currentMeditation,
              meditation.hasAudio,
              audioErrorMessage == nil else { return true }
        return currentBeadIndex > 0 || unlockedMysteries.contains(currentMysteryIndex)
    }

    /// The narration of the mystery under the hand has played to its end.
    private func meditationHeard() {
        unlockedMysteries.insert(currentMysteryIndex)
    }

    /// Prays the strand forward as one continuous line: the next bead,
    /// or past the Glory Be the next mystery's Our Father — the decade
    /// turns on its own when its beads are prayed, and the narration
    /// for the new mystery follows the same path it always has.
    ///
    /// Stays put while the voice holds the hand (`voiceHoldsHand`).
    ///
    /// - Returns: `false` on the last mystery's Glory Be. The Rosary is
    ///   finished only by the AMEN tap, never by the move that reaches
    ///   it, so the caller does nothing with a `false` from a swipe.
    func prayForward() -> Bool {
        guard !isFollowing else { return true }
        if let step = currentPendantStep { return stepPendantForward(from: step) }
        guard !voiceHoldsHand else { return true }
        if isDecadePrayed {
            if isLastMystery, pendantShown, let first = silentPendant.firstClosing {
                pendantStep = first
                return true
            }
            return nextMystery()
        }
        currentBeadIndex += 1
        spokenFollowHand()
        return true
    }

    /// Steps the strand back one: the previous bead, or from an Our
    /// Father the previous mystery's Glory Be. No-op on the first bead
    /// of the Rosary, and while the voice holds the hand.
    func prayBack() {
        guard !isFollowing else { return }
        if let step = currentPendantStep {
            stepPendantBack(from: step)
            return
        }
        guard !voiceHoldsHand else { return }
        if currentBeadIndex > 0 {
            currentBeadIndex -= 1
            spokenFollowHand()
            return
        }
        guard !isFirstMystery else {
            if pendantShown, let last = silentPendant.lastOpening { pendantStep = last }
            return
        }
        // The index's own `didSet` lands on the Our Father; the strand
        // is walked backwards, so the hand belongs on the Glory Be
        previousMystery()
        currentBeadIndex = strand.gloryBe
        spokenFollowHand()
    }

    /// The hand taken to the bead at `index` on the
    /// strand by a tap, walked there a bead at a time as the swipe would
    /// take it, so the decade turns, the voice follows and the narration
    /// loads exactly as they do for a swipe. Only as far as
    /// `RosaryStrand.canTap` allows; never onto the pendant.
    ///
    /// - Returns: whether the hand moved
    @discardableResult
    func goToBead(at index: Int) -> Bool {
        guard !isFollowing else { return false }
        guard currentPendantStep == nil, !voiceHoldsHand, strand.canTap(index, from: strandIndex, onGloryBe: isDecadePrayed) else { return false }
        let start = beadPosition
        var moves = 0
        while strandIndex != index, moves < strand.count * 2 {
            moves += 1
            if strandIndex < index {
                guard prayForward() else { break }
            } else {
                prayBack()
            }
            if currentPendantStep != nil { break }
        }
        return beadPosition != start
    }

    // MARK: - The Rosary Said Aloud

    /// The whole Rosary said aloud (`SimpleRosary.praysAloud`: always,
    /// but for a set with no recording, which opens as text).
    /// While it runs it owns the audio: the mystery's own narration stands
    /// aside, and the hand moves with the voice.
    private(set) var spoken: SpokenRosaryPlayer?

    /// Why the spoken Rosary could not begin, shown while the mystery is
    /// heard in its own narration instead
    private(set) var spokenFailure: SpokenRosaryPlayer.Failure?

    /// The step of the spoken script an interrupted Rosary stopped on,
    /// taken from the resume snapshot and used once, by the first start
    private var resumeStep: SpokenStep?

    /// Whether the screen has told this session once already whether to
    /// pray aloud: every later word is a change made mid-Rosary
    private var prayAloudSettled = false

    /// When the Rosary's page opened, until the voice's first start
    /// takes it: the first word waits out the stillness from here
    /// (`Stillness`). Later starts (a voice changed, a retry) are not
    /// an opening and have none.
    @ObservationIgnored private var stillSince: Date? = Date()

    /// Whether the Rosary is being prayed aloud as it stands now: what the
    /// completion reports as `prayed_aloud`. Kept apart from `spoken`,
    /// which leaving the screen clears before the completion is sent.
    private var isPrayedAloud = false

    // MARK: - Dependencies

    private let apiService: APIService
    private let reporter: PrayerReporter

    /// Not private because the View may need to observe it
    let audioService: AudioService

    /// When THIS segment of the session started. Resumed sessions get a
    /// fresh clock — the gap between segments is not prayer time.
    private let segmentStart = Date()

    /// Seconds prayed in earlier segments of a resumed session
    private let priorSeconds: Int

    // MARK: - Audio State (Proxied)

    // These properties proxy through to AudioService so the View can bind
    // directly to the ViewModel while the audio logic lives in one place.

    var isPlaying: Bool {
        // A mystery on its way to begin by itself shows Pause, so a tap
        // on the screen calls it off as the Lock Screen's pause does
        get { spoken?.isPlaying ?? isGoingOn }
        set {
            if let spoken {
                if newValue != spoken.isPlaying { spoken.togglePlayback() }
                return
            }
            // The same way as the Lock Screen's and the headphones' play
            // and pause, so the two never do different things: a mystery
            // on its way to begin by itself counts as playing for both
            if newValue != isGoingOn { narrationTransport(newValue ? .play : .pause) }
        }
    }

    var currentTime: Double {
        get { spoken == nil ? (narrationClaim?.currentTime ?? 0) : audioService.currentTime }
        set {
            guard !isFollowing else { return }
            if spoken == nil { narrationClaim?.seek(to: newValue) } else { audioService.seek(to: newValue) }
        }
    }

    var totalDuration: Double {
        spoken == nil ? (narrationClaim?.duration ?? 0) : audioService.duration
    }

    var isLoadingAudio: Bool {
        guard spoken != nil || narrationClaim?.isCurrent == true else { return false }
        return audioService.isLoading || audioService.isBuffering
    }

    // MARK: - Initialization

    init(
        meditationSet: MeditationSet,
        startAtIndex: Int = 0,
        startAtBead: Int = 0,
        priorSeconds: Int = 0,
        decadeLimit: Int? = nil,
        showsOpeningPrayers: Bool? = nil,
        apiService: APIService = .shared,
        audioService: AudioService = .shared,
        reporter: PrayerReporter = .shared
    ) {
        self.reporter = reporter
        self.decadeLimit = decadeLimit
        self.showsOpeningPrayers = showsOpeningPrayers
        self.meditationSet = meditationSet
        self.apiService = apiService
        self.audioService = audioService
        self.priorSeconds = max(priorSeconds, 0)
        self.silentPendant = SilentPendant(category: meditationSet.mysteryCategory ?? .joyful)

        let all = meditationSet.meditations?.count ?? 5
        let upperBound = max((decadeLimit.map { min(max($0, 1), all) } ?? all) - 1, 0)
        self.currentMysteryIndex = min(max(startAtIndex, 0), upperBound)
        // After the mystery, whose `didSet` would put the hand back on
        // the Our Father; clamped to the decade so a snapshot from a
        // longer decade can't land past its Glory Be
        self.currentBeadIndex = min(max(startAtBead, 0), strand.gloryBe)
        // Observers do not run inside the type's own init: a Rosary
        // resumed past an Our Father is past its meditation
        if currentBeadIndex > 0 { unlockedMysteries.insert(currentMysteryIndex) }
        // A Rosary begun from its start begins on the cross; one taken up
        // again begins where it was left — the first mystery too, kept
        // after a minute's prayer off the beads, which carries its time
        if startAtIndex <= 0, startAtBead <= 0, priorSeconds <= 0 {
            pendantStep = silentPendant.firstOpening
        }

        // A Rosary resumed while it was said aloud picks up the prayer
        // it stopped on, not just its bead
        if startAtIndex > 0 || startAtBead > 0 {
            resumeStep = PrayerResumeService.shared.spokenStep(
                kind: .meditationSet,
                setId: meditationSet.id,
                category: meditationSet.category,
                mysteryIndex: currentMysteryIndex,
                beadIndex: currentBeadIndex
            )
        }
    }

    // MARK: - Computed Properties

    /// Total number of mysteries in this set (typically 5)
    var totalMysteries: Int {
        let all = meditationSet.meditations?.count ?? 5
        return decadeLimit.map { min(max($0, 1), all) } ?? all
    }

    /// How many of the set's mysteries are prayed, from its first: nil
    /// for all of them, 1 for a learner's single decade. Everything that
    /// counts the Rosary's parts reads `totalMysteries`.
    let decadeLimit: Int?

    /// The meditation for the current mystery, or nil if not available
    var currentMeditation: Meditation? {
        guard let meditations = meditationSet.meditations,
              currentMysteryIndex >= 0,
              currentMysteryIndex < meditations.count else {
            return nil
        }
        return meditations[currentMysteryIndex]
    }

    /// The mystery data from the current meditation
    var currentMystery: Mystery? {
        currentMeditation?.mystery
    }

    /// Whether we're on the last mystery (index 4 for 5 mysteries)
    var isLastMystery: Bool {
        currentMysteryIndex >= totalMysteries - 1
    }

    /// Whether we're on the first mystery (index 0)
    var isFirstMystery: Bool {
        currentMysteryIndex == 0
    }

    /// Progress as a fraction (0.0 to 1.0) for progress bar
    var progress: Double {
        guard totalMysteries > 0 else { return 0 }
        return Double(currentMysteryIndex + 1) / Double(totalMysteries)
    }

    // MARK: - Navigation

    /// Advances to the next mystery.
    ///
    /// - Returns: `true` if advanced successfully, `false` if on last mystery
    ///
    /// When returning `false`, the caller should navigate to the completion screen.
    func nextMystery() -> Bool {
        guard !isFollowing else { return true }
        if isLastMystery {
            return false
        }
        if spoken != nil {
            currentMysteryIndex += 1
            spokenFollowHand()
            return true
        }
        // Narration in progress carries into the next mystery. Without
        // this, tapping NEXT mid-narration silently stopped the audio and
        // only the Lock Screen / AirPods route kept playing — the same move
        // behaved differently depending on where you made it.
        pendingRemoteAutoplay = isPlaying
        currentMysteryIndex += 1
        refreshTrackAvailability()
        resetAudioState()
        return true
    }

    /// Returns to the previous mystery (no-op if on first mystery)
    func previousMystery() {
        guard !isFollowing else { return }
        if spoken != nil {
            guard currentMysteryIndex > 0 else { return }
            currentMysteryIndex -= 1
            spokenFollowHand()
            return
        }
        if currentMysteryIndex > 0 {
            pendingRemoteAutoplay = isPlaying
            currentMysteryIndex -= 1
            refreshTrackAvailability()
            resetAudioState()
        }
    }

    /// Keeps the Lock Screen arrows in step with the index the moment it
    /// moves, rather than only after the next load succeeds — a slow or
    /// failed load used to strand the arrows on the previous mystery's
    /// affordances.
    private func refreshTrackAvailability() {
        guard let claim = narrationClaim, claim.isCurrent, claim.navigation != nil else { return }
        claim.navigation?.canGoNext = !isLastMystery
        claim.navigation?.canGoPrevious = !isFirstMystery
    }

    // MARK: - Audio Controls

    /// Loads the audio file for the current meditation. Downloaded copies
    /// win over the network — the bundled URLs are presigned links that
    /// expire, and local files play offline.
    ///
    /// A set's links are signed together and die together, about a day
    /// on. The set says when (`audioExpiry`); a set held past that moment
    /// — resumed from disk, or simply left open — asks the API for a fresh
    /// link before loading rather than meeting the expiry as a 403. A set
    /// that never said (stored before the field was kept) tries its own
    /// link first and refreshes only if that load fails, so the common
    /// case costs no extra round trip.
    @MainActor
    func loadCurrentAudio() async {
        // The spoken Rosary plays the meditation itself, in its place
        guard spoken == nil else { return }
        let generation = flowGeneration
        let asked = currentMeditation?.id

        let meditation = currentMeditation
        guard let meditation,
              let source = await audioSource(for: meditation) else {
            // Only for the mystery still under the hand
            guard !Task.isCancelled, generation == flowGeneration, currentMeditation?.id == asked else { return }
            // A mystery with no narration: stop the previous track, but keep
            // the Lock Screen player and the track arrows alive so the user
            // can still step past a silent mystery without unlocking.
            pendingRemoteAutoplay = false
            let claim = takePlayer()
            audioService.reset(preservingNowPlaying: true)
            // Named as itself, not as the mystery left
            claim.setNowPlayingDetails(
                title: meditation?.displayTitle,
                subtitle: meditationSet.name,
                artworkAssetName: Constants.mysteryImageURL(
                    category: meditationSet.category,
                    index: currentMysteryIndex
                ),
                album: meditationSet.name,
                queueIndex: currentMysteryIndex,
                queueCount: totalMysteries
            )
            attachRemoteNavigation()
            // Nothing to hear, so nothing to wait for before the beads
            meditationHeard()
            return
        }

        // The flow can be left while a link is fetched or an asset
        // loads — nothing this load published may outlive it.
        guard generation == flowGeneration else {
            tearDownIfStillOwner()
            return
        }
        guard isCurrentLoad(of: meditation) else { return }

        var loaded = await load(source.url, for: meditation)

        guard generation == flowGeneration else {
            tearDownIfStillOwner()
            return
        }
        // The hand moved on while this mystery's narration arrived: the
        // newer load answers for the mystery now under it. Taken as this
        // one's failure, it ran the fallbacks over the newer narration and
        // took the newer load's wish to play on, leaving it silent.
        guard isCurrentLoad(of: meditation) else { return }

        // A remote link that would not load may simply have outlived its
        // signature — the set's own link is the stale one whenever the
        // server never said when it would die. One fresh link, one more
        // try; a link that was fresh and still failed is a real outage
        // and is left to say so.
        if !loaded, source.isRefreshable,
           let fresh = await freshAudioURL(for: meditation, voice: refreshVoice(for: meditation)) {
            guard generation == flowGeneration else {
                tearDownIfStillOwner()
                return
            }
            loaded = await load(fresh, for: meditation)
            guard generation == flowGeneration else {
                tearDownIfStillOwner()
                return
            }
            guard isCurrentLoad(of: meditation) else { return }
        }

        // No link would play - most often no signal. A copy saved in
        // another voice is still this meditation, and still a Rosary.
        if !loaded, !source.url.hasPrefix("file:"),
           let saved = OfflineContentService.shared.anyLocalAudio(meditationId: meditation.id) {
            loaded = await load(saved.url.absoluteString, for: meditation)
            guard generation == flowGeneration else {
                tearDownIfStillOwner()
                return
            }
            guard isCurrentLoad(of: meditation) else { return }
        }

        let autoplay = pendingRemoteAutoplay
        pendingRemoteAutoplay = false

        // Navigation is re-armed even after a failed load: the arrows are
        // how a user escapes a mystery whose audio would not come.
        attachRemoteNavigation()

        // A failed load published no track to start.
        guard loaded else { return }

        // A mystery reached from AirPods or the Lock Screen flows straight
        // into its narration — the whole point of hands-off prayer.
        if autoplay {
            narrationClaim?.play()
        }
    }

    /// Whether a load for `meditation` still speaks for the mystery under
    /// the hand: not cancelled (the view's task for a mystery left, a
    /// remote load replaced), and that mystery still the current one
    private func isCurrentLoad(of meditation: Meditation) -> Bool {
        !Task.isCancelled && currentMeditation?.id == meditation.id
    }

    // MARK: - Where the Narration Comes From

    /// One narration's source, and whether a failed load is worth a
    /// second try with a fresh link.
    private struct AudioSource {
        let url: String

        /// True only for the set's own presigned link. A local file can't
        /// be stale, and a link fetched fresh this session already is the
        /// second try.
        let isRefreshable: Bool
    }

    /// The voice the person hears, read at each load so a change made in
    /// the playback sheet takes effect on the next mystery - or at once,
    /// through `narrationVoiceChanged()`.
    private var chosenVoice: String { hostVoice ?? NarrationVoiceCatalog.shared.chosenSlug }

    /// The narration of one meditation in the chosen voice, or in the
    /// voice the meditation has when it lacks the chosen one.
    private func narration(for meditation: Meditation) -> Narration? {
        meditation.playableNarration(preferring: chosenVoice)
    }

    /// The voice the current mystery is actually heard in - the chosen
    /// one, unless this meditation was never recorded in it. What the
    /// tray's "Download" files its copy under.
    var currentNarrationVoice: String {
        guard let meditation = currentMeditation else { return chosenVoice }
        if let answered = freshVoices[meditation.id],
           freshURL(for: meditation, voice: refreshVoice(for: meditation)) != nil {
            return answered
        }
        return narration(for: meditation)?.voice ?? chosenVoice
    }

    /// The voice to ask the server for when refreshing a link. A set that
    /// names its voices is asked for the one being played; a set stored
    /// before voices knows only its legacy link, so it is asked for the
    /// chosen voice, which the server has by now - and falls back from
    /// on its own when it has not.
    private func refreshVoice(for meditation: Meditation) -> String {
        meditation.narrations == nil ? chosenVoice : (narration(for: meditation)?.voice ?? chosenVoice)
    }

    /// Fresh links fetched this session, by meditation and voice, with
    /// when they die. A mystery stepped back to doesn't ask the server
    /// again while its link lives.
    private var freshAudioURLs: [OfflineContentService.AudioKey: (url: String, expiry: Date?)] = [:]

    /// The voice each refreshed link turned out to be in, when the server
    /// said. A legacy set asked for the chosen voice may be answered in
    /// another, and the tray should file a download under the truth.
    private var freshVoices: [Int: String] = [:]

    private func freshURL(for meditation: Meditation, voice: String) -> String? {
        guard let fresh = freshAudioURLs[.init(meditationId: meditation.id, voice: voice)],
              fresh.expiry.map({ $0 > Date() }) ?? true else { return nil }
        return fresh.url
    }

    /// The best remote link for the current narration — the fresh one if
    /// this session fetched it, else the set's own. What the tray's
    /// "Download" saves, so it never saves from a link the player already
    /// found dead. Nil for a mystery with no narration.
    var currentRemoteAudioURL: String? {
        guard let meditation = currentMeditation,
              let narration = narration(for: meditation) else { return nil }
        if let fresh = freshURL(for: meditation, voice: refreshVoice(for: meditation)) {
            return fresh
        }
        // Do not offer a URL that the set has explicitly told us is dead.
        // `loadCurrentAudio` will resolve a new one; until then the menu
        // hides Download rather than starting a guaranteed-to-fail save.
        return meditationSet.audioURLsHaveExpired ? nil : narration.audioUrl
    }

    /// Where the narration comes from, in order: the copy on disk in the
    /// voice being heard; a fresh link already fetched and still live;
    /// the set's own link while it is not known to be dead; a fresh link
    /// once it is; and, when no link can be had, any voice saved on disk
    /// - a Rosary on a plane in the other voice beats silence. Nil for a
    /// mystery with no narration, or whose link is known dead and the
    /// server couldn't replace it — which reads as silence, the same as
    /// offline.
    @MainActor
    private func audioSource(for meditation: Meditation) async -> AudioSource? {
        let offline = OfflineContentService.shared

        // A stored set from before voices names no voice; what is on disk
        // for it is the legacy voice, and `playableNarration` says so.
        guard let narration = narration(for: meditation) else {
            if let saved = offline.anyLocalAudio(meditationId: meditation.id) {
                return AudioSource(url: saved.url.absoluteString, isRefreshable: false)
            }
            return nil
        }

        if let local = offline.localAudioURL(meditationId: meditation.id, voice: narration.voice) {
            return AudioSource(url: local.absoluteString, isRefreshable: false)
        }

        if let fresh = freshURL(for: meditation, voice: refreshVoice(for: meditation)) {
            return AudioSource(url: fresh, isRefreshable: false)
        }

        if meditationSet.audioURLsHaveExpired {
            if let fresh = await freshAudioURL(for: meditation, voice: refreshVoice(for: meditation)) {
                return AudioSource(url: fresh, isRefreshable: false)
            }
            // Known dead and not replaceable right now (offline, or the
            // server is down): a copy in another voice, if one was saved,
            // is the one thing that will play. Failing that the link is
            // still the only thing there is, and the load will say what
            // it can. Asking again after it fails would only fail the
            // same way.
            if let saved = offline.anyLocalAudio(meditationId: meditation.id) {
                return AudioSource(url: saved.url.absoluteString, isRefreshable: false)
            }
            return AudioSource(url: narration.audioUrl, isRefreshable: false)
        }

        // Live as far as anyone knows. If the load says otherwise — the
        // set never said when its links die, or the file behind the link
        // has since been renamed on the server — one fresh link is worth
        // a try before calling it an outage.
        return AudioSource(url: narration.audioUrl, isRefreshable: true)
    }

    /// A freshly signed link for one meditation in one voice from
    /// `GET /api/meditations/:id/audio`, remembered for the session. Nil
    /// when the server can't be reached or has withdrawn the meditation.
    @MainActor
    private func freshAudioURL(for meditation: Meditation, voice: String) async -> String? {
        guard let response = try? await apiService.fetchMeditationAudio(meditationId: meditation.id, voice: voice),
              !response.audioUrl.isEmpty else {
            return nil
        }
        // Keyed by the voice asked for, which is what the lookups use;
        // the voice that came back is what a download would be in.
        freshAudioURLs[.init(meditationId: meditation.id, voice: voice)] =
            (response.audioUrl, response.expiry)
        freshVoices[meditation.id] = response.resolvedVoice
        return response.audioUrl
    }

    /// The person chose another voice mid-Rosary. The mystery under the
    /// hand is loaded again in it, and carries on playing if it was.
    @MainActor
    func narrationVoiceChanged() async {
        // A guest hears the host's voice, whatever is chosen here
        guard !isFollowing else { return }
        hostVoice = nil
        spoken?.voice = nil
        await beginAgainInNewVoice()
    }

    @MainActor
    private func beginAgainInNewVoice() async {
        // Said aloud, or waiting to be for want of this voice's
        // recordings: begun again in the new one, playing only if it was
        if let spoken {
            let keepGoing = isFollowing ? !spoken.isHeldHere : spoken.isPlayingOrAboutTo
            // Taken up at the prayer being said, not at its bead: every
            // opening prayer rests on the first bead and every closing one
            // on the last, so a new voice chosen during the Hail, Holy
            // Queen went back to the fifth decade's Glory Be
            resumeStep = spoken.currentStep
            // The music goes on under the change of voice, for the
            // Rosary in the new voice to take up
            stopSpoken(keepingMusic: true)
            await startSpoken(autoplay: keepGoing)
            return
        }
        if spokenFailure != nil {
            await retrySpoken(autoplay: isPlaying)
            return
        }
        pendingRemoteAutoplay = isPlaying
        resetAudioState()
        await loadCurrentAudio()
    }

    /// Hands one source to the player with this mystery's Lock Screen
    /// details. The same call for the first try and the refreshed one.
    ///
    /// The Lock Screen shows the current mystery's personal painting, just
    /// like the player and reader. Set artwork is reserved for the set's
    /// preview page and never overrides a mystery image.
    @MainActor
    private func load(_ url: String, for meditation: Meditation) async -> Bool {
        guard let address = URL(string: url) else { return false }
        let claim = takePlayer()
        let ready = await claim.load(
            address,
            title: meditation.displayTitle,
            subtitle: meditationSet.name,
            artworkAssetName: Constants.mysteryImageURL(
                category: meditationSet.category,
                index: currentMysteryIndex
            ),
            album: meditationSet.name,
            queueIndex: currentMysteryIndex,
            queueCount: totalMysteries,
            claimNowPlaying: true
        )
        // `load` answers false for the same track asked for twice while
        // its first load is still arriving — the view's task and a remote
        // command's — which is no failure: the claim holding the item is
        // the honest test
        return ready || claim.holdsItem
    }

    /// The flow was left while a load was in flight. Only tear down if
    /// we still own the player: another flow may have taken over while
    /// we awaited, and resetting then would kill *its* audio. The claim
    /// sees to that.
    private func tearDownIfStillOwner() {
        // Disowned by the spoken Rosary, whose voice takes the entry kept
        // for its first prayer: released, it would clear it
        guard spoken == nil else { return }
        narrationClaim?.release()
        narrationClaim = nil
    }

    // MARK: - The Player

    /// The narration's hold on the shared player, as every other flow
    /// holds it: another flow taking the player ends it with notice, and
    /// it ends only its own item when the Rosary is left.
    private var narrationClaim: AudioClaim?

    /// The claim the narration holds, or a new one. Taking it ends
    /// whatever held the player before, its Lock Screen arrows with it.
    @discardableResult
    private func takePlayer() -> AudioClaim {
        if let claim = narrationClaim, claim.isCurrent {
            // Taken off while the spoken Rosary was on its way, and the
            // voice failed or was put down before it took the player
            if claim.onTransport == nil {
                claim.onTransport = { [weak self] request in self?.narrationTransport(request) }
            }
            return claim
        }
        // A meditation is always heard at 1×; the app's speed is the
        // prayers' (the step buttons), and comes back when the claim ends
        let claim = audioService.claim(.prayerFlow, rate: .borrowed(1.0)) { [weak self] in
            self?.narrationClaim = nil
            self?.pendingRemoteAutoplay = false
        }!
        // The one thing the end of a meditation does in the prayer flow:
        // its beads come up. It never moves the Rosary on
        claim.onFinish = { [weak self] in
            self?.meditationHeard()
        }
        // Play and pause from the Lock Screen, the headphones and the car,
        // and headphones pulled out, are the Rosary's own
        claim.onTransport = { [weak self] request in
            self?.narrationTransport(request)
        }
        narrationClaim = claim
        return claim
    }

    /// Play and pause, from the screen or from outside it. A pause also
    /// calls off a mystery's narration still on its way to begin by
    /// itself; a play over a mystery whose narration is not in the player
    /// (it would not load, or another flow took the player) loads it again.
    private func narrationTransport(_ request: AudioService.TransportRequest) {
        let claim = narrationClaim
        switch request {
        case .pause:
            pendingRemoteAutoplay = false
            claim?.pause()
        case .play:
            if let claim, claim.holdsItem {
                claim.play()
            } else if currentMeditation?.hasAudio == true {
                pendingRemoteAutoplay = true
                startRemoteLoad()
            }
        case .toggle:
            narrationTransport(isGoingOn ? .pause : .play)
        }
    }

    /// Sounding, or a mystery on its way to begin by itself
    private var isGoingOn: Bool { (narrationClaim?.isPlaying ?? false) || pendingRemoteAutoplay }

    // MARK: - Prayed Together

    /// The Rosary prayed together this one is part of (`TogetherSession`),
    /// leading or following
    private(set) var together: TogetherSession?

    /// The voice of the host a guest follows, kept after the host has gone
    /// so the Rosary goes on in one voice, until another is chosen here
    private var hostVoice: String?

    /// The host moves this Rosary: nothing on this phone's screen does
    var isFollowing: Bool { together?.isFollowing == true && spokenFailure == nil }
    var isLeading: Bool { together?.isLeading == true }

    /// Another's Rosary, until this phone chooses to go on alone: it leaves
    /// this phone's own unfinished one as it was
    var isAnothers: Bool { together?.role == .guest }

    /// A guest paused here, by the headphones or the Lock Screen
    var isHeldHere: Bool { spoken?.isHeldHere == true }

    /// A guest with only this phone's play to go on (`SpokenRosaryPlayer`)
    var waitsForPlay: Bool { spoken?.waitsForPlay == true }

    /// The Rosary takes its place in one prayed together, before it begins
    func join(_ session: TogetherSession?) { together = session }

    /// Opens this Rosary, wherever it stands, for others to join
    @MainActor
    func leadOthers() {
        guard !isLeading, let form = togetherForm else { return }
        let session = TogetherSession.lead(category: meditationSet.mysteryCategory ?? .joyful, form: form)
        together = session
        spoken?.pray(with: session)
    }

    /// The host has left, and this phone prays on by itself
    @MainActor
    func goAlone() {
        together?.leave()
        together = nil
        spoken?.pray(with: nil)
        if let spoken, !spoken.isPlayingOrAboutTo, !spoken.isFinished { spoken.resume() }
    }

    /// A guest paused here comes back in where the host is
    @MainActor
    func resumeWithHost() { spoken?.resume() }

    func leaveTogether() { together?.leave() }

    /// How a link names this Rosary: nil for one with nothing to hear
    /// together, and for a learner's single decade
    var togetherForm: RosaryInvitation.Form? {
        guard meditationSet.hasAudio, meditationSet.id > 0, decadeLimit == nil, spokenFailure == nil else { return nil }
        return .set(meditationSet.id)
    }

    // MARK: - Hands-Off Navigation

    /// Set when a remote track command changes the mystery, so the next
    /// load starts playing without the phone being touched.
    private var pendingRemoteAutoplay = false

    /// Bumped when the flow is left, so a load already in flight can tell
    /// that it no longer owns the session.
    private var flowGeneration = 0

    /// The load a remote track command started. The view's `.task` is
    /// cancelled for us when the screen goes away; this one is not.
    private var remoteLoadTask: Task<Void, Never>?

    /// Wires AirPods presses and Lock Screen arrows to mystery navigation.
    /// Attached only once a track of ours is actually published: a track
    /// command arriving before that belongs to whatever was Now Playing
    /// before us, replayed at our freshly activated session, rather than
    /// to a person praying.
    ///
    /// Completion stays on-screen only: advancing past the last mystery
    /// from a remote is ignored rather than ending the Rosary.
    ///
    /// The handlers load the next audio themselves instead of leaning on
    /// the view's task — with the phone locked, the view may not
    /// re-evaluate, and the narration must continue regardless. In the
    /// foreground the view's task also fires; the same-URL guard in
    /// AudioService makes the second load a no-op.
    private func attachRemoteNavigation() {
        let claim = takePlayer()
        claim.navigation = AudioNavigation(
            canGoNext: !isLastMystery,
            canGoPrevious: !isFirstMystery,
            onNext: { [weak self] in
                guard let self, !self.isLastMystery else { return }
                self.pendingRemoteAutoplay = true
                self.currentMysteryIndex += 1
                self.refreshTrackAvailability()
                self.onMysteryChanged?(self.currentMysteryIndex)
                self.startRemoteLoad()
            },
            onPrevious: { [weak self] in
                guard let self, !self.isFirstMystery else { return }
                self.pendingRemoteAutoplay = true
                self.currentMysteryIndex -= 1
                self.refreshTrackAvailability()
                self.onMysteryChanged?(self.currentMysteryIndex)
                self.startRemoteLoad()
            }
        )
    }

    /// Fires when a remote command (Lock Screen, AirPods) moves the mystery.
    /// The view's `.task(id:)` does not re-run while the screen is locked, so
    /// without this the resume snapshot never records a remote-driven move
    /// and an interrupted Rosary reopens at the wrong mystery.
    var onMysteryChanged: ((Int) -> Void)?

    /// What to do when another Rosary is begun, in place of pausing
    @ObservationIgnored var onGivesWay: (() -> Void)?

    private func startRemoteLoad() {
        remoteLoadTask?.cancel()
        remoteLoadTask = Task { [weak self] in
            guard !Task.isCancelled else { return }
            await self?.loadCurrentAudio()
        }
    }

    /// Error from the audio layer, surfaced next to the transport
    var audioErrorMessage: String? {
        guard spoken != nil || narrationClaim?.isCurrent == true else { return nil }
        return audioService.errorMessage
    }

    // A bare `togglePlayback` forwarder used to sit here with no callers:
    // the prayer transport drives play/pause through the `isPlaying`
    // binding above, and the consecration flow talks to AudioService
    // directly. The two bindings stay because their setters translate a
    // write into a command — a binding straight to AudioService's stored
    // properties would move the slider without seeking.

    /// Moves the narration on by `seconds`, stopping at the end of the
    /// track. Clamping belongs to the playback layer, so the transport
    /// and the VoiceOver rotor both go through it rather than each
    /// spelling out their own `min`/`max`.
    func skipForward(_ seconds: Double = 10) {
        guard !isFollowing else { return }
        guard spoken == nil else { return audioService.skipForward(seconds) }
        guard let claim = narrationClaim else { return }
        claim.seek(to: min(claim.currentTime + seconds, claim.duration))
    }

    /// One prayer on or back while the Rosary is said aloud
    func stepSpokenPrayer(forward: Bool) {
        spoken?.stepPrayer(forward: forward)
    }

    /// Moves the narration back by `seconds`, stopping at the beginning.
    func skipBackward(_ seconds: Double = 10) {
        guard !isFollowing else { return }
        guard spoken == nil else { return audioService.skipBackward(seconds) }
        guard let claim = narrationClaim else { return }
        claim.seek(to: max(claim.currentTime - seconds, 0))
    }

    /// Resets audio state when changing mysteries. The Lock Screen player
    /// survives the gap — the next mystery's load republishes over it.
    ///
    /// The player is put down whether or not a recording is in it, so a
    /// load that failed on the mystery left takes its error with it: kept,
    /// it stood over the next mystery and counted its beads as unlocked.
    private func resetAudioState() {
        guard let claim = narrationClaim, claim.isCurrent else { return }
        audioService.reset(preservingNowPlaying: true)
    }

    // MARK: - Completion

    /// Whether the completion has already been sent (guards double-taps)
    private var hasRecordedCompletion = false

    /// Tells the server this Rosary was finished, at most once
    func reportCompletion() {
        guard !hasRecordedCompletion else { return }
        hasRecordedCompletion = true
        // A single decade is not a finished Rosary, and is not reported
        guard decadeLimit == nil else { return }
        reporter.finished(CompletionRequest(set: meditationSet, prayedAloud: isPrayedAloud))
    }

    /// Stops any playing meditation audio and hands the audio session back
    /// to the system; call when leaving the prayer flow. The session stays
    /// (`handingBack` false) when something else of the app's is already
    /// sounding in it.
    func stopAudio(handingBack: Bool = true) {
        // Disown any load still in flight before tearing down, so it
        // can't republish Now Playing or start narration over the screen
        // the user just moved to.
        flowGeneration &+= 1
        remoteLoadTask?.cancel()
        remoteLoadTask = nil
        pendingRemoteAutoplay = false

        onMysteryChanged = nil

        if let spoken {
            spoken.stop()
            self.spoken = nil
            // The step it reached stays on the snapshot to resume at
            PrayerResumeService.shared.endSpokenSteps(forgettingStep: false)
            // The meditation's claim, kept for the voice's first prayer,
            // when the Rosary is left before the voice took the player:
            // left standing, its entry stayed with a play that did nothing
            narrationClaim?.release()
            narrationClaim = nil
            if handingBack, !audioService.isSounding { audioService.deactivateSession() }
            return
        }

        // Only the claim's own item is stopped and the Lock Screen cleared
        // — a late teardown must not silence a flow the user has moved on to.
        narrationClaim?.release()
        narrationClaim = nil
    }

    /// Seconds actually spent praying: earlier segments plus this one.
    /// Interruption gaps between segments are never counted.
    var sessionDuration: Int {
        priorSeconds + Int(Date().timeIntervalSince(segmentStart))
    }
}

// MARK: - The Rosary Said Aloud

extension PrayerSessionViewModel: SpokenRosaryHost {

    /// Turns the spoken Rosary on or off for this session: every prayer
    /// said aloud around the meditations, as `SimpleRosary.praysAloud`
    /// decides. Turning it off hands the mystery back to its own narration.
    ///
    /// On arrival, PRAY was the word to begin, and the voice begins. Turned
    /// on later it carries on only if the meditation was playing, and
    /// otherwise waits at the hand's place for play, the way a new voice
    /// does.
    @MainActor
    func setPrayAloud(_ on: Bool) async {
        let arriving = !prayAloudSettled
        prayAloudSettled = true
        if on, spoken == nil {
            await startSpoken(autoplay: arriving || audioService.isPlaying)
        } else if !on, spoken != nil || spokenFailure != nil {
            let wasSpeaking = spoken != nil
            stopSpoken()
            // The hand keeps the place from here
            PrayerResumeService.shared.endSpokenSteps(forgettingStep: true)
            if wasSpeaking { await loadCurrentAudio() }
        }
    }

    /// The recordings being fetched before the spoken Rosary begins. Nil
    /// while it is saying the Rosary, could not begin, or is off.
    var spokenStatus: String? {
        guard case .preparing(let done, let total) = spoken?.phase else { return nil }
        // A share, not a count of files: "12 of 63" counts recordings,
        // which is nothing the person praying knows about
        guard total > 0 else {
            return String(
                localized: "Getting the prayers ready…",
                comment: "Prayer screen: while the recorded prayers are fetched before the Rosary is said aloud"
            )
        }
        return String(
            localized: "Getting the prayers ready · \(done * 100 / total)%",
            comment: "Prayer screen: while the recorded prayers are fetched, with how far it has gone as a percentage"
        )
    }

    /// The last Amen has been said aloud; AMEN is waiting to be tapped
    var isSpokenFinished: Bool { spoken?.isFinished ?? false }

    /// Tries the spoken Rosary again after it could not begin: from the
    /// notice's own button, which means "go", or because another voice
    /// was chosen, when it carries on only if the meditation was playing
    @MainActor
    func retrySpoken(autoplay: Bool = true) async {
        guard spokenFailure != nil else { return }
        await startSpoken(autoplay: autoplay)
    }

    /// What is being said right now: "Hail Mary · 3 of 10"
    var spokenCaption: String? {
        guard let spoken, spoken.phase == .running || spoken.phase == .finished,
              let segment = spoken.currentSegment else { return nil }
        switch segment.phase {
        case .opening:
            return String(
                localized: "Opening prayers · \(segment.caption)",
                comment: "Prayer screen, said aloud: the opening prayers, then the prayer being said, like Opening prayers · The Apostles' Creed"
            )
        case .closing:
            return String(
                localized: "Closing prayers · \(segment.caption)",
                comment: "Prayer screen, said aloud: the closing prayers, then the prayer being said, like Closing prayers · Hail, Holy Queen"
            )
        case .decade: return segment.caption
        }
    }

    var isPrayingAloud: Bool { spoken != nil }

    /// While the voice says the opening prayers, or waits on its
    /// recordings, the hand has nowhere to go: a swipe, a tap on the
    /// reader's bead row, the rotor's Next bead or the arrow to the next
    /// mystery skipped the Creed and the whole first decade with it, or
    /// was undone a moment later when the voice began where it had meant
    /// to. Only the player's own previous and next prayer buttons move
    /// the Rosary then.
    var voiceHoldsHand: Bool {
        spokenStatus != nil || spokenPendant?.phase == .opening
    }

    /// Whether what is sounding is this mystery's meditation, which the
    /// reader's page follows. Always, when only the meditation is read
    /// aloud; said aloud, only while the voice is on the meditation —
    /// the page once ran top to bottom under every Hail Mary, and back.
    var isHearingMeditation: Bool {
        guard let spoken else { return true }
        return spoken.currentSegment?.kind == .meditation
    }

    /// While the Rosary is said aloud and the voice is not on a bead's
    /// own prayer, the bead under the hand is named for what is being
    /// said instead: the words that open a decade — its announcement, or
    /// the meditation — on the Our Father bead, whose Our Father has not
    /// begun; and the opening and closing prayers, said on the pendant
    /// rather than on the strand (the closing ones on the final bead,
    /// which the Glory Be's name went on claiming through the Hail, Holy
    /// Queen). Nil otherwise.
    var spokenBeadLines: [String]? {
        guard let spoken else { return nil }
        // Keys of their own, so a language may set the two lines in its
        // own order (Spanish: Oraciones / finales)
        let closingLines = [
            String(localized: "strand.closing.line1", defaultValue: "Closing", comment: "Strand margin, first of two short lines naming the prayers after the last decade (English: Closing / Prayers); a language may put the noun first"),
            String(localized: "strand.closing.line2", defaultValue: "Prayers", comment: "Strand margin, second of two short lines naming the prayers after the last decade (English: Closing / Prayers)"),
        ]
        if spoken.phase == .finished { return closingLines }
        guard spoken.phase == .running || spokenStatus != nil,
              let segment = spoken.currentSegment else { return nil }
        switch segment.phase {
        case .opening:
            return [
                String(localized: "strand.opening.line1", defaultValue: "Opening", comment: "Strand margin, first of two short lines naming the prayers on the cross and first beads (English: Opening / Prayers); a language may put the noun first"),
                String(localized: "strand.opening.line2", defaultValue: "Prayers", comment: "Strand margin, second of two short lines naming the prayers on the cross and first beads (English: Opening / Prayers)"),
            ]
        case .closing: return closingLines
        case .decade: break
        }
        switch segment.kind {
        case .announcement:
            return [
                segment.mysteryKey.hasPrefix("seven_sorrows")
                    ? String(localized: "The Sorrow", comment: "Strand margin, said aloud: the bead is named for the sorrow being announced")
                    : String(localized: "The Mystery", comment: "Strand margin, said aloud: the bead is named for the mystery being announced")
            ]
        case .meditation:
            return [String(localized: "Meditation", comment: "Strand margin, said aloud: the bead is named for the meditation being read")]
        default:
            return nil
        }
    }

    /// The opening or closing prayer being said, while it is: the screen
    /// draws the pendant and names the prayer in place of the mystery
    var spokenPendant: SpokenPendant? { spoken?.pendant }

    @MainActor
    fileprivate func startSpoken(autoplay: Bool = true) async {
        let category = meditationSet.mysteryCategory ?? .joyful
        let keys = (meditationSet.meditations ?? []).prefix(totalMysteries).enumerated().map { index, meditation in
            meditation.mystery.map { "\($0.category.lowercased())_\($0.order)" }
                ?? "\(category.rawValue)_\(index + 1)"
        }
        // A failure left from the last try says nothing of this one, and
        // while it stands no guest is following
        spokenFailure = nil
        // A guest prays the host's Rosary: its voice, and its prayers after
        let hosts = isFollowing ? together?.rosary : nil
        if let hosts { hostVoice = hosts.voice }
        let extras = hosts?.closingExtras ?? UserSettings.shared.closingExtras
        let script = SpokenRosaryScript.build(
            category: category,
            mysteryKeys: keys,
            hailMarys: hailMarys,
            style: .meditation,
            extras: extras
        )

        // The meditation's own narration and its Lock Screen arrows give
        // way to the whole Rosary's. A narration load still in flight is
        // disowned first, so it cannot re-arm its arrows over the voice.
        flowGeneration &+= 1
        remoteLoadTask?.cancel()
        pendingRemoteAutoplay = false
        // Its item out and its arrows off, the Lock Screen entry kept for
        // the voice's first prayer; the voice's load ends the claim
        if let claim = narrationClaim, claim.isCurrent {
            claim.unload(preservingNowPlaying: true)
            claim.navigation = nil
            claim.onTransport = nil
        }

        let player = SpokenRosaryPlayer(script: script, host: self, audio: audioService)
        player.voice = hostVoice
        player.extras = extras
        player.pray(with: together)
        spoken = player
        isPrayedAloud = true
        // In Silence, chosen in the introduction: the voice begins muted
        // and the speaker brings it back
        if UserSettings.shared.rosaryBeginsMuted { player.setMuted(true) }
        // The meditations' timings are fetched beside the voice, never
        // before its first word: the opening prayers are said while they
        // arrive, and a meditation reached without them is simply unlit
        Task { [weak self] in await self?.fetchTimedNarrations() }
        // The step an interrupted Rosary stopped on, only while the hand
        // still stands where it stopped: turned on after the hand has
        // moved on, the voice would take it back there
        let step = resumeStep.flatMap {
            $0.mystery == currentMysteryIndex && $0.bead == currentBeadIndex ? $0 : nil
        }
        resumeStep = nil
        let still = stillSince
        stillSince = nil
        await player.start(
            mystery: currentMysteryIndex,
            bead: currentBeadIndex,
            autoplay: autoplay,
            resumingAt: step,
            stillSince: still
        )

        // No recordings to be had: the meditation is still a Rosary, so
        // its own narration comes back, with a word as to why
        if case .failed(let failure) = player.phase, spoken === player {
            // Put down, so music begun while its recordings were fetched
            // goes with it
            player.stop()
            spoken = nil
            spokenFailure = failure
            isPrayedAloud = false
            // The voice that began muted is gone and its speaker with
            // it: the narration must not inherit a mute nothing can lift
            audioService.isMuted = false
            await loadCurrentAudio()
        }
    }

    @MainActor
    fileprivate func stopSpoken(keepingMusic: Bool = false) {
        spoken?.stop(keepingMusic: keepingMusic)
        spoken = nil
        spokenFailure = nil
        isPrayedAloud = false
    }

    /// The hand was moved on the strand; the voice goes there too
    @MainActor
    fileprivate func spokenFollowHand() {
        spoken?.move(toMystery: currentMysteryIndex, bead: currentBeadIndex)
    }

    // MARK: SpokenRosaryHost

    func spokenRosaryMoved(mystery: Int, bead: Int) {
        if currentMysteryIndex != mystery {
            currentMysteryIndex = mystery
            // The view's own task does not run with the phone locked, and
            // the resume snapshot must still follow the voice
            onMysteryChanged?(mystery)
        }
        if currentBeadIndex != bead {
            currentBeadIndex = bead
        }
    }

    func spokenMeditationURL(decade: Int) async -> String? {
        guard let meditations = meditationSet.meditations,
              meditations.indices.contains(decade) else { return nil }
        return await audioSource(for: meditations[decade])?.url
    }

    /// After a link would not load, the silent player's two fallbacks,
    /// in its order: a freshly signed link, for one that outlived its
    /// signature; then — most often no signal — a copy saved on the
    /// device in another voice. Said aloud, the meditation was once
    /// passed over in silence where the silent player would have played
    /// that copy.
    func spokenMeditationFallbackURL(decade: Int, failed: String) async -> String? {
        guard let meditations = meditationSet.meditations,
              meditations.indices.contains(decade),
              !failed.hasPrefix("file:") else { return nil }
        let meditation = meditations[decade]
        if let fresh = await freshAudioURL(for: meditation, voice: refreshVoice(for: meditation)),
           fresh != failed {
            return fresh
        }
        return OfflineContentService.shared.anyLocalAudio(meditationId: meditation.id)?.url.absoluteString
    }

    var spokenRosaryTitle: String { meditationSet.name }

    func spokenMysteryName(decade: Int) -> String? {
        meditationSet.meditations.flatMap { $0.indices.contains(decade) ? $0[decade].mystery?.name : nil }
    }

    func spokenArtwork(decade: Int) -> String? {
        Constants.mysteryImageURL(category: meditationSet.category, index: decade)
    }

    /// A Rosary open on the phone waits, paused, on its own page; the car's
    /// has no page and is put down (`CarRosary`)
    func spokenRosaryGivesWay() {
        if let onGivesWay { return onGivesWay() }
        spoken?.pause()
        // Said to its end, and only its page has yet to close: nothing is
        // left of it to continue
        if decadeLimit == nil, !isAnothers, isSpokenFinished { PrayerResumeService.shared.clear() }
    }

    func spokenRosaryNeedsNewScript() {
        timedNarrations = [:]
        hostVoice = together?.rosary?.voice
        Task { await beginAgainInNewVoice() }
    }

    func spokenRosaryReached(_ step: SpokenStep) {
        // A single decade keeps no place, and leaves an unfinished
        // Rosary's place as it was
        guard decadeLimit == nil, !isAnothers else { return }
        PrayerResumeService.shared.updateSpokenStep(
            step,
            kind: .meditationSet,
            setId: meditationSet.id,
            category: meditationSet.category
        )
    }
}

// MARK: - The Simple Rosary

extension PrayerSessionViewModel {

    /// The parts of this Rosary the pill at the top goes to
    var stops: [RosaryStop] {
        RosaryStop.all(decades: totalMysteries, includesPendant: spoken != nil || pendantShown)
    }

    /// The part the hand is on
    var currentStop: RosaryStop {
        if let spoken, spoken.phase == .running || spoken.phase == .finished,
           let stop = RosaryStop.spoken(at: spoken.index, in: spoken.script) {
            return stop
        }
        switch currentPendantStep {
        case .opening: return .opening
        case .closing: return .closing
        case nil: return .mystery(currentMysteryIndex)
        }
    }

    /// Goes to a part of the Rosary: said aloud, the voice goes there;
    /// read, the hand does
    func jump(to stop: RosaryStop) {
        guard !isFollowing else { return }
        if let spoken {
            spoken.jump(to: stop)
            return
        }
        switch stop {
        case .opening:
            currentMysteryIndex = 0
            if pendantShown, let first = silentPendant.firstOpening { pendantStep = first }
        case .mystery(let n):
            guard n >= 0, n < totalMysteries else { return }
            currentMysteryIndex = n
        case .between:
            // Only a spoken novena day has parts between the decades
            return
        case .closing:
            currentMysteryIndex = max(totalMysteries - 1, 0)
            currentBeadIndex = strand.gloryBe
            if pendantShown, let first = silentPendant.firstClosing { pendantStep = first }
        }
    }

    /// The voice muted: the Rosary goes on at the recording's pace
    var isMuted: Bool { spoken?.isMuted ?? false }

    /// Muted, the words and beads come back: with the voice silent they
    /// are the only way to follow (Abraham, 17 Nov 2026: "when I click mute
    /// it should just default to showing the words and beads"). Hiding the
    /// words never mutes.
    func toggleMuted() {
        let muting = !(spoken?.isMuted ?? false)
        spoken?.setMuted(muting)
        // The speaker is where In Silence, chosen in the introduction,
        // is changed afterwards
        if spoken != nil { UserSettings.shared.rosaryBeginsMuted = muting }
        if muting, spoken != nil { UserSettings.shared.rosaryShowsWordsAndBeads = true }
    }

    /// The timed lines of what is being said, and the line being said
    /// now; nil for a recording that has not been timed
    var spokenTimings: [TimedLine]? { spoken?.currentTimings }

    var spokenHighlightedLine: Int? {
        SimpleRosary.highlightedLine(timings: spoken?.currentTimings, at: spoken?.elapsed ?? 0)
    }

    /// How far through the lit line the voice is, for a line taller
    /// than the words
    var spokenLineProgress: Double? {
        SimpleRosary.litLineProgress(timings: spoken?.currentTimings, at: spoken?.elapsed ?? 0)
    }

    /// Where the recording being said stands, in its own seconds, and
    /// whether it is sounding: what a page that follows the voice sets
    /// its clock by (`PlaybackClock`)
    var spokenElapsed: Double { spoken?.elapsed ?? 0 }

    var isVoiceSounding: Bool { spoken != nil && AudioService.shared.isPlaying }

    /// Whether the voice is reading this mystery's meditation now
    var isSpeakingMeditation: Bool {
        spoken?.currentSegment?.kind == .meditation
    }

    /// The meditations' timed narrations, from the v2 API, once a Rosary
    /// begins aloud. Silent on failure: the words are then not lit.
    @MainActor
    func fetchTimedNarrations() async {
        let ids = (meditationSet.meditations ?? []).map(\.id).filter { $0 > 0 }
        guard !ids.isEmpty, timedNarrations.isEmpty else { return }
        let voice = chosenVoice
        guard let answer = try? await APIService.shared.fetchTimedNarrations(meditationIds: ids, voice: voice) else { return }
        timedNarrations = Dictionary(answer.map { ($0.meditationId, $0) }, uniquingKeysWith: { first, _ in first })
        spoken?.refreshMeditationTimings()
    }

    func spokenMeditationTimings(decade: Int, url: String) -> [TimedLine]? {
        guard let meditations = meditationSet.meditations, meditations.indices.contains(decade),
              let timed = timedNarrations[meditations[decade].id],
              let lines = timed.lines, !lines.isEmpty
        else { return nil }
        // The lines belong to one recording: the voice it is in must be
        // the voice being heard
        guard url.contains("/\(timed.voice)/") || url.contains("_\(timed.voice).") else { return nil }
        return lines
    }
}
