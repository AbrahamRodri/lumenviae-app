//
//  AudioService.swift
//  Lumen Viae
//
//  Meditation audio playback via AVFoundation. Singleton so audio state
//  lives in one place and playback survives view changes.
//
//  Integrates with the system so guided prayer works eyes-closed:
//  - Now Playing metadata on the Lock Screen / Control Center
//  - Remote commands (headphones, AirPods, watch): play, pause, skip, scrub
//  - Interruption handling (calls, Siri) and headphone-unplug pausing
//
//  Who holds the player is a claim (`AudioClaim`, `claim(_:rate:ifIdle:
//  onRevoked:)`): one object that is ownership, revoked with notice when
//  another flow takes the player. Flows not yet moved to claims drive it
//  through the older surface — `setTrackNavigation(owner:)`, `loadAudio`,
//  `rateBorrower` — and either of those taking the player revokes the
//  current claim, so the two kinds of owner never both believe they hold it.
//

import AVFoundation
import Foundation
import MediaPlayer
import UIKit

@Observable
final class AudioService {

    static let shared = AudioService()

    // MARK: - Observable State

    var isPlaying = false

    /// Current playback position in seconds
    var currentTime: Double = 0

    /// Total duration of the loaded audio in seconds
    var duration: Double = 0

    var isLoading = false

    /// True while the player is stalled waiting for data — a weak signal
    /// mid-decade. Distinct from `isLoading`, which covers the initial load.
    var isBuffering = false

    /// Error message if playback fails (nil on success)
    var errorMessage: String?

    /// The simple Rosary's speaker (`SpokenRosaryPlayer.isMuted`): the
    /// recording goes on at its own pace with no sound, so the Rosary
    /// keeps moving. Held across the Rosary's own track changes, and let
    /// go when the player is put down for good, so no other flow is ever
    /// silent for it.
    var isMuted = false {
        didSet {
            guard isMuted != oldValue else { return }
            easeMute(to: isMuted)
        }
    }

    /// The speaker eases the voice out and back rather than cutting it:
    /// a voice stopped mid-word reads as a fault, one let down over a
    /// fifth of a second as a choice. Only while it is heard; a player
    /// paused or not yet made takes the mute at once.
    private func easeMute(to muted: Bool) {
        guard let player else { return }
        let silent = SilentTesting.isOn
        guard isPlaying, !silent else {
            settleVolume()
            return
        }
        if muted {
            rampVolume(of: player, to: 0, over: Self.easeOutSeconds) { player in
                player.isMuted = true
                player.volume = 1
            }
        } else {
            player.volume = 0
            player.isMuted = false
            rampVolume(of: player, to: 1, over: Self.easeInSeconds)
        }
    }

    // MARK: - Private Properties

    private var player: AVPlayer?

    /// The one AVPlayer every recording is said through, kept from the
    /// first load until the audio system is reset. `player` is nil while
    /// nothing is loaded; this one stays, and each recording is put in it
    /// with `replaceCurrentItem`. On AirPlay a player made afresh for
    /// every prayer never reached the speaker, while the music's player,
    /// made once, did: the music was heard and the prayers were not.
    /// Apple's advice for AirPlay 2 is the same: one player, its item
    /// replaced (WWDC19, "Reaching the Big Screen with AirPlay 2").
    private var keptPlayer: AVPlayer?

    /// The kept player, made the first time it is wanted. Never external
    /// playback: the voice goes to an AirPlay speaker as the music beside
    /// it does, through the app's own audio, so the two are mixed there
    /// as they are on the phone, and the voice's volume and pace stay
    /// the app's to set.
    private func playerForNextRecording() -> AVPlayer {
        // A player that failed itself (not its item) never plays again
        if let keptPlayer, keptPlayer.status != .failed { return keptPlayer }
        let made = AVPlayer()
        made.allowsExternalPlayback = false
        keptPlayer = made
        return made
    }

    #if DEBUG
        /// The player a recording is said through, for the tests of its
        /// being one and the same
        var keptPlayerForTesting: AVPlayer? { keptPlayer }
    #endif

    /// The volume moving between quiet and heard (`rampVolume`): a pause
    /// let down, a resume or an unmute brought up. One at a time; a new
    /// one, a reset or the sleep timer's own fade calls it off.
    private var volumeRamp: Task<Void, Never>?

    /// A gentle pause is letting the voice down and has not stopped the
    /// player yet. Whatever calls the fade off stops the player at once
    /// (`settleVolume`), and the player's own "playing" is not believed
    /// meanwhile, so a pause can never be lost and the voice left running
    /// unheard.
    private var gentlePausePending = false

    /// The recording reached its end while a gentle pause let it down: its
    /// end is told on the next play, never under a paused transport
    private var endedWhileLettingDown = false

    /// How long the voice takes to go quiet when paused or muted by hand,
    /// and to come back when resumed mid-prayer or unmuted
    static let easeOutSeconds = 0.18
    static let easeInSeconds = 0.28

    /// Token for the periodic time observer (must be removed on cleanup)
    private var timeObserver: Any?

    /// Token for the observer of a timed recording's moments (`keepTime`)
    private var momentObserver: Any?

    /// Currently loaded audio URL (for avoiding redundant loads)
    /// Readable so a surface that shares the player (the Chapel's chant
    /// tile) can tell whether the loaded audio is still its own — a
    /// Rosary that claims the player simply silences that tile's readouts.
    private(set) var currentURL: URL?

    /// Monotonic load token. Each loadAudio call claims a new generation;
    /// after every await it checks it still owns the current one, so a
    /// superseded or cancelled load can never mutate the newer load's state.
    ///
    /// Readable because the URL alone is not ownership: two flows can load
    /// the same file (the consecration's chants and the Chapel's chant tile
    /// are the same three recordings), and a surface that pinned its claim
    /// to the URL would narrate and drive playback it never started. Pairing
    /// the URL with the generation it was loaded under is what distinguishes
    /// "still mine" from "the same file, someone else's" — except that a
    /// load of the file already loaded is skipped and keeps the
    /// generation, so a surface sharing files with another also asks
    /// whether it still holds the track navigation (`isTrackNavigationOwner`).
    private(set) var loadGeneration = 0

    private var endOfPlaybackObserver: NSObjectProtocol?
    private var failedPlaybackObserver: NSObjectProtocol?

    /// Title/subtitle shown on the Lock Screen for the loaded audio
    private var nowPlayingTitle: String?
    private var nowPlayingSubtitle: String?

    /// Album line and queue position ("Mystery 3 of 5") for the Lock Screen.
    private var nowPlayingAlbum: String?
    private var nowPlayingQueueIndex: Int?
    private var nowPlayingQueueCount: Int?

    /// KVO on the player's real transport state. `isPlaying` used to be a
    /// hand-maintained Bool that only this class wrote, so after any
    /// system-side stop — a stall, an interruption whose `.ended` never
    /// arrives, a route loss — the transport and the Lock Screen kept
    /// claiming "playing" over silence. These reconcile it with reality.
    private var timeControlObservation: NSKeyValueObservation?
    private var stallObservation: NSKeyValueObservation?

    /// Deferred resume after an interruption that arrived without
    /// `.shouldResume`. Cancellable so a user pause beats it.
    private var pendingResumeTask: Task<Void, Never>?

    /// Asset name of the Lock Screen artwork, with the built artwork
    /// cached — MPMediaItemArtwork construction isn't free and Now
    /// Playing refreshes happen on every play/pause/seek.
    private var nowPlayingArtworkAsset: String?
    private var cachedArtwork: (asset: String, artwork: MPMediaItemArtwork)?

    /// A painting already decoded by the caller — a set's own, fetched
    /// from the API — which wins over the asset name when present. Kept
    /// with its built artwork for the same reason as the asset's.
    private var nowPlayingArtworkImage: UIImage?
    private var cachedImageArtwork: (image: UIImage, artwork: MPMediaItemArtwork)?

    // MARK: - Initialization

    /// Whether this instance speaks to the system — the audio session, the
    /// Lock Screen's commands and Now Playing. The app's one player does;
    /// an instance made for a test of the claims does not, so it can be
    /// driven without taking the real session or the real Lock Screen.
    let integratesWithSystem: Bool

    /// Where the app's narration speed is kept
    private let defaults: UserDefaults

    init(integratesWithSystem: Bool = true, defaults: UserDefaults = .standard) {
        self.integratesWithSystem = integratesWithSystem
        self.defaults = defaults
        let stored = Self.resolvedRate(defaults.double(forKey: Self.rateStorageKey))
        self.playbackRate = stored
        self.appRate = stored
        guard integratesWithSystem else { return }
        setupAudioSession()
        setupRemoteCommands()
        setupSessionObservers()
    }

    deinit {
        removeTimeObserver()
        if let observer = endOfPlaybackObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        if let observer = failedPlaybackObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    // MARK: - Audio Session Setup

    /// Configures the audio session category for playback
    /// (.playback plays even with the mute switch on).
    ///
    /// The session is NOT activated here — activation silences other
    /// apps' audio. It happens when the user actually plays, or on load
    /// for a caller that asks for `claimNowPlaying` (the prayer flow,
    /// which must answer headphone presses before the first tap).
    private func setupAudioSession() {
        #if os(iOS)
        do {
            sessionMixes = Self.sessionShouldMix()
            try AVAudioSession.sharedInstance().setCategory(
                .playback, mode: .spokenAudio, options: sessionMixes ? [.mixWithOthers] : [])
        } catch {
            #if DEBUG
            print("AudioService: Failed to set up audio session: \(error)")
            #endif
        }
        #endif
    }

    /// The session mixes with others now (`AirPlayMix.mixedOnPhone` on an
    /// AirPlay speaker): the phone mixes the voice and the music itself,
    /// where a speaker played one of the app's players at a time
    private var sessionMixes = false

    /// Whether the session should mix with others: on AirPlay, where that
    /// is the way chosen to share it
    static func sessionShouldMix() -> Bool {
        AirPlayMix.chosen == .mixedOnPhone && AirPlayMix.routeIsAirPlay()
    }

    /// Makes the session a mixing one on AirPlay, or a plain one off it,
    /// when it is not so already: each change of category is a route
    /// change of its own, so nothing is set twice
    private func applyAirPlayMix() {
        #if os(iOS)
        let mixes = Self.sessionShouldMix()
        // Read from the session itself: another player of the app's (the
        // onboarding's voice sample) may have set the category since
        let session = AVAudioSession.sharedInstance()
        guard mixes != session.categoryOptions.contains(.mixWithOthers) else {
            sessionMixes = mixes
            return
        }
        sessionMixes = mixes
        try? session.setCategory(
            .playback, mode: .spokenAudio, options: mixes ? [.mixWithOthers] : [])
        // The Lock Screen's controls, lost to a mixing session, come back
        if !mixes { updateNowPlayingInfo() }
        #endif
    }

    /// Hands the audio session back to the system so other apps' audio can
    /// resume. Call when leaving a prayer flow, not between mysteries.
    func deactivateSession() {
        guard integratesWithSystem else { return }
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
        )
        #endif
    }

    /// A recording was broken off mid-word by an interruption, so the next
    /// play — the interruption's own resume, or a tap — takes it back to
    /// where its words can be picked up again (`rewindAfterInterruption`).
    private var rewindOnResume = false

    /// Recordings this short — a prayer, a verse, an announcement — are
    /// said again from their first word after an interruption. A voice
    /// coming back in the middle of a Hail Mary is not a Hail Mary.
    private static let restartWholeRecordingUnder: Double = 60

    /// How far a longer recording — a meditation, a chapter — steps back
    /// after an interruption, so the sentence it broke off is heard whole.
    private static let interruptionRewind: Double = 5

    /// Interruptions (calls, Siri) pause the player under us — keep
    /// `isPlaying` truthful so the UI never shows a pause icon over
    /// silence, and resume when the system says we should.
    private func setupSessionObservers() {
        #if os(iOS)
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard let self,
                  let info = notification.userInfo,
                  let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }

            switch type {
            case .began:
                self.interruptionBegan()
            case .ended:
                // Resumed only if playback is still wanted *now*. Intent
                // is read here rather than remembered from `.began`: a
                // recording that had already played to its end is not
                // wanted back (a meditation heard, the beads being
                // prayed in silence, used to start again after every
                // phone call), and a flow that asked to play during the
                // interruption — the spoken Rosary moving on to its next
                // prayer — is.
                guard self.userIntendsPlayback else { return }
                let optionsValue = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
                // `.shouldResume` is advisory and often absent after a short
                // system interruption (a Maps turn prompt, a timer). For
                // spoken prayer with the phone locked, not resuming ends the
                // Rosary silently — so resume whenever we were the one
                // playing. play() refuses safely if the session is still held.
                if options.contains(.shouldResume) {
                    self.play()
                } else {
                    // Give the interrupter a moment to release the
                    // session. Cancellable, so a user pause or a
                    // headphone unplug in that window wins.
                    self.pendingResumeTask?.cancel()
                    self.pendingResumeTask = Task { @MainActor [weak self] in
                        try? await Task.sleep(for: .milliseconds(300))
                        guard let self, !Task.isCancelled, self.userIntendsPlayback else { return }
                        self.play()
                    }
                }
            @unknown default:
                break
            }
        }

        // Unplugging headphones pauses system-side; mirror it in our state.
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard let self,
                  let info = notification.userInfo,
                  let reasonValue = info[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue),
                  reason == .oldDeviceUnavailable else { return }
            self.audioRouteLost()
        }

        // AirPlay chosen or left, or another way of sharing it chosen: the
        // session mixes with others on AirPlay where that is the way
        for name in [AVAudioSession.routeChangeNotification, AirPlayMix.changed] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.applyAirPlayMix()
            }
        }

        // The audio server can be reset out from under us. Every player and
        // the session category die with it; without this the transport keeps
        // claiming to play over a dead pipeline until the app is relaunched.
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            // Every player and the session category die with the reset, so
            // the old AVPlayer is unusable. Tear it down: leaving it
            // installed made the same-URL guard in loadAudio short-circuit,
            // and the "press play" this message asks for could never work.
            self.setupAudioSession()
            self.reset()
            // The kept player died with the audio system: a new one for
            // the next recording
            self.keptPlayer = nil
            self.errorMessage = String(
                localized: "The audio stopped. Open this mystery again to continue.",
                comment: "Player error when the audio system was reset under a meditation (after another app took it)"
            )
        }
        #endif
    }

    // MARK: - Track Navigation (headphones / Lock Screen)

    /// Who currently owns track navigation.
    ///
    /// The service is a singleton and more than one flow drives it (the
    /// Rosary and each consecration day). Without an owner token, a flow
    /// that ends without tearing down leaves its closures installed, and
    /// the next flow's AirPods press advances a Rosary the user already
    /// left. Every install names an owner; only that owner can clear it.
    private var trackNavigationOwner: AnyHashable?

    private var onNextTrack: (() -> Void)?
    private var onPreviousTrack: (() -> Void)?

    /// What to do when a track reaches its end — owned by the same token
    /// as the arrows, and cleared with them.
    private var onTrackFinished: (() -> Void)?

    /// What to do when a track stops part-way and cannot go on
    private var onTrackFailed: (() -> Void)?

    /// A play or pause from outside the screen — the Lock Screen, the
    /// headphones, headphones pulled out — asked of the transport.
    enum TransportRequest {
        case play
        case pause
        case toggle
    }

    /// The owner's own handling of those requests, when it keeps a
    /// transport of its own above this one. The spoken Rosary does: in
    /// the breath between two prayers nothing here is playing, so a pause
    /// taken here did nothing and the next prayer began anyway — through
    /// the phone's speaker, if the headphones had just come out.
    private var onTransportRequest: ((TransportRequest) -> Void)?

    /// Who answers play and pause from outside the screen: the arrows'
    /// owner, else the claim holding the player — a claim's transport is
    /// its own whether or not it has arrows on the Lock Screen yet (a
    /// chant still arriving, a Rosary's mystery whose arrows come after
    /// its load)
    private var transportHandler: ((TransportRequest) -> Void)? {
        onTransportRequest ?? holder?.onTransport
    }

    /// Whether a next/previous step exists right now. The Lock Screen
    /// arrows and AirPods presses are enabled from these, so pressing ⏭ on
    /// the last mystery reports "no such content" instead of drawing a live
    /// control that silently does nothing.
    private var canGoNext = false
    private var canGoPrevious = false
    /// False while the player is moved from another phone (a Rosary prayed
    /// together): no skip, scrubber or speed from outside the screen
    private var allowsSeeking = true

    /// Installs track navigation for `owner`, replacing any previous owner's.
    /// `onFinish` runs when a track plays to its end, and only while this
    /// owner still holds navigation. The prayer flow uses it only to note
    /// that a meditation has been heard, which is when its beads come up,
    /// and never to move on — a decade is a meditation plus ten Hail
    /// Marys, and the next mystery begins when the person praying says
    /// so — while a recording of a book is a reading, which runs on to
    /// the next track by itself.
    ///
    /// `onFail` runs when a track stops part-way and cannot go on, and
    /// `onTransport`, when given, takes play and pause from outside the
    /// screen in place of this service's own.
    func setTrackNavigation(
        owner: AnyHashable,
        canGoNext: Bool,
        canGoPrevious: Bool,
        allowsSeeking: Bool = true,
        onNext: @escaping () -> Void,
        onPrevious: @escaping () -> Void,
        onFinish: (() -> Void)? = nil,
        onFail: (() -> Void)? = nil,
        onTransport: ((TransportRequest) -> Void)? = nil
    ) {
        // A sleep timer was set for the flow that had the player: "stop
        // in thirty minutes", said to a book, once stopped the Rosary
        // begun after it, mid-prayer
        if let holder, holder.token != owner {
            setSleepTimer(nil)
        } else if let trackNavigationOwner, trackNavigationOwner != owner {
            setSleepTimer(nil)
        }
        // A flow taking the arrows takes the player: a claim held by
        // anyone else is at an end, with notice
        if let holder, holder.token != owner {
            revoke(holder)
        }
        // A speed lent to the flow before is not this one's
        if let rateBorrower, rateBorrower != owner {
            restoreRememberedRate()
        }
        trackNavigationOwner = owner
        self.canGoNext = canGoNext
        self.canGoPrevious = canGoPrevious
        onNextTrack = onNext
        onPreviousTrack = onPrevious
        onTrackFinished = onFinish
        onTrackFailed = onFail
        onTransportRequest = onTransport
        self.allowsSeeking = allowsSeeking
        updateTrackCommandAvailability()
    }

    /// Updates only the end-of-set availability for the current owner.
    func updateTrackNavigation(owner: AnyHashable, canGoNext: Bool, canGoPrevious: Bool) {
        guard trackNavigationOwner == owner else { return }
        self.canGoNext = canGoNext
        self.canGoPrevious = canGoPrevious
        updateTrackCommandAvailability()
    }

    /// Whether `owner` still holds track navigation — lets a flow tell
    /// whether it is still the live one before tearing anything down.
    func isTrackNavigationOwner(_ owner: AnyHashable) -> Bool {
        trackNavigationOwner == owner
    }

    /// Whether any flow has the player
    var isHeld: Bool { trackNavigationOwner != nil }

    /// Whether a flow is sounding, or in the breath between two prayers: a
    /// page closed late must not let go the session it is sounding in
    var isSounding: Bool {
        isHeld && (isInUse || SpokenRosaryPlayer.underWay?.isPlayingOrAboutTo == true)
    }

    /// Removes track navigation, but only if `owner` still holds it — a
    /// late teardown from an abandoned flow must not disarm the live one.
    func clearTrackNavigation(owner: AnyHashable) {
        guard trackNavigationOwner == owner else { return }
        trackNavigationOwner = nil
        onNextTrack = nil
        onPreviousTrack = nil
        onTrackFinished = nil
        onTrackFailed = nil
        onTransportRequest = nil
        canGoNext = false
        canGoPrevious = false
        allowsSeeking = true
        updateTrackCommandAvailability()
    }

    /// Which of the Lock Screen's track controls are live: the arrows, or
    /// the ten-second skips. One or the other, never both.
    struct RemoteCommandAvailability: Equatable {
        var next: Bool
        var previous: Bool
        var skipForward: Bool
        var skipBackward: Bool
        /// The scrubber, and the speed
        var scrubs = true
    }

    /// What the Lock Screen and the headphones are offered now. Read by
    /// the tests, and written to the system by
    /// `updateTrackCommandAvailability`.
    var remoteCommandAvailability: RemoteCommandAvailability {
        let next = trackNavigationOwner != nil && canGoNext
        let previous = trackNavigationOwner != nil && canGoPrevious
        // ±10s stands wherever no arrow does — no flow driving tracks, or
        // one with nowhere to step (a prayer opened alone) — so a missed
        // line can still be replayed from the Lock Screen.
        let skips = !next && !previous && allowsSeeking
        return RemoteCommandAvailability(
            // Track arrows appear only where there is somewhere to go.
            next: next,
            previous: previous,
            skipForward: skips,
            skipBackward: skips,
            scrubs: allowsSeeking
        )
    }

    private func updateTrackCommandAvailability() {
        guard integratesWithSystem else { return }
        let center = MPRemoteCommandCenter.shared()
        let available = remoteCommandAvailability
        center.nextTrackCommand.isEnabled = available.next
        center.previousTrackCommand.isEnabled = available.previous
        center.skipForwardCommand.isEnabled = available.skipForward
        center.skipBackwardCommand.isEnabled = available.skipBackward
        center.seekForwardCommand.isEnabled = available.scrubs
        center.seekBackwardCommand.isEnabled = available.scrubs
        center.changePlaybackPositionCommand.isEnabled = available.scrubs
        center.changePlaybackRateCommand.isEnabled = available.scrubs
    }

    // MARK: - Remote Commands (Lock Screen / headphones / watch)

    /// A press from outside the screen: the Lock Screen, Control Center,
    /// the headphones, the car
    enum RemoteCommand {
        case play
        case pause
        case togglePlayPause
        case nextTrack
        case previousTrack
    }

    /// What a remote press does, in one place, so the Lock Screen's
    /// targets and the tests take the same path.
    ///
    /// An owner with a transport of its own answers play and pause first —
    /// even with no track loaded, since a spoken Rosary paused between
    /// prayers has let its last one go and still has everything to resume.
    ///
    /// AirPods double/triple presses arrive as track commands, not skips.
    /// `.noSuchContent` at the ends: reporting `.success` for a press that
    /// did nothing tells iOS the gesture landed, so the user gets neither
    /// movement nor feedback.
    @discardableResult
    func handleRemoteCommand(_ command: RemoteCommand) -> MPRemoteCommandHandlerStatus {
        switch command {
        case .play, .pause, .togglePlayPause:
            let request: TransportRequest = switch command {
            case .play: .play
            case .pause: .pause
            default: .toggle
            }
            if let owner = transportHandler {
                owner(request)
                return .success
            }
            guard player != nil else { return .noActionableNowPlayingItem }
            switch request {
            case .play: play()
            case .pause: pause()
            case .toggle: togglePlayback()
            }
            return .success
        case .nextTrack:
            guard let advance = onNextTrack else { return .noActionableNowPlayingItem }
            guard canGoNext else { return .noSuchContent }
            advance()
            return .success
        case .previousTrack:
            guard let back = onPreviousTrack else { return .noActionableNowPlayingItem }
            guard canGoPrevious else { return .noSuchContent }
            back()
            return .success
        }
    }

    /// Headphones pulled out, or the car's audio gone: the system has
    /// paused the player, and the owner's transport pauses with it, so a
    /// flow waiting between two recordings never begins the next from
    /// the phone's speaker
    func audioRouteLost() {
        if let owner = transportHandler {
            owner(.pause)
        } else {
            pause()
        }
    }

    private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            self?.handleRemoteCommand(.play) ?? .noActionableNowPlayingItem
        }
        center.pauseCommand.addTarget { [weak self] _ in
            self?.handleRemoteCommand(.pause) ?? .noActionableNowPlayingItem
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.handleRemoteCommand(.togglePlayPause) ?? .noActionableNowPlayingItem
        }

        center.skipForwardCommand.isEnabled = true
        center.skipForwardCommand.preferredIntervals = [10]
        center.skipForwardCommand.addTarget { [weak self] _ in
            guard let self, self.player != nil else { return .noActionableNowPlayingItem }
            self.skipForward()
            return .success
        }

        center.skipBackwardCommand.isEnabled = true
        center.skipBackwardCommand.preferredIntervals = [10]
        center.skipBackwardCommand.addTarget { [weak self] _ in
            guard let self, self.player != nil else { return .noActionableNowPlayingItem }
            self.skipBackward()
            return .success
        }

        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let self, self.player != nil,
                  let event = event as? MPChangePlaybackPositionCommandEvent else {
                return .noActionableNowPlayingItem
            }
            // A span shown in place of the recording (a set's silence) is
            // the clock's, not the few seconds of recording beneath it
            guard self.nowPlayingTimeline == nil else { return .commandFailed }
            self.seek(to: event.positionTime)
            return .success
        }

        // Without these, an AirPods double-tap does nothing at all.
        center.nextTrackCommand.addTarget { [weak self] _ in
            self?.handleRemoteCommand(.nextTrack) ?? .noActionableNowPlayingItem
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            self?.handleRemoteCommand(.previousTrack) ?? .noActionableNowPlayingItem
        }

        // Press-and-hold scrubbing. Wired remotes, most Bluetooth car head
        // units, and Apple TV send seekForward/seekBackward rather than the
        // skip commands, so without these a hold gesture does nothing.
        center.seekForwardCommand.addTarget { [weak self] event in
            guard let self, self.player != nil,
                  let event = event as? MPSeekCommandEvent else { return .noActionableNowPlayingItem }
            self.handleSeekGesture(type: event.type, forward: true)
            return .success
        }
        center.seekBackwardCommand.addTarget { [weak self] event in
            guard let self, self.player != nil,
                  let event = event as? MPSeekCommandEvent else { return .noActionableNowPlayingItem }
            self.handleSeekGesture(type: event.type, forward: false)
            return .success
        }

        // Narration speed, from the Lock Screen and CarPlay. While a flow
        // plays at a speed of its own — a book, a chant being learned —
        // the speed chosen there is that flow's too: taken as the app's,
        // it set the Rosary's pace from a LibriVox reading, and held a
        // book asked for at 2× to the narration's 1.7×.
        center.changePlaybackRateCommand.supportedPlaybackRates = Self.supportedRates.map(NSNumber.init)
        center.changePlaybackRateCommand.addTarget { [weak self] event in
            guard let self, self.player != nil,
                  let event = event as? MPChangePlaybackRateCommandEvent else {
                return .noActionableNowPlayingItem
            }
            if let borrower = self.rateBorrower {
                self.setPlaybackRate(Double(event.playbackRate), remember: false, borrower: borrower)
            } else {
                self.setPlaybackRate(Double(event.playbackRate))
            }
            return .success
        }

        // Anything left at its default `isEnabled = true` with no target
        // draws a live control that does nothing. Turn them off explicitly.
        for unsupported in [
            center.stopCommand,
            center.changeRepeatModeCommand,
            center.changeShuffleModeCommand,
            center.likeCommand,
            center.dislikeCommand,
            center.bookmarkCommand,
            center.ratingCommand,
            center.enableLanguageOptionCommand,
            center.disableLanguageOptionCommand
        ] as [MPRemoteCommand] {
            unsupported.isEnabled = false
        }

        updateTrackCommandAvailability()
    }

    // MARK: - Playback Rate

    /// The speeds offered as presets: to the system, which draws the Lock
    /// Screen's and CarPlay's speed control from a list, and on the
    /// Spiritual Reading shelf. The narration's own slider reaches every
    /// speed in `rateRange`, and the service takes any of them.
    static let supportedRates: [Double] = [0.75, 1.0, 1.25, 1.5, 2.0]

    /// Every speed the narration can be set to, and the bounds of the one
    /// remembered: slower than 0.7× the voice drags, faster than 1.7× the
    /// prayers run into one another
    static let rateRange: ClosedRange<Double> = 0.7...1.7

    /// The widest a speed borrowed for a while may go — the reading
    /// shelf's presets reach 2× for a slow LibriVox volunteer — so the
    /// narration's bounds never cut short a book's own speed
    private static let borrowedRateRange: ClosedRange<Double> = 0.5...2.0

    /// Any speed brought into a range and onto its twentieths — 1.15×,
    /// never 1.1500000001× — and a speed that is none at all (a key never
    /// written reads back as 0) taken as 1×. A speed off the preset list
    /// once became 1× wherever it was read.
    static func resolvedRate(_ rate: Double, in range: ClosedRange<Double> = rateRange) -> Double {
        guard rate.isFinite, rate > 0 else { return 1.0 }
        let clamped = min(max(rate, range.lowerBound), range.upperBound)
        return (clamped * 20).rounded() / 20
    }

    private static let rateStorageKey = "userSettings.narrationRate"

    /// The speed of whatever is playing — the app's own, or one a flow has
    /// borrowed. Applied only while playing, since setting a non-zero rate
    /// on an AVPlayer is itself a command to start playing.
    private(set) var playbackRate: Double

    /// The app's narration speed, persisted — a reader who needs 1.25x
    /// needs it every time. It is what the speed controls show and set,
    /// whoever holds the player: a chant slowed to 0.75x for practice
    /// once showed there as the narration's speed, and dragging the
    /// slider retuned the chant.
    private(set) var appRate: Double

    /// The flow the transport's speed is lent to, named by its
    /// track-navigation owner, while it runs at a speed of its own.
    ///
    /// The speed is that flow's only while it holds the arrows: another
    /// flow taking them gets the app's own speed back
    /// (`setTrackNavigation`). Lent with no end but the lender's own
    /// hand-back, a chant practised at 0.75x slowed the next Rosary's
    /// meditations, and every one after it, until the app was relaunched.
    private var rateBorrower: AnyHashable?

    /// Sets the speed of whatever is playing.
    ///
    /// `remember` writes it as the app-wide narration speed. A flow that
    /// keeps its own — the Spiritual Reading shelf, where the speed
    /// belongs to the book and its reader, or a chant slowed to be
    /// learned — passes false and names itself as `borrower`, so choosing
    /// 1.5x for a slow LibriVox volunteer does not also speed up the
    /// Rosary's meditations.
    func setPlaybackRate(_ rate: Double, remember: Bool = true, borrower: AnyHashable? = nil) {
        let resolved = Self.resolvedRate(rate, in: remember ? Self.rateRange : Self.borrowedRateRange)
        playbackRate = resolved
        if remember {
            appRate = resolved
            defaults.set(resolved, forKey: Self.rateStorageKey)
        }
        rateBorrower = remember ? nil : borrower
        if isPlaying { player?.rate = Float(resolved) }
        updateNowPlayingPlaybackState()
    }

    /// Sets the app's narration speed, as its controls do: kept, and heard
    /// at once — unless the player is running at a speed a flow borrowed,
    /// which is that flow's to keep. The app's speed comes back when its
    /// claim ends.
    func setAppRate(_ rate: Double) {
        let resolved = Self.resolvedRate(rate)
        appRate = resolved
        defaults.set(resolved, forKey: Self.rateStorageKey)
        guard rateBorrower == nil else { return }
        playbackRate = resolved
        if isPlaying { player?.rate = Float(resolved) }
        updateNowPlayingPlaybackState()
    }

    /// The app's speed as the slider is dragged: heard as it goes when the
    /// player runs at the app's speed, and kept only by `setAppRate` when
    /// the finger lifts. Never retunes a borrowed speed, nor clears it.
    func previewAppRate(_ rate: Double) {
        guard rateBorrower == nil else { return }
        let resolved = Self.resolvedRate(rate)
        playbackRate = resolved
        if isPlaying { player?.rate = Float(resolved) }
        updateNowPlayingPlaybackState()
    }

    /// Puts the app-wide narration speed back, for a flow that borrowed
    /// the transport at a speed of its own.
    func restoreRememberedRate() {
        setPlaybackRate(appRate, remember: false)
    }

    /// Hands the app's speed back for `borrower`, and only if the speed is
    /// still its loan: a flow that borrowed since keeps its own.
    func restoreRememberedRate(from borrower: AnyHashable) {
        guard rateBorrower == borrower else { return }
        restoreRememberedRate()
    }

    // MARK: - Claims

    /// The claim that holds the player, or nil while a flow without one
    /// drives it (or nothing does). There is at most one.
    private(set) var holder: AudioClaim?

    /// The claim whose load put the current item in the player, by its
    /// serial — nil for an item a flow without a claim loaded, or none.
    /// A claim holds an item only while it holds the player and this is
    /// its serial; the URL alone could not say so, since two flows load
    /// the same recordings (the consecration's chants are the library's).
    private var itemOwnerSerial: Int?

    private var nextClaimSerial = 0

    /// The system has taken the audio — a phone call, Siri, a navigation
    /// prompt. The transport stops; what was wanted sounding stays wanted
    /// (`userIntendsPlayback`), for the interruption's end to give back.
    func interruptionBegan() {
        // Read the user's intent, not the transport: the system has
        // usually already paused us, so `isPlaying` may have been
        // reconciled to false before this runs.
        if userIntendsPlayback, player != nil, currentTime > 0 {
            rewindOnResume = true
        }
        isPlaying = false
        updateNowPlayingPlaybackState()
    }

    /// Whether the player is in use: sounding, or silent only because the
    /// system has taken the audio for a while and will hand it back. A
    /// chant stopped by a phone call is still the chant's.
    var isInUse: Bool { isPlaying || userIntendsPlayback }

    /// Takes the player for a flow, and ends whatever claim held it: that
    /// claim is told (`onRevoked`), its borrowed speed goes back, and its
    /// Lock Screen arrows and callbacks come off.
    ///
    /// `rate` is the speed the flow plays at: the app's own, or one it
    /// borrows until its claim ends. `ifIdle` declines — returns nil and
    /// leaves the player as it is — while the player is in use
    /// (`isInUse`): a consecration day does not take the player from a
    /// chant the library is singing until its own play is pressed, nor
    /// from one a phone call has stopped, which the call's end resumes.
    /// Declining on `isPlaying` alone, a day opened during the call took
    /// the player and the chant never came back.
    func claim(
        _ kind: AudioOwnerKind,
        rate: AudioRatePolicy = .app,
        ifIdle: Bool = false,
        onRevoked: @escaping () -> Void = {}
    ) -> AudioClaim? {
        if ifIdle, isInUse { return nil }
        // A sleep timer is the flow's it was set for, never the next one's
        setSleepTimer(nil)
        if let holder { revoke(holder) }
        // Arrows a flow without a claim left on the Lock Screen go with the
        // player: they would step a flow that is no longer sounding
        if let owner = trackNavigationOwner { clearTrackNavigation(owner: owner) }
        nextClaimSerial += 1
        let claim = AudioClaim(
            service: self,
            serial: nextClaimSerial,
            kind: kind,
            ratePolicy: rate,
            onRevoked: onRevoked
        )
        holder = claim
        switch rate {
        case .app:
            if rateBorrower != nil { restoreRememberedRate() }
        case .borrowed(let borrowed):
            setPlaybackRate(borrowed, remember: false, borrower: claim.token)
        }
        return claim
    }

    /// Whether `claim` holds the player and the item in it is its own
    func holdsItem(_ claim: AudioClaim) -> Bool {
        holder === claim && itemOwnerSerial == claim.serial && currentURL != nil
    }

    /// Ends `claim` because another flow took the player. Its arrows and
    /// its speed go first, so the notice finds the player already let go.
    private func revoke(_ claim: AudioClaim) {
        guard holder === claim else { return }
        holder = nil
        clearTrackNavigation(owner: claim.token)
        if case .borrowed = claim.ratePolicy {
            restoreRememberedRate(from: claim.token)
        }
        claim.onRevoked()
    }

    /// Ends `claim` at its own hand: its item stopped and the session given
    /// back if the item is its own, its arrows off, the app's speed back.
    /// Nothing at all for a claim already ended — a flow that took the
    /// player since is not silenced by a late teardown.
    ///
    /// A player holding no recording is put away too: it is what the
    /// claim's own `unload` left between two steps, with the Lock Screen
    /// entry kept for a next load that is now not coming. A consecration
    /// day ends on its readings, which have no chant, so kept for its
    /// item alone, every day whose chant was heard left the Veni Creator
    /// on the Lock Screen over nothing, and the session held.
    func release(_ claim: AudioClaim) {
        guard holder === claim else { return }
        let putAway = holdsItem(claim) || currentURL == nil
        holder = nil
        if putAway {
            reset()
            deactivateSession()
        }
        clearTrackNavigation(owner: claim.token)
        if case .borrowed = claim.ratePolicy {
            restoreRememberedRate(from: claim.token)
        }
    }

    /// Loads a recording for `claim`. A recording already in the player
    /// but loaded by someone else is loaded afresh, from its top: a claim
    /// never inherits another's item, paused wherever it was left.
    @MainActor
    func load(
        for claim: AudioClaim,
        url: URL,
        title: String?,
        subtitle: String?,
        artworkAssetName: String?,
        album: String?,
        queueIndex: Int?,
        queueCount: Int?,
        claimNowPlaying: Bool,
        startAt: Double
    ) async -> Bool {
        guard holder === claim else { return false }
        if url == currentURL, player != nil, itemOwnerSerial != claim.serial {
            reset(preservingNowPlaying: true)
        }
        let ready = await performLoad(
            from: url.absoluteString,
            title: title,
            subtitle: subtitle,
            artworkAssetName: artworkAssetName,
            artworkImage: nil,
            album: album,
            queueIndex: queueIndex,
            queueCount: queueCount,
            claimNowPlaying: claimNowPlaying,
            startAt: startAt,
            claim: claim
        )
        return ready && holder === claim
    }

    /// The claim's speed changed: a borrowed one stays borrowed, at the
    /// new speed; the app's is set as the app's
    func setRate(_ rate: Double, for claim: AudioClaim) {
        guard holder === claim else { return }
        switch claim.ratePolicy {
        case .borrowed:
            claim.ratePolicy = .borrowed(rate)
            setPlaybackRate(rate, remember: false, borrower: claim.token)
        case .app:
            setAppRate(rate)
        }
    }

    /// Puts the claim's Lock Screen arrows and transport handling on the
    /// player, or takes them off, while it holds the player
    func installNavigation(for claim: AudioClaim) {
        guard holder === claim else { return }
        guard let navigation = claim.navigation else {
            clearTrackNavigation(owner: claim.token)
            return
        }
        setTrackNavigation(
            owner: claim.token,
            canGoNext: navigation.canGoNext,
            canGoPrevious: navigation.canGoPrevious,
            onNext: navigation.onNext,
            onPrevious: navigation.onPrevious,
            onTransport: claim.onTransport
        )
    }

    // MARK: - Sleep Timer

    /// How a sleep timer ends: at a chosen span, or when the reading
    /// being played reaches its own end.
    enum SleepTimer: Equatable {
        case after(minutes: Int)
        case endOfTrack
    }

    /// The armed timer, or nil. Observed, so a view can draw the moon
    /// filled and name what it is waiting for.
    private(set) var sleepTimer: SleepTimer?

    /// Seconds left before the fade begins — nil when nothing is armed,
    /// and nil for `.endOfTrack`, whose end is the track's own.
    private(set) var sleepRemaining: Int?

    private var sleepTask: Task<Void, Never>?

    /// Arms (or re-arms) the sleep timer. Passing nil disarms it.
    ///
    /// It is the timer of the flow that holds the player when it is set,
    /// and ends when another flow takes the player (`claim`,
    /// `setTrackNavigation`), as it does when its own flow is left.
    ///
    /// A devotional recording is not guillotined: the last four seconds
    /// fade out, so the voice withdraws rather than being cut off, and
    /// the volume is restored afterwards so the next play is not silent.
    func setSleepTimer(_ timer: SleepTimer?) {
        sleepTask?.cancel()
        sleepTask = nil
        sleepTimer = timer
        sleepRemaining = nil

        guard let timer else { return }
        guard case .after(let minutes) = timer else {
            // `.endOfTrack` needs no clock — the end-of-playback observer
            // already fires there, and `handleSleepAtTrackEnd` reads it.
            return
        }

        sleepRemaining = minutes * 60
        sleepTask = Task { @MainActor [weak self] in
            while let self, let left = self.sleepRemaining, left > 0 {
                // A paused reading does not burn its timer down — and it
                // does not wake the main actor once a second either,
                // which an armed hour would have done three thousand
                // times over.
                let step: Duration = self.isPlaying ? .seconds(1) : .seconds(5)
                try? await Task.sleep(for: step)
                guard !Task.isCancelled, self.sleepTimer != nil else { return }
                guard self.isPlaying else { continue }
                self.sleepRemaining = max(0, left - 1)
            }
            guard let self, !Task.isCancelled, self.sleepTimer != nil else { return }
            await self.fadeOutAndPause()
        }
    }

    /// Whether a `.endOfTrack` timer should stop the reading here rather
    /// than letting it run on. Read by the flow that owns track stepping.
    func consumeEndOfTrackSleep() -> Bool {
        guard sleepTimer == .endOfTrack else { return false }
        setSleepTimer(nil)
        return true
    }

    /// Withdraws the voice over four seconds, then pauses and restores
    /// the volume for next time.
    ///
    /// Disarming the timer during the fade calls it off entirely: the
    /// volume comes back and the reading runs on. Falling through to
    /// `pause()` here stopped a reading a second after the reader had
    /// explicitly asked it to keep going.
    private func fadeOutAndPause() async {
        settleVolume()
        let steps = 16
        for step in 0..<steps {
            guard !Task.isCancelled, sleepTimer != nil else {
                player?.volume = 1
                return
            }
            player?.volume = Float(1.0 - Double(step + 1) / Double(steps))
            try? await Task.sleep(for: .milliseconds(250))
        }
        pause()
        player?.volume = 1
        sleepTimer = nil
        sleepRemaining = nil
        sleepTask = nil
    }

    /// True while a press-and-hold scrub is running. The transport observer
    /// checks it before reconciling `isPlaying`, so a scrub can never be
    /// mistaken for the user starting or stopping playback.
    private(set) var isScrubbing = false
    private var wasPlayingBeforeSeek = false
    private var scrubTask: Task<Void, Never>?

    /// Press-and-hold scrub.
    ///
    /// Deliberately NOT done by assigning `player.rate`: these assets are
    /// MP3, which AVFoundation cannot play in fast reverse, and a non-zero
    /// rate is itself a command to start playing — so a hold-to-rewind
    /// while paused would have begun playback, and the transport observer
    /// would have laundered the scrub back into `isPlaying`. Stepping with
    /// `seek` works in both directions and never changes play state.
    private func handleSeekGesture(type: MPSeekCommandEventType, forward: Bool) {
        switch type {
        case .beginSeeking:
            guard !isScrubbing else { return }
            isScrubbing = true
            wasPlayingBeforeSeek = isPlaying
            scrubTask = Task { @MainActor [weak self] in
                while let self, self.isScrubbing, !Task.isCancelled {
                    let step: Double = forward ? 3 : -3
                    self.seek(to: min(max(self.currentTime + step, 0), self.duration))
                    try? await Task.sleep(for: .milliseconds(200))
                }
            }
        case .endSeeking:
            endScrub()
        @unknown default:
            endScrub()
        }
    }

    private func endScrub() {
        scrubTask?.cancel()
        scrubTask = nil
        guard isScrubbing else { return }
        isScrubbing = false
        // Restore exactly the state the gesture started in.
        player?.rate = wasPlayingBeforeSeek ? Float(playbackRate) : 0
        isPlaying = wasPlayingBeforeSeek
        updateNowPlayingPlaybackState()
    }

    // MARK: - Now Playing Info

    /// Swaps the Lock Screen painting for a track already published —
    /// the set's painting arriving a moment after its narration loaded.
    /// Nothing else about the track changes, so only the artwork moves.
    @MainActor
    func updateNowPlayingArtwork(image: UIImage) {
        nowPlayingArtworkImage = image
        guard player != nil else { return }
        updateNowPlayingInfo()
    }

    /// The Lock Screen's entry as last published, or nil when there is
    /// none. Kept whether or not this instance speaks to the system, so a
    /// test can read what the Lock Screen would show.
    private(set) var nowPlayingInfo: [String: Any]?

    /// The painting the Lock Screen falls back on when a flow names none
    /// that the app has: never a blank square where a picture belongs
    static let fallbackArtworkAsset = "mary_sistine_madonna"

    /// The asset the Lock Screen's picture is drawn from, for the tests:
    /// the flow's own, else the fallback. Nil when the flow handed over an
    /// image of its own (a book's cloth).
    var nowPlayingArtworkName: String? {
        nowPlayingArtworkImage == nil ? (nowPlayingArtworkAsset ?? Self.fallbackArtworkAsset) : nil
    }

    /// A span the Lock Screen's scrubber shows in place of the recording's
    /// own: a set of chants keeping a silence of several minutes plays a
    /// few seconds of bundled silence on a loop, and its scrubber would
    /// otherwise run 0:00 to 0:05 over and over.
    struct NowPlayingTimeline: Equatable {
        /// The whole span
        var duration: Double
        /// What is left of it while it is held still
        var remaining: Double
        /// When it ends, while it is running; nil while it is held
        var endsAt: Date?

        var elapsed: Double {
            let left = endsAt.map { max(0, $0.timeIntervalSinceNow) } ?? remaining
            return min(max(0, duration - left), duration)
        }
    }

    /// The span in place of the recording's, for the item loaded now.
    /// Let go when another item is loaded or the player is reset.
    private var nowPlayingTimeline: NowPlayingTimeline?

    /// Shows `timeline` on the Lock Screen in place of the recording's own
    /// length and place, while `claim` holds the item. Nil gives the
    /// recording's back.
    func setNowPlayingTimeline(_ timeline: NowPlayingTimeline?, for claim: AudioClaim) {
        guard holdsItem(claim) else { return }
        nowPlayingTimeline = timeline
        updateNowPlayingInfo()
    }

    /// Names a step of `claim`'s flow that has no recording — a mystery
    /// with no narration — on the Lock Screen entry kept from the step
    /// before, so it does not go on naming the step left. Nothing while
    /// another flow holds the player, or when no entry stands.
    func setNowPlayingDetails(
        for claim: AudioClaim,
        title: String?,
        subtitle: String?,
        artworkAssetName: String?,
        album: String?,
        queueIndex: Int?,
        queueCount: Int?
    ) {
        guard holder === claim, nowPlayingInfo != nil else { return }
        nowPlayingTitle = title
        nowPlayingSubtitle = subtitle
        nowPlayingArtworkAsset = artworkAssetName
        nowPlayingArtworkImage = nil
        nowPlayingAlbum = album
        nowPlayingQueueIndex = queueIndex
        nowPlayingQueueCount = queueCount
        updateNowPlayingInfo()
    }

    /// The Lock Screen's length, place and speed: the recording's, or the
    /// span shown in its place, which runs at the clock's pace
    private var publishedTimeline: (duration: Double, elapsed: Double, rate: Double) {
        if let timeline = nowPlayingTimeline {
            let running = isPlaying && timeline.endsAt != nil
            return (timeline.duration, timeline.elapsed, running ? 1.0 : 0.0)
        }
        return (duration, currentTime, isPlaying ? playbackRate : 0.0)
    }

    /// Publishes metadata to the Lock Screen / Control Center.
    private func updateNowPlayingInfo() {
        let timeline = publishedTimeline
        var info: [String: Any] = [:]
        info[MPMediaItemPropertyTitle] = nowPlayingTitle ?? String(localized: "Meditation", comment: "Lock Screen: the title shown when the recording playing has no title of its own")
        info[MPMediaItemPropertyArtist] = nowPlayingSubtitle ?? "Lumen Viae"
        info[MPMediaItemPropertyPlaybackDuration] = timeline.duration
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = timeline.elapsed
        info[MPNowPlayingInfoPropertyPlaybackRate] = timeline.rate
        info[MPNowPlayingInfoPropertyDefaultPlaybackRate] = nowPlayingTimeline == nil ? playbackRate : 1.0
        info[MPNowPlayingInfoPropertyMediaType] = MPNowPlayingInfoMediaType.audio.rawValue
        info[MPNowPlayingInfoPropertyIsLiveStream] = false
        if let album = nowPlayingAlbum {
            info[MPMediaItemPropertyAlbumTitle] = album
        }
        // "3 of 5" on the Lock Screen, so a user stepping through with the
        // arrows knows where in the Rosary they are without unlocking.
        if let index = nowPlayingQueueIndex, let count = nowPlayingQueueCount {
            info[MPNowPlayingInfoPropertyPlaybackQueueIndex] = index
            info[MPNowPlayingInfoPropertyPlaybackQueueCount] = count
        }
        info[MPMediaItemPropertyArtwork] = lockScreenArtwork()
        publish(info)
    }

    /// Writes the entry to the Lock Screen, or clears it
    private func publish(_ info: [String: Any]?) {
        nowPlayingInfo = info
        guard integratesWithSystem else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = info == nil ? .stopped : (isPlaying ? .playing : .paused)
    }

    /// Nominal bounds for Lock Screen artwork. The request handler hands
    /// back the asset at its natural size and the system scales it.
    private static let artworkBounds = CGSize(width: 1024, height: 1024)

    /// The painting on the Lock Screen player: the image a flow handed
    /// over, else the asset it named, else the fallback — a chant, a
    /// prayer or a reading whose flow named none once stood over a blank
    /// square.
    ///
    /// The image is loaded inside the request handler, which the system
    /// calls lazily and off this path: decoding a full-screen painting
    /// here would run on the main actor at exactly the moment the
    /// artwork transition is animating on screen.
    private func lockScreenArtwork() -> MPMediaItemArtwork {
        if let image = nowPlayingArtworkImage {
            if let cached = cachedImageArtwork, cached.image === image {
                return cached.artwork
            }
            let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            cachedImageArtwork = (image, artwork)
            return artwork
        }

        let asset = nowPlayingArtworkAsset ?? Self.fallbackArtworkAsset
        if let cached = cachedArtwork, cached.asset == asset {
            return cached.artwork
        }
        let artwork = MPMediaItemArtwork(boundsSize: Self.artworkBounds) { _ in
            // A name the catalog lacks falls back rather than draw nothing
            PaintingSource.image(named: asset) ?? UIImage(named: Self.fallbackArtworkAsset) ?? UIImage()
        }
        cachedArtwork = (asset, artwork)
        return artwork
    }

    /// Cheap update of just position/rate after play/pause/seek.
    ///
    /// The elapsed/rate pair must be written together: iOS extrapolates the
    /// Lock Screen scrubber from elapsed at the moment rate was set, so a
    /// stale elapsed makes the scrubber drift or crawl over silence.
    private func updateNowPlayingPlaybackState() {
        guard var info = nowPlayingInfo else {
            // Nothing published since the last reset: only a loaded item
            // earns an entry, or a pause after leaving would bring back a
            // Lock Screen player for a flow that has ended
            if player != nil { updateNowPlayingInfo() }
            return
        }
        let timeline = publishedTimeline
        // With no recording in the player — a flow between two of its own,
        // the next one on its way — the length published stands, rather
        // than read 0:00 of 0:00
        if player != nil || nowPlayingTimeline != nil {
            info[MPMediaItemPropertyPlaybackDuration] = timeline.duration
        }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = timeline.elapsed
        info[MPNowPlayingInfoPropertyPlaybackRate] = timeline.rate
        info[MPNowPlayingInfoPropertyDefaultPlaybackRate] = nowPlayingTimeline == nil ? playbackRate : 1.0
        publish(info)
    }

    // MARK: - Loading Audio

    /// Loads audio from a URL string, skipping if the same URL is already
    /// loaded. `title`/`subtitle`/`artworkAssetName` feed the Lock Screen.
    ///
    /// `claimNowPlaying` makes this the Now Playing app as soon as the
    /// audio is ready, before any on-screen play — hands-off prayer needs
    /// headphone presses to reach it. Callers that must not take the
    /// route until the user presses play leave it off.
    ///
    /// Returns whether *this* call left the audio ready to play. A caller
    /// cannot tell that from the service's own state afterwards: a load
    /// superseded by a newer one returns silently, and the newer one has
    /// already zeroed `duration` and cleared `errorMessage` on its way
    /// past — so "no error and no duration" reads identically to a real
    /// network failure. Judging by that is how a stale load came to
    /// report the live one as unreachable.
    ///
    /// For a flow that holds no claim: loading takes the player, so a claim
    /// held by anyone is at an end, with notice. A flow with a claim loads
    /// through it (`AudioClaim.load`).
    @MainActor
    @discardableResult
    func loadAudio(
        from urlString: String,
        title: String? = nil,
        subtitle: String? = nil,
        artworkAssetName: String? = nil,
        artworkImage: UIImage? = nil,
        album: String? = nil,
        queueIndex: Int? = nil,
        queueCount: Int? = nil,
        claimNowPlaying: Bool = false,
        startAt: Double = 0
    ) async -> Bool {
        if let holder { revoke(holder) }
        return await performLoad(
            from: urlString,
            title: title,
            subtitle: subtitle,
            artworkAssetName: artworkAssetName,
            artworkImage: artworkImage,
            album: album,
            queueIndex: queueIndex,
            queueCount: queueCount,
            claimNowPlaying: claimNowPlaying,
            startAt: startAt,
            claim: nil
        )
    }

    /// The load itself, for a flow without a claim or through one. A load
    /// carries its claim through every await, as it carries its generation:
    /// a claim ended while its recording was still arriving drops the
    /// recording rather than leaving it in the player for nobody.
    @MainActor
    private func performLoad(
        from urlString: String,
        title: String?,
        subtitle: String?,
        artworkAssetName: String?,
        artworkImage: UIImage?,
        album: String?,
        queueIndex: Int?,
        queueCount: Int?,
        claimNowPlaying: Bool,
        startAt: Double,
        claim: AudioClaim?
    ) async -> Bool {
        guard let url = URL(string: urlString) else {
            errorMessage = String(localized: "This recording can't be played.", comment: "Player error when a recording's address is broken")
            return false
        }

        // Skip if same URL already loaded
        if url == currentURL && player != nil {
            itemOwnerSerial = claim?.serial
            nowPlayingTitle = title ?? nowPlayingTitle
            nowPlayingSubtitle = subtitle ?? nowPlayingSubtitle
            nowPlayingArtworkAsset = artworkAssetName ?? nowPlayingArtworkAsset
            nowPlayingArtworkImage = artworkImage ?? nowPlayingArtworkImage
            nowPlayingAlbum = album ?? nowPlayingAlbum
            nowPlayingQueueIndex = queueIndex ?? nowPlayingQueueIndex
            nowPlayingQueueCount = queueCount ?? nowPlayingQueueCount
            // An end held under a gentle pause belongs to the last hearing
            // of this track, not this one: it starts again from the top
            if endedWhileLettingDown {
                endedWhileLettingDown = false
                seek(to: 0)
            }
            // The same track handed over again with a place to resume
            // from still has to go there. This branch never touches the
            // transport, so without the seek a resume into the track
            // already loaded would silently start from wherever the
            // playhead happened to be.
            if startAt > 0, duration > 0, startAt < duration - 1 {
                seek(to: startAt)
            }
            updateNowPlayingInfo()
            // Ready only once the duration is known — a second call for a
            // track whose first load is still in flight is not a failure,
            // but it is not ready either.
            return duration > 0
        }

        // reset() invalidates any in-flight load; claim our generation
        // after. Now Playing survives so switching mysteries doesn't
        // collapse the Lock Screen player mid-session.
        reset(preservingNowPlaying: true)
        let generation = loadGeneration

        isLoading = true
        currentURL = url
        itemOwnerSerial = claim?.serial
        nowPlayingTitle = title
        nowPlayingSubtitle = subtitle
        nowPlayingArtworkAsset = artworkAssetName
        nowPlayingArtworkImage = artworkImage
        nowPlayingAlbum = album
        nowPlayingQueueIndex = queueIndex
        nowPlayingQueueCount = queueCount

        // One asset, shared by the player item and the duration load. Built
        // separately, the same presigned URL was opened twice for every
        // track — the player's fetch plus a throwaway asset's.
        let asset = AVURLAsset(url: url)
        let playerItem = AVPlayerItem(asset: asset)
        let voice = playerForNextRecording()
        voice.replaceCurrentItem(with: playerItem)
        player = voice
        player?.isMuted = isMuted || SilentTesting.isOn

        do {
            let cmDuration = try await asset.load(.duration)

            // A newer load (or a reset) owns the state now — hands off.
            guard generation == loadGeneration else { return false }
            // The claim this load was for has ended: the recording is
            // nobody's now
            if let claim, holder !== claim {
                reset()
                return false
            }

            duration = CMTimeGetSeconds(cmDuration)
            if duration.isNaN || duration.isInfinite {
                duration = 0
            }

            // An unplayable/indefinite asset would leave a silently dead
            // transport — say so instead.
            guard duration > 0 else {
                reset()
                errorMessage = String(
                    localized: "Audio unavailable — try again later",
                    comment: "Player error when a recording loaded but cannot be played"
                )
                return false
            }
        } catch {
            // Superseded loads exit without touching the newer load's state.
            guard generation == loadGeneration else { return false }
            isLoading = false
            if let claim, holder !== claim {
                reset()
                return false
            }

            // Cancelled while current (view going away): quiet exit.
            if Task.isCancelled { return false }

            // The asset is unreachable (offline, or an expired link) —
            // tear down so the UI shows the failure instead of a dead
            // transport that plays silence.
            #if DEBUG
            print("AudioService: Failed to load audio: \(error)")
            #endif
            reset()
            errorMessage = String(
                localized: "Audio unavailable — check your connection",
                comment: "Player error when a recording could not be loaded, most likely for want of a connection"
            )
            return false
        }

        // Where the voice left off. Seeking before the observers are
        // installed keeps `currentTime` from reporting 0 for a beat and
        // publishing a Lock Screen playhead at the head of a track the
        // reader is resuming forty minutes in.
        if startAt > 0, startAt < duration - 1 {
            await player?.seek(
                to: CMTime(seconds: startAt, preferredTimescale: 600),
                toleranceBefore: .zero,
                toleranceAfter: .zero
            )
            guard generation == loadGeneration else { return false }
            if let claim, holder !== claim {
                reset()
                return false
            }
            currentTime = startAt
        }

        setupTimeObserver()
        setupNotifications(for: playerItem)
        observeTransportState(for: playerItem)
        updateNowPlayingInfo()

        // Become the Now Playing app while the audio is merely ready:
        // otherwise headphone play presses keep controlling whatever app
        // played last until the user has once tapped play on screen, and
        // the Lock Screen shows nothing to resume. Never claim the route
        // while another app is actually playing.
        if claimNowPlaying {
            activateSessionIfIdle()
        }

        isLoading = false
        return true
    }

    /// Activates the audio session when no other app is playing, so remote
    /// commands route here before the first on-screen play.
    private func activateSessionIfIdle() {
        guard integratesWithSystem else { return }
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        guard !session.isOtherAudioPlaying else { return }
        try? session.setActive(true)
        #endif
    }

    // MARK: - Playback Controls

    /// Toggles between play and pause
    func togglePlayback() {
        guard player != nil else { return }
        if isPlaying { pause() } else { play() }
    }

    /// Starts playback (no-op if already playing).
    ///
    /// Refuses to claim a playing state the session never granted: if
    /// activation fails the transport stays paused and says why, instead of
    /// showing a pause icon over silence on screen and on the Lock Screen.
    func play() {
        guard let player, !isPlaying else { return }
        userIntendsPlayback = true
        if endedWhileLettingDown {
            // Its end was held back by the pause: told now, so the flow
            // goes on to what comes next
            endedWhileLettingDown = false
            itemDidPlayToEnd()
            return
        }
        if rewindOnResume {
            rewindOnResume = false
            rewindAfterInterruption()
        }
        // A play over a pause still letting the voice down takes it back:
        // the fade is called off before the session is asked, so a retry
        // that plays later is never paused by the fade's end
        let wasLettingDown = gentlePausePending
        if wasLettingDown {
            gentlePausePending = false
            volumeRamp?.cancel()
            volumeRamp = nil
        }
        guard reactivateSessionIfNeeded() else {
            // Don't claim a playing state the session never granted, but do
            // keep trying in the background — this is usually a phone call
            // still letting go, and it resolves within a second.
            if wasLettingDown {
                // The fade was called off: the pause it owed is made now
                player.pause()
                player.volume = 1
            }
            isPlaying = false
            retryActivationThenPlay()
            updateNowPlayingPlaybackState()
            return
        }
        errorMessage = nil
        if Self.easesIn(resumingAt: currentTime, rampRunning: wasLettingDown || volumeRamp != nil),
           !isMuted, !SilentTesting.isOn {
            // Resumed in the middle of a recording: the voice comes back
            // over a breath instead of mid-syllable at full strength. A
            // recording begun from its start opens on its own silence.
            // (from where a fade let it down to, when one was called off)
            if volumeRamp == nil, !wasLettingDown { player.volume = 0 }
            player.isMuted = false
            rampVolume(of: player, to: 1, over: Self.easeInSeconds)
        } else {
            settleVolume()
        }
        player.rate = Float(playbackRate)
        isPlaying = true
        updateNowPlayingPlaybackState()
    }

    /// Whether a recording's playhead stands at its end, where the
    /// transport stopping is the end being reached, not a pause
    nonisolated static func reachedEnd(at time: Double, of duration: Double) -> Bool {
        guard time.isFinite, duration.isFinite, duration > 0 else { return false }
        return time >= duration - 0.05
    }

    /// Whether a play eases the voice in: a resume partway through a
    /// recording, or a play that interrupts a pause still letting the
    /// voice down
    static func easesIn(resumingAt time: Double, rampRunning: Bool) -> Bool {
        rampRunning || time > 0.5
    }

    /// Pauses as a person pauses: the voice let down over a fifth of a
    /// second, then stopped. The transport says paused at once, so the
    /// play button, the Lock Screen and the Rosary's own state change on
    /// the tap; only the sound trails it. Near a recording's end, or with
    /// nothing heard, it pauses at once, so the end of a track is never
    /// reached inside the fade.
    func pauseGently() {
        // Read live: the published time is half a second old, and at 1.3×
        // a clip's last moments pass faster than the fade
        let now = player?.currentTime().seconds ?? currentTime
        let margin = max(0.6, Self.easeOutSeconds * playbackRate + 0.4)
        guard let player, isPlaying, !SilentTesting.isOn, !player.isMuted,
              now.isFinite, duration - now > margin
        else {
            pause()
            return
        }
        userIntendsPlayback = false
        activationRetryTask?.cancel()
        pendingResumeTask?.cancel()
        isPlaying = false
        isBuffering = false
        updateNowPlayingPlaybackState()
        gentlePausePending = true
        rampVolume(of: player, to: 0, over: Self.easeOutSeconds) { [weak self] player in
            guard let self, self.player === player, self.gentlePausePending else { return }
            self.gentlePausePending = false
            player.pause()
            player.volume = 1
        }
    }

    /// Calls off any ramp and puts the player where the state says: full
    /// volume, muted only if the speaker is off. What every ramp cut
    /// short ends on, so a mute interrupted halfway is never left heard.
    private func settleVolume() {
        volumeRamp?.cancel()
        volumeRamp = nil
        if gentlePausePending {
            gentlePausePending = false
            player?.pause()
        }
        player?.volume = 1
        player?.isMuted = isMuted || SilentTesting.isOn
    }

    /// Moves `player`'s volume to `target` over `seconds` in small steps,
    /// then runs `then` with it. Cancelled by the next ramp, a reset or a
    /// play that does not ease, which leave the volume where they want it.
    private func rampVolume(
        of player: AVPlayer,
        to target: Float,
        over seconds: Double,
        then: (@MainActor (AVPlayer) -> Void)? = nil
    ) {
        volumeRamp?.cancel()
        let from = player.volume
        let steps = max(1, Int(seconds / 0.02))
        volumeRamp = Task { @MainActor [weak self] in
            for step in 1 ... steps {
                try? await Task.sleep(for: .milliseconds(20))
                if Task.isCancelled { return }
                player.volume = from + (target - from) * Float(step) / Float(steps)
            }
            self?.volumeRamp = nil
            then?(player)
        }
    }

    /// Pauses playback (no-op if already paused)
    func pause() {
        userIntendsPlayback = false
        // A user pause outranks any resume still waiting on the session.
        activationRetryTask?.cancel()
        pendingResumeTask?.cancel()
        if volumeRamp != nil {
            // A gentle pause still letting the voice down is made a plain
            // one: stopped now, the volume put back for next time
            player?.pause()
            settleVolume()
        }
        guard let player, isPlaying else { return }
        player.pause()
        isPlaying = false
        isBuffering = false
        updateNowPlayingPlaybackState()
    }

    /// Reactivates the session, retrying the documented race where a just-
    /// ended interruption has not finished tearing down its own session and
    /// `setActive` throws `cannotInterruptOthers`. Swallowing that failure
    /// is what made a post-phone-call resume produce silence.
    ///
    /// - Returns: whether the session is active and safe to play into.
    @discardableResult
    private func reactivateSessionIfNeeded() -> Bool {
        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            return true
        } catch {
            #if DEBUG
            print("AudioService: session activation failed: \(error)")
            #endif
            return false
        }
        #else
        return true
        #endif
    }

    /// Retries activation off the hot path.
    ///
    /// A just-ended interruption may not have finished releasing the session,
    /// so the first `setActive` throws `cannotInterruptOthers`. Retrying must
    /// NOT spin the main thread: this class is main-actor isolated, and the
    /// very callbacks the retry waits on are delivered through the run loop
    /// a `Thread.sleep` would have frozen.
    private func retryActivationThenPlay() {
        activationRetryTask?.cancel()
        activationRetryTask = Task { @MainActor [weak self] in
            for _ in 0..<3 {
                try? await Task.sleep(for: .milliseconds(200))
                guard let self, !Task.isCancelled, self.userIntendsPlayback else { return }
                if self.reactivateSessionIfNeeded() {
                    self.errorMessage = nil
                    self.player?.rate = Float(self.playbackRate)
                    self.isPlaying = true
                    self.updateNowPlayingPlaybackState()
                    return
                }
            }
        }
    }

    private var activationRetryTask: Task<Void, Never>?

    /// What the *user* asked for, as opposed to what the transport is doing.
    ///
    /// The transport observer reconciles `isPlaying` with reality, so by the
    /// time an interruption handler ran, `isPlaying` had often already been
    /// cleared by the system pausing us — and resume-after-a-call never
    /// fired. Only explicit user-intent paths write this.
    private var userIntendsPlayback = false

    /// Takes a recording broken off by an interruption back to where it
    /// can be heard whole: a short one from its first word, a long one a
    /// few seconds before the break. Apple's own advice for spoken audio,
    /// and the difference between a prayer resumed and a prayer cut in
    /// half.
    private func rewindAfterInterruption() {
        guard duration > 0 else { return }
        let target = duration <= Self.restartWholeRecordingUnder
            ? 0
            : max(currentTime - Self.interruptionRewind, 0)
        guard target < currentTime else { return }
        seek(to: target)
    }

    /// The voice's time read from the player itself: `currentTime` is
    /// published, and up to half a second old
    var liveTime: Double {
        guard let time = player?.currentTime().seconds, time.isFinite else { return currentTime }
        return time
    }

    /// Seeks to a specific time in seconds. `precisely` lands within a
    /// twentieth of a second, for two phones praying in step.
    func seek(to time: Double, precisely: Bool = false) {
        guard let player else { return }
        // A place chosen after an interruption is the place to resume
        rewindOnResume = false
        endedWhileLettingDown = false
        let cmTime = CMTime(seconds: time, preferredTimescale: 600)
        if precisely {
            let slack = CMTime(seconds: 0.05, preferredTimescale: 600)
            player.seek(to: cmTime, toleranceBefore: slack, toleranceAfter: slack)
        } else {
            player.seek(to: cmTime)
        }
        currentTime = time
        updateNowPlayingPlaybackState()
    }

    /// Skips forward by the specified number of seconds
    func skipForward(_ seconds: Double = 10) {
        let newTime = min(currentTime + seconds, duration)
        seek(to: newTime)
    }

    /// Skips backward by the specified number of seconds
    func skipBackward(_ seconds: Double = 10) {
        let newTime = max(currentTime - seconds, 0)
        seek(to: newTime)
    }

    /// Stops playback and resets all state.
    ///
    /// Called when changing mysteries or leaving the prayer screen.
    /// `preservingNowPlaying` keeps the Lock Screen player alive across
    /// an in-flow change of track (the next load republishes over it);
    /// leaving a flow entirely clears it.
    func reset(preservingNowPlaying: Bool = false) {
        // Invalidate any in-flight load so its continuation can't mutate
        // the state this reset establishes.
        loadGeneration &+= 1

        pause()
        // An in-flow track change preserves the sleep timer along with the
        // Lock Screen player: "stop in fifteen minutes" means fifteen
        // minutes, not fifteen minutes or the end of this file, whichever
        // comes first. Leaving the flow entirely clears it.
        if !preservingNowPlaying {
            sleepTask?.cancel()
            sleepTask = nil
            sleepTimer = nil
            sleepRemaining = nil
            isMuted = false
        }
        player?.volume = 1
        removeTimeObserver()
        removeEndOfPlaybackObserver()
        removeTransportObservations()
        // The player is kept for the next recording, emptied and still:
        // it must not begin the next item on its own
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil
        currentURL = nil
        itemOwnerSerial = nil
        currentTime = 0
        duration = 0
        isPlaying = false
        isLoading = false
        isBuffering = false
        errorMessage = nil
        rewindOnResume = false
        endedWhileLettingDown = false
        nowPlayingTimeline = nil
        if !preservingNowPlaying {
            publish(nil)
            nowPlayingAlbum = nil
            nowPlayingQueueIndex = nil
            nowPlayingQueueCount = nil
        }
    }

    // MARK: - Time Observer

    /// Updates `currentTime` every 0.5 seconds for the progress slider.
    private func setupTimeObserver() {
        // Never stack observers: an orphaned periodic observer on a
        // deallocated AVPlayer is a documented crash.
        removeTimeObserver()

        guard let player else { return }

        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: interval,
            queue: .main
        ) { [weak self] time in
            guard let self else { return }
            let seconds = CMTimeGetSeconds(time)
            if !seconds.isNaN && !seconds.isInfinite {
                self.currentTime = seconds
            }
        }
    }

    /// Reconciles `isPlaying` and the buffering flag with the player's real
    /// transport state, and re-publishes Now Playing whenever it changes.
    private func observeTransportState(for playerItem: AVPlayerItem) {
        timeControlObservation = player?.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            Task { @MainActor [weak self] in
                // The player is kept from one recording to the next: a
                // change told for the item before is not this one's
                guard let self, self.player === player, player.currentItem === playerItem else { return }

                // A scrub drives the transport on purpose; reconciling
                // against it would let the gesture rewrite play state.
                guard !self.isScrubbing else { return }

                switch player.timeControlStatus {
                case .playing:
                    // Still sounding under a gentle pause's fade: paused
                    // as far as anyone is told
                    guard !self.gentlePausePending else { break }
                    self.isBuffering = false
                    if !self.isPlaying { self.isPlaying = true }
                case .paused:
                    self.isBuffering = false
                    // The transport stops at a recording's end a moment
                    // before the end is told (`itemDidPlayToEnd`), which
                    // says so itself and moves the flow on. Taken as a
                    // pause here, the spoken Rosary read as stopped for an
                    // instant between two prayers: the play button
                    // flickered and the music beneath began to go down.
                    if let item = player.currentItem,
                       Self.reachedEnd(at: item.currentTime().seconds, of: item.duration.seconds) {
                        break
                    }
                    // A pause we did not ask for (interruption, route loss,
                    // media reset) must show as paused, not as a lying
                    // pause-icon over silence.
                    if self.isPlaying { self.isPlaying = false }
                case .waitingToPlayAtSpecifiedRate:
                    // Still trying — the transport stays "playing" but the
                    // UI says buffering rather than sitting mute, and the
                    // Lock Screen is told rate 0 so its scrubber stops
                    // crawling forward over silence.
                    self.isBuffering = true
                    self.publishStalledState()
                    return
                @unknown default:
                    break
                }
                self.updateNowPlayingPlaybackState()
            }
        }

        // A stall with an empty buffer on a weak signal would otherwise
        // leave the Rosary silent with no explanation and nothing retrying.
        stallObservation = playerItem.observe(\.isPlaybackBufferEmpty, options: [.new]) { [weak self] item, _ in
            Task { @MainActor [weak self] in
                guard let self, self.player?.currentItem === item else { return }
                if item.isPlaybackBufferEmpty && self.isPlaying {
                    self.isBuffering = true
                }
            }
        }
    }

    /// Freezes the Lock Screen scrubber while buffering: rate 0 at the true
    /// elapsed time, so it stops advancing over audio that isn't arriving.
    private func publishStalledState() {
        guard var info = nowPlayingInfo else { return }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = publishedTimeline.elapsed
        info[MPNowPlayingInfoPropertyPlaybackRate] = 0.0
        publish(info)
    }

    private func removeTransportObservations() {
        timeControlObservation?.invalidate()
        timeControlObservation = nil
        stallObservation?.invalidate()
        stallObservation = nil
    }

    /// Must be called before releasing the player, otherwise
    /// the observer continues trying to update.
    private func removeTimeObserver() {
        if let observer = timeObserver, let player {
            player.removeTimeObserver(observer)
        }
        timeObserver = nil
        removeMomentObserver()
    }

    /// Brings `currentTime` up to date the moment the recording reaches
    /// each of `moments` (seconds into it), for words lit with a voice:
    /// the clock above ticks twice a second, and read from it alone a line
    /// lit up to half a second after the voice had begun it. For the
    /// recording now in the player only; the next load ends it.
    func keepTime(at moments: [Double]) {
        removeMomentObserver()
        let times = moments.filter { $0.isFinite && $0 > 0 }
            .map { NSValue(time: CMTime(seconds: $0, preferredTimescale: 600)) }
        guard let player, !times.isEmpty else { return }
        momentObserver = player.addBoundaryTimeObserver(forTimes: times, queue: .main) { [weak self, weak player] in
            guard let self, let player, self.player === player, !self.isScrubbing else { return }
            let seconds = CMTimeGetSeconds(player.currentTime())
            if !seconds.isNaN && !seconds.isInfinite {
                self.currentTime = seconds
            }
        }
    }

    private func removeMomentObserver() {
        if let observer = momentObserver, let player {
            player.removeTimeObserver(observer)
        }
        momentObserver = nil
    }

    // MARK: - Notifications

    /// When audio reaches the end, reset to the beginning and stop.
    private func setupNotifications(for item: AVPlayerItem) {
        removeEndOfPlaybackObserver()
        endOfPlaybackObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            self?.itemDidPlayToEnd()
        }

        // A stream that dies part-way — a weak signal under a streamed
        // meditation — never reaches its end, so without this the
        // transport sat on a failed item and a spoken Rosary waiting for
        // the end waited for good. Said as a failure, the item let go so
        // the same link loads afresh next time, and the owner told.
        failedPlaybackObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            self?.itemDidFail()
        }
    }

    /// The item in the player played to its end.
    func itemDidPlayToEnd() {
        if gentlePausePending {
            // Reached inside a pause's fade: stopped where it is, and its
            // end held for the next play rather than moving the flow on
            // under a paused transport
            gentlePausePending = false
            volumeRamp?.cancel()
            volumeRamp = nil
            player?.pause()
            player?.volume = 1
            endedWhileLettingDown = true
            return
        }
        endedWhileLettingDown = false
        isPlaying = false
        isBuffering = false
        currentTime = 0
        player?.seek(to: .zero)
        // A recording heard to its end is no longer wanted sounding:
        // an interruption from here on has nothing to give back. A
        // flow that plays on asks again with its next play().
        userIntendsPlayback = false
        rewindOnResume = false
        updateNowPlayingPlaybackState()
        // Told to whoever loaded the item: its claim, while it still holds
        // the player, and nobody once it does not. Told to the arrows'
        // holder instead, a chant's end once reached a flow that had
        // taken the arrows without loading anything.
        if let owner = itemOwnerSerial {
            if let holder, holder.serial == owner { holder.onFinish?() }
            return
        }
        // A flow without a claim: only the one that currently owns track
        // navigation is told. Ungated, a handler left behind by a flow the
        // user walked out of stays installed on the singleton, and the
        // next flow's track ending calls it: a recording begun on the shelf
        // an hour ago would start playing over a Rosary.
        guard trackNavigationOwner != nil else { return }
        onTrackFinished?()
    }

    /// The item in the player stopped part-way and cannot go on.
    func itemDidFail() {
        isPlaying = false
        isBuffering = false
        userIntendsPlayback = false
        currentURL = nil
        errorMessage = String(
            localized: "Audio stopped — check your connection",
            comment: "Player error when a recording stopped part-way, most likely for want of a connection"
        )
        updateNowPlayingPlaybackState()
        if let owner = itemOwnerSerial {
            itemOwnerSerial = nil
            if let holder, holder.serial == owner { holder.onFail?() }
            return
        }
        guard trackNavigationOwner != nil else { return }
        onTrackFailed?()
    }

    private func removeEndOfPlaybackObserver() {
        if let observer = endOfPlaybackObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        endOfPlaybackObserver = nil
        if let observer = failedPlaybackObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        failedPlaybackObserver = nil
    }
}
