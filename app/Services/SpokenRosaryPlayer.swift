//
//  SpokenRosaryPlayer.swift
//  Lumen Viae
//
//  Prays a whole Rosary aloud: walks a SpokenRosaryScript segment by
//  segment through AudioService, moving the hand on the strand as the
//  voice reaches each bead, so a person can pray with the phone in a
//  pocket and still find the screen where the voice is.
//
//  It sits above AudioService rather than inside it. The service plays one
//  track; the Rosary is seventy of them with a breath between each, and
//  the service's own end-of-track rule — a meditation ending never moves
//  the Rosary on — is right for the silent player and wrong here. So the
//  player takes track navigation under its own owner token while it runs
//  and hands it back when it stops, and the prayer screen's own narration
//  loading stands aside for as long as it is running.
//
//  The Rosary is never finished by the player. The last Amen leaves the
//  hand on the final bead, where AMEN is tapped as it always is: a
//  completion is something a person does, not something a recording
//  reaches.
//

import AVFoundation
import Foundation
import UIKit

/// What the player needs from the screen it prays for.
@MainActor
protocol SpokenRosaryHost: AnyObject {
    /// The voice has reached a bead; move the hand to it
    func spokenRosaryMoved(mystery: Int, bead: Int)

    /// The narrated meditation for a decade, or nil for none
    func spokenMeditationURL(decade: Int) async -> String?

    /// Somewhere else to hear a decade's meditation after `failed` would
    /// not load, or nil to pass over it
    func spokenMeditationFallbackURL(decade: Int, failed: String) async -> String?

    /// What the Lock Screen calls the Rosary: the set, or the devotion
    var spokenRosaryTitle: String { get }

    /// The mystery's name, for the Lock Screen while it is announced
    func spokenMysteryName(decade: Int) -> String?

    /// The painting for a decade, as an asset name or URL
    func spokenArtwork(decade: Int) -> String?

    /// The voice has begun a step of the script, or the hand has moved
    /// it to one: the place to come back to after an interruption
    func spokenRosaryReached(_ step: SpokenStep)

    /// The timed lines of the meditation recording at `url`, for the
    /// simple Rosary to light its words by; nil when that recording has
    /// not been timed
    func spokenMeditationTimings(decade: Int, url: String) -> [TimedLine]?

    /// The app's link back to this Rosary, for the Lock Screen's Live
    /// Activity once the Rosary is no longer open
    var spokenRosaryLink: String { get }

    /// Another Rosary is about to be said: this one stands aside
    func spokenRosaryGivesWay()

    /// The host of a Rosary prayed together chose another voice, or other
    /// prayers after it: a guest's is built again, at its place
    func spokenRosaryNeedsNewScript()
}

extension SpokenRosaryHost {
    /// A Rosary with no meditations — the Scriptural Rosary, the Rosary
    /// Aloud — has nothing to fall back to
    func spokenMeditationFallbackURL(decade: Int, failed: String) async -> String? { nil }

    /// A Rosary with no meditations has none to time
    func spokenMeditationTimings(decade: Int, url: String) -> [TimedLine]? { nil }

    /// The Rosary left off today, where it stopped
    var spokenRosaryLink: String { "lumenviae://rosary/continue" }

    func spokenRosaryGivesWay() {}

    func spokenRosaryNeedsNewScript() {}
}

@Observable
final class SpokenRosaryPlayer {

    enum Phase: Equatable {
        case idle
        /// Fetching the recordings; files saved of files missing
        case preparing(done: Int, total: Int)
        case running
        /// The last Amen has been said
        case finished
        case failed(Failure)
    }

    /// Why the spoken Rosary could not begin, told in the listener's
    /// terms: what is wrong, and what the screen offers to put it right.
    enum Failure: Equatable {
        /// No connection, and the recordings were never downloaded
        case offline
        /// The server has no recordings in the chosen voice yet
        case notRecorded

        var message: String {
            switch self {
            case .offline:
                return String(
                    localized: "You're offline. The Rosary's voice needs the internet the first time.",
                    comment: "Prayer screen notice when the Rosary cannot be said aloud: no connection and the recordings were never downloaded"
                )
            case .notRecorded:
                return String(
                    localized: "The Rosary isn't recorded in this voice yet. Choose another voice.",
                    comment: "Prayer screen notice when the Rosary cannot be said aloud: no recordings in the chosen narration voice"
                )
            }
        }
    }

    /// The Rosary under way, wherever it was begun: a page of the phone, or
    /// the car (`CarRosary`). One is said at a time.
    private(set) static weak var underWay: SpokenRosaryPlayer?

    /// No other Rosary is under way: what they share, the speaker and the
    /// Lock Screen's Rosary, is this one's to change
    private var isAlone: Bool { Self.underWay == nil || Self.underWay === self }

    // MARK: - State

    private(set) var phase: Phase = .idle

    let script: [SpokenSegment]

    /// The segment being said, or about to be
    private(set) var index = 0

    var currentSegment: SpokenSegment? {
        script.indices.contains(index) ? script[index] : nil
    }

    /// The opening or closing prayer under way, for the pendant the screen
    /// draws in place of a mystery's painting. Shown while the recordings
    /// are still being fetched too, so a Rosary begun from the cross
    /// opens on the cross; and kept after the last Amen, so it ends on
    /// the cross too, rather than the last mystery's painting coming
    /// back under the closing prayers once they are over.
    var pendant: SpokenPendant? {
        let shown: SpokenSegment?
        switch phase {
        case .preparing, .running: shown = currentSegment
        case .finished: shown = script.last
        case .idle, .failed: return nil
        }
        guard let segment = shown, segment.phase != .decade,
              case .prayer(let id) = segment.kind else { return nil }
        return SpokenPendant(
            phase: segment.phase,
            prayerID: id,
            title: segment.caption,
            place: segment.place,
            isChaplet: isChaplet
        )
    }

    /// The Seven Sorrows chaplet, which opens without the Creed. Fixed
    /// by the script, so found once rather than on every read of the
    /// pendant, which the screen makes on every draw.
    private let isChaplet: Bool

    /// Where the Rosary stands: what the host keeps to come back to
    var currentStep: SpokenStep? {
        guard let segment = currentSegment else { return nil }
        return SpokenStep(
            index: index,
            mystery: segment.mystery,
            bead: segment.bead,
            caption: segment.caption,
            kind: segment.kind.key
        )
    }

    /// Between two segments, in the breath before the next begins
    private(set) var inPause = false

    /// In the stillness before the first word (`Stillness`): the Rosary
    /// has begun, and nothing is said yet
    private(set) var isStill = false

    // MARK: Held Words

    /// On words with no recording (`HeldWords`): when the hold ends and
    /// the voice goes on, while it runs
    private(set) var holdEnds: Date?
    /// The whole reading time of the words being held, for the ring
    private(set) var holdTotal: Double = 0
    /// What was left of the hold when it was paused
    private(set) var holdPausedRemaining: Double?

    /// How much of the hold has run, 0 to 1, for the ring around play
    func holdProgress(at now: Date = Date()) -> Double? {
        guard holdTotal > 0 else { return nil }
        if let ends = holdEnds { return min(1, max(0, 1 - ends.timeIntervalSince(now) / holdTotal)) }
        if let left = holdPausedRemaining { return min(1, max(0, 1 - left / holdTotal)) }
        return nil
    }

    private func clearHold() {
        holdEnds = nil
        holdTotal = 0
        holdPausedRemaining = nil
    }

    /// Finding and loading the segment about to be said: a meditation's
    /// link can take a round trip. The Rosary is going on, not paused,
    /// and a pause here must hold it.
    private(set) var isFetching = false

    /// Paused by the person during that breath, so resuming goes on to
    /// the next segment rather than replaying the last
    private var heldInPause = false

    /// Moved by hand while paused: resuming starts the new place from its
    /// beginning
    private var restartOnResume = false

    /// When the voice was last paused by hand, for a meditation taken up
    /// again at its sentence after a long pause (`TimedLine.resumeTime`)
    private var pausedAt: Date?

    /// Whether the voice will be saying the Rosary once its recordings
    /// are in hand: true from a start that plays, through the fetch
    private var playsWhenReady = true

    /// The last Amen has been said and the hand rests on the final bead,
    /// waiting for AMEN
    var isFinished: Bool { phase == .finished }

    // MARK: - Muted, and the Words Lit (the simple Rosary)

    /// The simple Rosary's speaker: muted, every recording still plays
    /// to its end with no sound, so the Rosary goes on at the voice's
    /// own pace and the hand moves as it would aloud
    private(set) var isMuted = false

    /// The timed lines of the recording being said, from the server; nil
    /// when it has none, and then nothing is lit
    private(set) var currentTimings: [TimedLine]?

    /// The lines the server timed for each recorded prayer
    private var timings: [RosaryAudioPack.ClipID: [TimedLine]] = [:]

    /// How far into the recording being said the voice is, for the line
    /// to light
    ///
    /// A recording heard to its end stands at its end until the next one
    /// begins: the player is wound back to its start there, and read from
    /// it, the first line lit again through the breath, the words jumping
    /// back to their top before the next prayer came.
    var elapsed: Double {
        guard ownsPlayer else { return 0 }
        if saidToEnd { return currentTimings?.last?.end ?? audio.currentTime }
        return audio.currentTime
    }

    /// The recording at the Rosary's place has been heard to its end, and
    /// the next has not begun
    private var saidToEnd = false

    /// The meditations' timings came after the voice began (they are
    /// fetched beside it): a meditation being said picks its lines up now
    @MainActor
    func refreshMeditationTimings() {
        guard ownsPlayer, let segment = currentSegment, segment.kind == .meditation,
              let url = audio.currentURL?.absoluteString
        else { return }
        currentTimings = host?.spokenMeditationTimings(decade: segment.mystery, url: url)
        keepTimeWithLines()
    }

    /// Each line is lit as the voice begins it, not at the clock's next
    /// tick
    @MainActor
    private func keepTimeWithLines() {
        audio.keepTime(at: currentTimings?.map(\.start) ?? [])
    }

    @MainActor
    func setMuted(_ muted: Bool) {
        isMuted = muted
        if isAlone { audio.isMuted = muted }
    }

    /// Goes to a part of the Rosary from the pill at the top: the opening
    /// prayers, a mystery's announcement (its meditation follows), or the
    /// closing prayers. The voice begins there at once: choosing a part
    /// is asking to pray it (a sheet over the player could leave it
    /// paused under the choice, and the part chosen then never began).
    @MainActor
    func jump(to stop: RosaryStop) {
        guard !follows else { return }
        if phase == .finished { phase = .running }
        guard phase == .running, let target = stop.scriptIndex(in: script) else { return }
        takeOver()
        generation &+= 1
        advanceTask?.cancel()
        inPause = false
        heldInPause = false
        restartOnResume = false
        clearHold()
        index = target
        currentTimings = nil
        if let segment = currentSegment {
            host?.spokenRosaryMoved(mystery: segment.mystery, bead: segment.bead)
        }
        reportStep()
        sayCurrentSoon()
    }

    /// Whether the Rosary is being said, or is about to be: what a
    /// restart in another voice should carry on doing
    var isPlayingOrAboutTo: Bool {
        if case .preparing = phase { return playsWhenReady }
        return isPlaying
    }

    /// Whether the Rosary is being said right now — speaking, finding
    /// the next prayer, or in the breath between two. What the play
    /// button shows.
    var isPlaying: Bool {
        guard phase == .running else { return false }
        return isStill || isFetching || holdEnds != nil || (inPause && !heldInPause) || (ownsPlayer && audio.isPlaying)
    }

    // MARK: - The Music Beneath

    /// What the music beneath the voice should do now (`BackgroundMusic`):
    /// on while the Rosary is heard, the stillness included; silent with
    /// the speaker; fading out after the last Amen
    var musicCue: BackgroundMusic.Cue {
        let preparing: Bool
        if case .preparing = phase { preparing = true } else { preparing = false }
        return BackgroundMusic.Cue(
            track: UserSettings.shared.backgroundMusic,
            playing: isPlayingOrAboutTo,
            muted: isMuted,
            finished: phase == .finished,
            still: preparing || isStill
        )
    }

    /// Whether this Rosary has sounded any music, so a Rosary with none
    /// never builds the music's player
    private var musicStarted = false
    /// From the start until the Rosary is put down: a Rosary stopped no
    /// longer tells the music anything, so a change it sees afterwards
    /// (the track chosen on another page) cannot reach the next one's
    private var watchingMusic = false
    /// The cue last told to the music: the observation fires on every
    /// write to what the cue reads, and a fade must not restart for those
    private var lastMusicCue: BackgroundMusic.Cue?
    /// The music going quiet, held for `BackgroundMusic.settle` in case
    /// the Rosary is only handing one recording to the next
    private var musicSettling: Task<Void, Never>?

    /// The music follows this Rosary by this name, so a Rosary put down
    /// late cannot stop another's music
    private var musicOwner: AnyHashable { AnyHashable(owner) }

    /// Follows `musicCue` until the Rosary stops: every change to what it
    /// reads tells the music, and watches again
    @MainActor
    private func watchMusic() {
        guard !watchingMusic else { return }
        watchingMusic = true
        observeMusic()
        syncMusic()
    }

    @MainActor
    private func observeMusic() {
        withObservationTracking {
            _ = musicCue
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.watchingMusic else { return }
                self.syncMusic()
                self.observeMusic()
            }
        }
    }

    /// Tells the music what the Rosary is doing now. The music going quiet
    /// while the Rosary goes on waits a moment first (`settle`): a pause by
    /// hand tells it at once (`syncMusicNow`).
    @MainActor
    private func syncMusic() {
        let cue = musicCue
        // Music another Rosary left playing (a voice changed) is this
        // one's to follow from its first cue
        guard cue.audible || musicStarted || BackgroundMusicPlayer.shared.isLoaded else { return }
        guard cue != lastMusicCue else {
            musicSettling?.cancel()
            musicSettling = nil
            return
        }
        if BackgroundMusic.waitsToSettle(from: lastMusicCue, to: cue) {
            guard musicSettling == nil else { return }
            musicSettling = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(BackgroundMusic.settle))
                guard let self, !Task.isCancelled, self.watchingMusic else { return }
                self.musicSettling = nil
                self.tellMusic(self.musicCue)
            }
            return
        }
        tellMusic(cue)
    }

    @MainActor
    private func syncMusicNow() {
        guard watchingMusic else { return }
        tellMusic(musicCue)
    }

    @MainActor
    private func tellMusic(_ cue: BackgroundMusic.Cue) {
        musicSettling?.cancel()
        musicSettling = nil
        guard cue.audible || musicStarted || BackgroundMusicPlayer.shared.isLoaded,
              cue != lastMusicCue else { return }
        musicStarted = true
        lastMusicCue = cue
        BackgroundMusicPlayer.shared.follow(cue, for: musicOwner)
    }

    // MARK: - Prayed Together

    /// The Rosary prayed together this one is part of (`TogetherSession`):
    /// leading, it tells the session where it stands; following, it is
    /// moved by the host alone
    private(set) var together: TogetherSession?

    /// The voice to be said in, when it is not the reader's own choice: a
    /// guest hears the host's
    var voice: String?

    /// The prayers this script ends on, told to the guests
    var extras: [RosaryClosingExtra] = []

    private var follows: Bool { together?.isFollowing == true }

    /// A guest paused here, from the Lock Screen or the headphones: the
    /// host moves this Rosary again once play is pressed
    private(set) var isHeldHere = false

    /// A guest in silence with only this phone to end it: paused here, or
    /// paused by a host who cannot be reached now to play again
    var waitsForPlay: Bool {
        if isHeldHere { return true }
        guard let together, follows, phase == .running, !isPlaying else { return false }
        return !(together.isConnected && together.hostIsHere)
    }

    /// Compares the two phones every couple of seconds while together
    private var comparing: Task<Void, Never>?

    // A silence playing on beneath a guest's Rosary. The phone is most often
    // locked, and iOS suspends an app that sounds nothing: a host's pause, or
    // a new voice being fetched, would leave it deaf to the host's play.

    @ObservationIgnored private var vigil: AVAudioPlayer?

    var keepsVigil: Bool {
        guard follows, !isHeldHere else { return false }
        switch phase {
        case .preparing, .running: return true
        default: return false
        }
    }

    @MainActor
    private func keepVigil() {
        guard keepsVigil, audio.integratesWithSystem else {
            vigil?.stop()
            vigil = nil
            return
        }
        if vigil == nil, let silence = Bundle.main.url(forResource: "chant_silence", withExtension: "m4a") {
            vigil = try? AVAudioPlayer(contentsOf: silence)
            vigil?.numberOfLoops = -1
            // Begun over whatever was playing, as the prayers are
            vigil?.play()
            return
        }
        // Stopped since by a call, or by something else the reader has put
        // on: left to it
        if vigil?.isPlaying == false, !AVAudioSession.sharedInstance().isOtherAudioPlaying { vigil?.play() }
    }

    @MainActor
    func pray(with session: TogetherSession?) {
        together = session
        isHeldHere = false
        comparing?.cancel()
        comparing = nil
        defer { keepVigil() }
        guard let session else { return }
        session.onPlace = { [weak self] in self?.followHost() }
        session.onSpeed = { [weak self] in
            guard let self, self.ownsPlayer, let segment = self.currentSegment else { return }
            self.setPace(for: segment.kind)
        }
        session.onNewScript = { [weak self] in self?.host?.spokenRosaryNeedsNewScript() }
        comparing = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled, let self else { return }
                self.compare()
            }
        }
        tellGuests()
    }

    /// The host's voice may have started late or stalled, and a guest's
    /// may drift: between two of the host's words, each looks to itself
    @MainActor
    private func compare() {
        keepVigil()
        guard let together, phase == .running else { return }
        if together.isLeading {
            // Stopped by a call or another app: the guests wait too
            if !isPlaying, together.place?.playing == true { return tellGuests() }
            guard ownsPlayer, audio.isPlaying, !saidToEnd, !isFetching, !inPause else { return }
            if together.drift(at: audio.liveTime) > 0.2 || together.sinceTold > 10 { tellGuests() }
        } else if follows, let place = together.place, let mine {
            take(TogetherRules.drift(to: place, now: together.serverNow, rate: together.rosary?.rate ?? 1, mine: mine))
        }
    }

    /// With no voice here there is nothing to be in step with: the guests
    /// are asked to go on alone, where they would wait on a host who cannot
    /// play
    @MainActor
    private func endLeading() {
        guard together?.isLeading == true else { return }
        together?.leave()
        together = nil
    }

    /// Tells the guests where this Rosary stands, as `playing` when the
    /// voice has only just been asked to begin
    @MainActor
    private func tellGuests(at time: Double? = nil, playing: Bool? = nil) {
        guard let together, together.isLeading, phase == .running || phase == .finished else { return }
        let finished = phase == .finished
        let last = script.indices.last ?? 0
        guard script.indices.contains(min(index, last)) else { return }
        let segment = script[min(index, last)]
        let sounding = ownsPlayer && !isFetching && !restartOnResume && !isStill
        together.tell(
            SpokenStep(
                index: min(index, last), mystery: segment.mystery, bead: segment.bead,
                caption: segment.caption, kind: segment.kind.key),
            at: time ?? (sounding ? audio.liveTime : 0),
            playing: playing ?? (!finished && isPlaying && !isStill),
            finished: finished,
            extras: extras,
            voice: voice)
    }

    /// Where a guest's Rosary stands, for `TogetherRules`
    private var mine: TogetherRules.Mine? {
        guard let place = together?.place else { return nil }
        let sounding = ownsPlayer && !isFetching && !inPause && !saidToEnd
        return TogetherRules.Mine(
            step: index,
            at: sounding || (ownsPlayer && !isPlaying) ? audio.liveTime : 0,
            playing: isPlaying,
            between: isPlaying && !sounding,
            finished: phase == .finished,
            length: lengths[place.step],
            left: saidToEnd ? 0 : sounding ? lengths[index].map { max(0, $0 - audio.liveTime) } : nil)
    }

    /// How long each recording heard so far is, by its step
    private var lengths: [Int: Double] = [:]

    /// The host has said where the Rosary stands
    @MainActor
    private func followHost() {
        guard follows, !isHeldHere, phase == .running || phase == .finished,
              let together, let place = together.place, let mine
        else { return }
        // A script without that prayer there (another version of the app)
        // goes on by itself
        guard place.finished || SpokenRosaryScript.resumeIndex(in: script, step: place.spokenStep) != nil else {
            if place.playing, !mine.playing, !mine.finished { take(.go(index)) }
            return
        }
        take(TogetherRules.move(
            to: place, now: together.serverNow, rate: together.rosary?.rate ?? 1, mine: mine,
            lastStep: script.count - 1))
    }

    @MainActor
    private func take(_ move: TogetherRules.Move) {
        switch move {
        case .stay:
            return
        case .seek(let time):
            audio.seek(to: time, precisely: true)
        case .go(let step):
            go(to: step)
            sayCurrentSoon()
        case .hold(let step, let time):
            if isPlayingOrAboutTo { letDown() }
            if step != index || phase == .finished {
                go(to: step)
                unloadWhilePaused()
                restartOnResume = true
                reportStep()
            } else if ownsPlayer, !restartOnResume {
                audio.seek(to: time, precisely: true)
            }
        case .finish:
            endHere()
        }
    }

    /// The place moved to a step of the script, nothing said yet
    @MainActor
    private func go(to step: Int) {
        if phase == .finished { phase = .running }
        takeOver()
        generation &+= 1
        advanceTask?.cancel()
        inPause = false
        heldInPause = false
        restartOnResume = false
        isStill = false
        saidToEnd = false
        clearHold()
        index = step
        currentTimings = nil
        if let segment = currentSegment {
            host?.spokenRosaryMoved(mystery: segment.mystery, bead: segment.bead)
        }
    }

    // MARK: - Dependencies

    private weak var host: SpokenRosaryHost?
    private let audio: AudioService
    private let pack: RosaryAudioPack

    /// The recordings, on disk, once prepared
    private var files: [RosaryAudioPack.ClipID: URL] = [:]

    /// Track navigation on the shared AudioService is owned by token, so
    /// a late teardown here cannot disarm a flow that took over since
    private let owner = UUID()

    /// Bumped whenever the place changes or the player stops, so a load
    /// or a pause already in flight can tell it no longer speaks for it
    private var generation = 0

    private var advanceTask: Task<Void, Never>?

    /// The load that put this Rosary's recording in the shared player
    private var loadedGeneration: Int?

    /// Whether the shared player still holds this Rosary's recording.
    /// The system's audio reset, or another screen's recording, can take
    /// it; a play pressed then has to say the prayer again, not ask a
    /// player that is gone.
    private var ownsPlayer: Bool {
        loadedGeneration == audio.loadGeneration && audio.currentURL != nil
    }

    /// Whether the Lock Screen's arrows, and so the shared player, are this
    /// Rosary's: no longer once a chant or a book has taken it
    var holdsPlayer: Bool { audio.isTrackNavigationOwner(owner) }

    /// Keeps the app running through the silence between two prayers.
    /// Nothing plays in the breath, and a locked phone whose app has
    /// stopped playing may suspend it there, the next prayer waiting
    /// until the phone is woken.
    private var betweenPrayers: UIBackgroundTaskIdentifier = .invalid

    init(
        script: [SpokenSegment],
        host: SpokenRosaryHost,
        audio: AudioService = .shared,
        pack: RosaryAudioPack = .shared
    ) {
        self.script = script
        self.host = host
        self.audio = audio
        self.pack = pack
        self.isChaplet = !script.contains { $0.kind == .prayer("apostles_creed") }
    }

    // MARK: - Starting

    /// This Rosary is the one being said, and any other stands aside:
    /// asked wherever a voice may begin, a paused one taken up again
    /// included
    @MainActor
    private func takeOver() {
        if let other = Self.underWay, other !== self { other.host?.spokenRosaryGivesWay() }
        Self.underWay = self
        // The speaker is each Rosary's own, and the player is shared
        audio.isMuted = isMuted
    }

    /// Lets go of what the player holds when the hand moves in a paused
    /// Rosary, unless another has the player since
    @MainActor
    private func unloadWhilePaused() {
        guard holdsPlayer || !audio.isHeld else { return }
        audio.reset(preservingNowPlaying: true)
    }

    /// Fetches what the script needs in the chosen voice, then begins
    /// saying it from the hand's place: the opening prayers from the very
    /// first bead, the decade's announcement from any other Our Father.
    ///
    /// With `autoplay` false it prepares and waits at that place, paused,
    /// as a Rosary paused before a change of voice should.
    ///
    /// A Rosary resumed after an interruption passes the step it stopped
    /// on, and begins there when the script still has it.
    ///
    /// A Rosary just opened passes when its page opened, `stillSince`,
    /// and the first word waits until the stillness has passed
    /// (`Stillness`); the recordings are fetched during it.
    @MainActor
    func start(
        mystery: Int,
        bead: Int,
        autoplay: Bool = true,
        resumingAt step: SpokenStep? = nil,
        stillSince: Date? = nil
    ) async {
        // One that will wait, paused, leaves another sounding
        if autoplay { takeOver() }
        generation &+= 1
        let started = generation
        advanceTask?.cancel()
        isFetching = false
        saidToEnd = false
        playsWhenReady = autoplay

        let needed = SpokenRosaryScript.clips(in: script)
        index = SpokenRosaryScript.resumeIndex(in: script, step: step)
            ?? SpokenRosaryScript.startIndex(in: script, mystery: mystery, bead: bead, includingOpening: true)
        phase = .preparing(done: 0, total: 0)
        keepVigil()
        // Watched from here, so its first cue is already the Rosary on its
        // way (music a Rosary in the old voice left playing goes on)
        watchMusic()

        #if DEBUG
            // `-LVNoVoice YES`: the recordings cannot be had, for walking
            // a Rosary or a novena day with no voice in the simulator
            if UserDefaults.standard.bool(forKey: "LVNoVoice") {
                phase = .failed(.offline)
                return
            }
        #endif

        // Headphones pulled out, or a pause from outside the screen, in
        // the stillness or while the recordings are fetched, is the
        // Rosary's to hold: with nobody answering, the first word began
        // from the phone's speaker. Not for a Rosary that waits for play:
        // what holds the Lock Screen's entry until then keeps it
        if playsWhenReady { installTransport() }

        let offline: Bool
        do {
            let prepared = try await pack.prepare(
                voice: voice ?? NarrationVoiceCatalog.shared.chosenSlug,
                clips: needed
            ) { [weak self] done, total in
                guard let self, self.generation == started else { return }
                self.phase = .preparing(done: done, total: total)
            }
            guard generation == started else { return }
            files = prepared.files
            timings = prepared.timings
            offline = prepared.offline
        } catch {
            guard generation == started else { return }
            phase = .failed(.offline)
            endLeading()
            audio.clearTrackNavigation(owner: owner)
            // Could not begin: the music goes now, not after the wait kept
            // for a recording handing over to the next
            syncMusicNow()
            return
        }

        // Nothing at all to say: either the downloads could not be made,
        // or the server has not recorded this voice yet
        guard files[.prayer("hail_mary")] != nil else {
            phase = .failed(offline ? .offline : .notRecorded)
            endLeading()
            audio.clearTrackNavigation(owner: owner)
            syncMusicNow()
            return
        }

        phase = .running
        if follows {
            // Wherever the host has got to while the recordings were
            // fetched; paused until the host is heard to pray
            restartOnResume = true
            if isHeldHere || !playsWhenReady { isHeldHere = true } else { followHost() }
            keepVigil()
            return
        }
        // Still wanted playing, not `autoplay`: a pause taken while the
        // recordings were fetched leaves the Rosary ready, at its place,
        // for play
        if playsWhenReady {
            let quiet = stillSince.map { Stillness.remaining(since: $0) } ?? 0
            if quiet > 0 {
                keepStill(for: quiet)
                tellGuests(at: 0, playing: false)
            } else {
                await sayCurrent()
            }
        } else {
            restartOnResume = true
            tellGuests(playing: false)
        }
    }

    // MARK: - Transport

    /// Pauses mid-prayer, holds in the breath between two, or holds the
    /// next prayer while it is still being found. A guest pauses this
    /// phone alone.
    @MainActor
    func pause() {
        if follows { isHeldHere = true }
        letDown()
        keepVigil()
        tellGuests(playing: false)
    }

    @MainActor
    private func letDown() {
        if case .preparing = phase {
            // Nothing to stop yet: once its recordings are in hand the
            // Rosary waits for play
            playsWhenReady = false
            syncMusicNow()
            return
        }
        guard phase == .running else { return }
        if isStill {
            // Paused in the stillness: play says the first prayer
            advanceTask?.cancel()
            isStill = false
            restartOnResume = true
        } else if let ends = holdEnds {
            // Words being held: the time left is kept for play
            advanceTask?.cancel()
            holdPausedRemaining = max(0, ends.timeIntervalSinceNow)
            holdEnds = nil
        } else if inPause {
            advanceTask?.cancel()
            heldInPause = true
        } else if isFetching {
            // Nothing is sounding yet, so the prayer on its way is let
            // go and said from its start when resumed
            generation &+= 1
            isFetching = false
            restartOnResume = true
            audio.reset(preservingNowPlaying: true)
        }
        // Always, even with nothing sounding: the transport's own idea
        // that playback is wanted must go too, or an interruption ending
        // later brings a voice back over a Rosary paused here. Let down
        // rather than cut, as a person pausing would
        audio.pauseGently()
        pausedAt = Date()
        letAppSleep()
        // Paused by hand: the music goes down with the voice, not after
        // the wait kept for a recording handing over to the next
        syncMusicNow()
    }

    /// Resumes where it paused: mid-prayer, or on to the next one
    @MainActor
    func resume() {
        if case .preparing = phase {
            takeOver()
            isHeldHere = false
            keepVigil()
            playsWhenReady = true
            installTransport()
            syncMusicNow()
            return
        }
        guard phase == .running, !isFetching else { return }
        if follows {
            // Back to wherever the host is by now; paused still, while the
            // host is. With the host out of reach it goes on by itself
            isHeldHere = false
            keepVigil()
            if let together, together.isConnected, together.hostIsHere {
                followHost()
                return
            }
        }
        takeOver()
        defer { pausedAt = nil }
        // The guests are told here only of what sounds at once; a prayer
        // still to be loaded is told as it begins (`sayCurrent`)
        if let left = holdPausedRemaining {
            hold(for: left)
            tellGuests()
        } else if restartOnResume {
            restartOnResume = false
            sayCurrentSoon()
        } else if heldInPause || inPause {
            heldInPause = false
            advance(after: 0)
        } else if ownsPlayer {
            // A meditation left for a minute or more is taken up at the
            // start of its sentence
            var from: Double?
            if let pausedAt, currentSegment?.kind == .meditation,
               let time = currentTimings?.resumeTime(
                   pausedAt: audio.currentTime, for: Date().timeIntervalSince(pausedAt)) {
                audio.seek(to: time)
                from = time
            }
            audio.play()
            tellGuests(at: from, playing: true)
        } else {
            // The recording was taken from under the Rosary while it
            // was paused; the prayer is said again from its start
            sayCurrentSoon()
        }
    }

    @MainActor
    func togglePlayback() {
        // About to play counts: the headphones' one button, pressed while
        // the recordings are fetched, holds the Rosary
        isPlayingOrAboutTo ? pause() : resume()
    }

    /// The hand moved on the strand: go on from there. Saying carries on
    /// if it was; a paused Rosary waits there and starts that bead's
    /// prayers from their beginning when resumed.
    ///
    /// After the last Amen, moving the hand back picks the Rosary up
    /// again there, paused, so the play button means something again.
    @MainActor
    func move(toMystery mystery: Int, bead: Int) {
        guard !follows else { return }
        if phase == .finished {
            phase = .running
        }
        guard phase == .running else { return }
        let wasPlaying = isPlaying
        generation &+= 1
        advanceTask?.cancel()
        inPause = false
        heldInPause = false
        isStill = false
        clearHold()
        index = SpokenRosaryScript.startIndex(in: script, mystery: mystery, bead: bead, includingOpening: false)
        // The lines timed for the prayer left behind are not this one's
        currentTimings = nil
        reportStep()

        if wasPlaying {
            sayCurrentSoon()
        } else {
            unloadWhilePaused()
            restartOnResume = true
            tellGuests(at: 0, playing: false)
        }
    }

    /// One prayer on, or one back: the player's own buttons while the
    /// Rosary is said aloud, where ten seconds either way meant nothing
    /// inside a Hail Mary a few seconds long. Unlike the hand on the
    /// strand this can step back into the opening prayers, so a Creed
    /// skipped by accident can be said again. The hand follows at once,
    /// playing or paused.
    @MainActor
    func stepPrayer(forward: Bool) {
        guard !follows else { return }
        if phase == .finished, !forward {
            phase = .running
        }
        guard phase == .running else { return }
        let target = index + (forward ? 1 : -1)
        // Next on the last prayer says it is said: the Rosary ends there,
        // as the voice ends it, and AMEN stands. Paused on the closing
        // Sign of the Cross, Next did nothing, and only play could finish.
        if forward, target == script.count {
            endHere()
            return
        }
        guard script.indices.contains(target) else { return }
        let wasPlaying = isPlaying
        generation &+= 1
        advanceTask?.cancel()
        inPause = false
        heldInPause = false
        isStill = false
        clearHold()
        index = target
        // The lines timed for the prayer left behind are not this one's:
        // kept while paused, Back from the Creed named the Sign of the
        // Cross over the Creed's words, its first line still lit
        currentTimings = nil
        if let segment = currentSegment {
            host?.spokenRosaryMoved(mystery: segment.mystery, bead: segment.bead)
        }
        reportStep()

        if wasPlaying {
            sayCurrentSoon()
        } else {
            unloadWhilePaused()
            restartOnResume = true
            tellGuests(at: 0, playing: false)
        }
    }

    /// The Rosary said to its end from here, wherever it stood
    @MainActor
    private func endHere() {
        generation &+= 1
        advanceTask?.cancel()
        inPause = false
        heldInPause = false
        isStill = false
        clearHold()
        if holdsPlayer, audio.isPlaying { audio.pause() }
        index = script.count
        finish()
    }

    /// Stops for good and hands the audio back. The caller deactivates
    /// the session if it is leaving the flow.
    @MainActor
    func stop(keepingMusic: Bool = false) {
        let isAlone = self.isAlone
        // Begun again in another voice: the guests wait, and fetch it too
        if keepingMusic { tellGuests(playing: false) }
        comparing?.cancel()
        comparing = nil
        if Self.underWay === self { Self.underWay = nil }
        generation &+= 1
        advanceTask?.cancel()
        advanceTask = nil
        inPause = false
        heldInPause = false
        isStill = false
        isFetching = false
        saidToEnd = false
        clearHold()
        letAppSleep()
        if isAlone { RosaryLiveActivity.shared.stop() }
        // The Rosary closing ends the music, even mid-fade after the Amen:
        // the caller lets the audio session go next, and music still
        // playing would keep it. A Rosary begun again in another voice
        // keeps it, for the new one to take up where it is.
        watchingMusic = false
        musicSettling?.cancel()
        musicSettling = nil
        if keepingMusic {
            BackgroundMusicPlayer.shared.release(for: musicOwner)
        } else if musicStarted {
            BackgroundMusicPlayer.shared.stop(for: musicOwner)
        }
        lastMusicCue = nil
        musicStarted = false
        if phase != .finished { phase = .idle }
        vigil?.stop()
        vigil = nil
        if isMuted {
            isMuted = false
            if isAlone { audio.isMuted = false }
        }
        audio.restoreRememberedRate(from: rateLoan)
        guard audio.isTrackNavigationOwner(owner) else { return }
        audio.clearTrackNavigation(owner: owner)
        audio.reset()
    }

    // MARK: - Saying the Script

    /// Says the segment at the place just set, unless the place moves
    /// again before the saying begins. The Rosary is going on from here,
    /// so it counts as finding its next prayer at once: a pause before
    /// the task runs holds it. The hand walked back across a decade's
    /// end is two moves in one turn, and both sayings once ran for the
    /// second place: the one that found its recording still loading
    /// passed over it, and the Glory Be was cut off after a breath.
    @MainActor
    private func sayCurrentSoon() {
        let asked = generation
        isFetching = true
        saidToEnd = false
        Task { [weak self] in
            guard let self, asked == self.generation else { return }
            await self.sayCurrent()
        }
    }

    @MainActor
    private func sayCurrent() async {
        let saying = generation
        inPause = false
        heldInPause = false
        isStill = false

        // After the last Amen there is nothing next: its last line stays lit
        guard let segment = currentSegment else {
            finish()
            return
        }
        saidToEnd = false

        isFetching = true
        currentTimings = nil
        clearHold()
        host?.spokenRosaryMoved(mystery: segment.mystery, bead: segment.bead)
        reportStep()

        // Words with no recording are held for their reading time, never
        // passed over after a breath as a missing recording is
        if let held = segment.held {
            isFetching = false
            installNavigation()
            if audio.isPlaying { audio.pause() }
            holdTotal = held.readingSeconds
            hold(for: held.readingSeconds)
            return
        }

        let url: String?
        switch segment.kind {
        case .meditation:
            url = await host?.spokenMeditationURL(decade: segment.mystery)
        default:
            // The file handed out when the Rosary began, or the newer
            // copy that has since replaced it on disk
            url = RosaryAudioPack.ClipID(segment: segment)
                .flatMap { files[$0] }
                .flatMap(RosaryAudioPack.copyOnDisk)?
                .absoluteString
        }
        guard saying == generation else { return }

        // A recording that could not be had is passed over, not waited on
        guard let url else {
            isFetching = false
            advance(after: 0.3)
            return
        }

        installNavigation()

        var ready = await load(url, for: segment)
        guard saying == generation else { return }

        // A meditation that would not load — a link past its signature,
        // or no signal — has one more source before it is passed over: a
        // fresh link, or a copy saved on the device in another voice, the
        // same two the silent player falls back on
        if !ready, segment.kind == .meditation,
           let fallback = await host?.spokenMeditationFallbackURL(decade: segment.mystery, failed: url),
           fallback != url {
            guard saying == generation else { return }
            ready = await load(fallback, for: segment)
            guard saying == generation else { return }
        }
        isFetching = false

        guard ready else {
            advance(after: 0.3)
            return
        }
        loadedGeneration = audio.loadGeneration
        switch segment.kind {
        case .meditation:
            currentTimings = audio.currentURL.flatMap {
                host?.spokenMeditationTimings(decade: segment.mystery, url: $0.absoluteString)
            }
        default:
            currentTimings = RosaryAudioPack.ClipID(segment: segment).flatMap { timings[$0] }
        }
        keepTimeWithLines()

        // Every prayer is said from its first word. The same recording
        // twice in a row — ten Hail Marys — is not loaded again, and
        // when the hand moves on from one Hail Mary to the next while it
        // is still being said, that recording is mid-way; left there,
        // the voice carried on with the old one under the new one's name
        if audio.duration > 0 { lengths[index] = audio.duration }
        let begins = follows
            ? TogetherRules.start(
                of: index, host: together?.place, now: together?.serverNow ?? 0, rate: together?.rosary?.rate ?? 1,
                length: audio.duration)
            : 0
        if begins > 0 {
            // A guest joining, or put right, comes in where the host is
            audio.seek(to: begins, precisely: true)
        } else if audio.isPlaying || audio.currentTime > 0 {
            audio.seek(to: 0)
        }
        // A meditation is heard at the pace it was read, always; the
        // prayers at the speed the reader chose for them
        setPace(for: segment.kind)
        audio.play()
        tellGuests(at: 0, playing: true)
        letAppSleep()
        // The music, if the system stopped it under the Rosary between
        // two prayers, comes back with this one
        if musicStarted { BackgroundMusicPlayer.shared.keepGoing(for: musicOwner) }
    }

    /// The name the meditations' 1× is borrowed under, so the prayers'
    /// speed comes back the moment a prayer follows, and when the Rosary
    /// ends
    private var rateLoan: AnyHashable { AnyHashable(owner) }

    /// Meditations at 1×, prayers at the app's speed (`appRate`, which
    /// the step buttons set)
    @MainActor
    private func setPace(for kind: SpokenSegment.Kind) {
        if Self.playsAtNaturalPace(kind) {
            audio.setPlaybackRate(1.0, remember: false, borrower: rateLoan)
        } else if follows, let rate = together?.rosary?.rate {
            audio.setPlaybackRate(rate, remember: false, borrower: rateLoan)
        } else {
            audio.restoreRememberedRate(from: rateLoan)
        }
    }

    /// Whether a part of the script is always heard at 1×: the meditation,
    /// read as a reading, not prayed
    nonisolated static func playsAtNaturalPace(_ kind: SpokenSegment.Kind) -> Bool {
        kind == .meditation
    }

    /// Hands one recording to the shared player, named for the Lock
    /// Screen: the prayer, and the pendant or the mystery's painting
    @MainActor
    private func load(_ url: String, for segment: SpokenSegment) async -> Bool {
        let onPendant = segment.phase != .decade
        // The speaker's state is the Rosary's, kept here: a player torn
        // down under it (the audio system reset) forgets it, and the
        // next prayer was heard under a speaker still shown off
        if audio.isMuted != isMuted { audio.isMuted = isMuted }
        return await audio.loadAudio(
            from: url,
            title: title(for: segment),
            subtitle: host?.spokenRosaryTitle,
            artworkAssetName: onPendant ? nil : host?.spokenArtwork(decade: segment.mystery),
            artworkImage: onPendant ? PendantArtwork.lockScreenImage : nil,
            album: host?.spokenRosaryTitle,
            queueIndex: segment.mystery,
            queueCount: (script.last?.mystery ?? 0) + 1,
            claimNowPlaying: true
        )
    }

    /// Tells the host where in the script the Rosary now stands
    @MainActor
    private func reportStep() {
        guard let step = currentStep else { return }
        host?.spokenRosaryReached(step)
        followOnLockScreen()
    }

    /// Moves the Lock Screen's Live Activity to where the Rosary stands
    @MainActor
    private func followOnLockScreen() {
        guard isAlone, let segment = currentSegment, let host else { return }
        let hailMarys = isChaplet ? 7 : 10
        RosaryLiveActivity.shared.follow(
            .make(
                segment: segment,
                mysteryName: host.spokenMysteryName(decade: segment.mystery),
                painting: host.spokenArtwork(decade: segment.mystery),
                hailMarys: hailMarys),
            attributes: RosaryActivityAttributes(
                hailMarys: hailMarys,
                link: host.spokenRosaryLink,
                continueWord: String(localized: "Continue")),
            paintings: Set((0...(script.last?.mystery ?? 0)).compactMap { host.spokenArtwork(decade: $0) })
        )
    }

    /// Holds on the words being shown for `seconds`, then goes on to the
    /// next segment by itself
    @MainActor
    private func hold(for seconds: Double) {
        let saying = generation
        holdPausedRemaining = nil
        holdEnds = Date().addingTimeInterval(seconds)
        keepAppAwake()
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard let self, !Task.isCancelled, saying == self.generation else { return }
            self.clearHold()
            self.index += 1
            await self.sayCurrent()
        }
    }

    /// The stillness before the first word, then the first prayer said
    /// where the Rosary stands
    @MainActor
    private func keepStill(for seconds: Double) {
        let saying = generation
        isStill = true
        keepAppAwake()
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard let self, !Task.isCancelled, saying == self.generation else { return }
            await self.sayCurrent()
        }
    }

    /// The breath after a segment, then the next one
    @MainActor
    private func advance(after seconds: Double) {
        let saying = generation
        inPause = true
        keepAppAwake()
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            if seconds > 0 {
                try? await Task.sleep(for: .seconds(seconds))
            }
            guard let self, !Task.isCancelled, saying == self.generation else { return }
            self.index += 1
            await self.sayCurrent()
        }
    }

    @MainActor
    private func finish() {
        inPause = false
        isFetching = false
        phase = .finished
        keepVigil()
        tellGuests(at: 0, playing: false)
        if isAlone { RosaryLiveActivity.shared.finish() }
        letAppSleep()
        if let last = script.last {
            host?.spokenRosaryMoved(mystery: last.mystery, bead: last.bead)
        }
        audio.updateTrackNavigation(owner: owner, canGoNext: false, canGoPrevious: !follows)
    }

    // MARK: - Between Prayers

    @MainActor
    private func keepAppAwake() {
        guard betweenPrayers == .invalid else { return }
        betweenPrayers = UIApplication.shared.beginBackgroundTask(withName: "Spoken Rosary") { [weak self] in
            self?.letAppSleep()
        }
    }

    /// The voice is sounding again, or the Rosary has paused or ended:
    /// there is no silence left to hold the app awake through
    @MainActor
    private func letAppSleep() {
        guard betweenPrayers != .invalid else { return }
        UIApplication.shared.endBackgroundTask(betweenPrayers)
        betweenPrayers = .invalid
    }

    // MARK: - Headphones and the Lock Screen

    /// The arrows move a decade at a time — a Hail Mary is too small a
    /// step to find by pressing — and the end of each recording moves the
    /// script on.
    /// Play and pause from outside the screen, before the first recording
    /// is in the player: no arrows yet, since an arrow pressed before a
    /// track of ours is published was meant for whatever played before
    @MainActor
    private func installTransport() {
        audio.setTrackNavigation(
            owner: owner,
            canGoNext: false,
            canGoPrevious: false,
            allowsSeeking: !follows,
            onNext: {},
            onPrevious: {},
            onTransport: { [weak self] request in self?.answer(request) }
        )
    }

    /// Play and pause from the Lock Screen and the headphones, and
    /// headphones pulled out, are the Rosary's, not the recording's: in
    /// the breath between prayers nothing is playing to pause
    @MainActor
    private func answer(_ request: AudioService.TransportRequest) {
        switch request {
        case .play: resume()
        case .pause: pause()
        case .toggle: togglePlayback()
        }
    }

    @MainActor
    private func installNavigation() {
        let decade = currentSegment?.mystery ?? 0
        let lastDecade = script.last?.mystery ?? 0
        audio.setTrackNavigation(
            owner: owner,
            canGoNext: !follows && (decade < lastDecade || currentSegment?.phase == .opening),
            canGoPrevious: !follows && (decade > 0 || currentSegment?.phase != .opening),
            allowsSeeking: !follows,
            onNext: { [weak self] in self?.skipDecade(forward: true) },
            onPrevious: { [weak self] in self?.skipDecade(forward: false) },
            // Not while the next prayer is being found: the recording that
            // ended is the one it replaces, still sounding after the hand
            // moved on, and taken as the new prayer's end it passed over
            // the new prayer a breath after it began
            onFinish: { [weak self] in
                guard let self, !self.isFetching, let segment = self.currentSegment else { return }
                self.saidToEnd = true
                self.advance(after: segment.pauseAfter)
            },
            // A recording that stops part-way — a streamed meditation
            // losing its signal — is passed over like one never had
            onFail: { [weak self] in
                guard let self, !self.isFetching else { return }
                self.advance(after: 0.3)
            },
            onTransport: { [weak self] request in self?.answer(request) }
        )
    }

    @MainActor
    private func skipDecade(forward: Bool) {
        guard !follows else { return }
        // After the last Amen the place rests past the script's end, so
        // the Lock Screen's back arrow, still lit there, found nothing to
        // step back from. It steps back from the closing prayers instead:
        // to the last decade's beginning
        if phase == .finished, !forward, !script.isEmpty {
            phase = .running
            index = script.count - 1
        }
        guard phase == .running, let segment = currentSegment else { return }
        let target: Int
        switch (segment.phase, forward) {
        case (.opening, true): target = 0
        case (.opening, false): return
        case (.closing, true): return
        case (.closing, false): target = segment.mystery
        case (.decade, true): target = segment.mystery + 1
        case (.decade, false):
            // Back to the start of this decade, or the one before when
            // already at its start
            let atStart = segment.kind == .announcement
            target = atStart ? max(segment.mystery - 1, 0) : segment.mystery
        }

        takeOver()
        generation &+= 1
        advanceTask?.cancel()
        inPause = false
        heldInPause = false
        restartOnResume = false
        // The lines timed for the prayer left behind are not the next one's
        currentTimings = nil

        let lastDecade = script.last?.mystery ?? 0
        if target > lastDecade {
            index = script.firstIndex { $0.phase == .closing } ?? script.count
        } else {
            index = SpokenRosaryScript.startIndex(in: script, mystery: target, bead: 0, includingOpening: false)
        }
        sayCurrentSoon()
    }

    /// The Lock Screen's line: the prayer, or on the announcement and the
    /// meditation, the mystery itself
    @MainActor
    private func title(for segment: SpokenSegment) -> String {
        switch segment.kind {
        case .announcement, .meditation:
            return host?.spokenMysteryName(decade: segment.mystery) ?? segment.caption
        default:
            return segment.caption
        }
    }
}
