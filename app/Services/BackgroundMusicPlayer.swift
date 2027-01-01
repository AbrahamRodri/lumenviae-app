//
//  BackgroundMusicPlayer.swift
//  Lumen Viae
//
//  The music beneath the Rosary said aloud (`BackgroundMusic`): its own
//  quiet AVQueuePlayer beside AudioService's, looping a file the app
//  carries through AVPlayerLooper, so the seam has no gap. It has no Now
//  Playing entry and no remote commands, so the Lock Screen, the
//  headphones and a call still answer to the Rosary's player alone, and it
//  shares the app's `.playback` session. `SpokenRosaryPlayer` watches its
//  own state and tells this one what to do through `follow(_:)`.
//
//  One for the app: made the first time music is wanted, so a Rosary with
//  none (and every test) never builds a player. It follows one Rosary at a
//  time (`owner`), so a page closing late never silences the next one's.
//
//  On an AirPlay speaker it does what `AirPlayMix` says: nothing, the same
//  player with the phone mixing it in (AudioService makes the session a
//  mixing one), or an AVAudioPlayer of its own in place of the looping
//  queue player. A speaker played one of the app's players at a time.
//

import AVFoundation
import Foundation

@MainActor
final class BackgroundMusicPlayer {

    static let shared = BackgroundMusicPlayer()

    /// The looping player, on the phone, headphones and the car
    private var queue: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    /// The player of another kind the music goes to on AirPlay with
    /// `AirPlayMix.musicOwnPlayer`, looping the same file
    private var own: AVAudioPlayer?
    /// The loaded music is on `own`, not `queue`
    private var usesOwn = false

    private var loaded: BackgroundMusic = .none
    private var fade: Task<Void, Never>?

    /// The music was put down for the route (no music on AirPlay, or the
    /// other kind of player wanted), so a route change may bring it back.
    /// Music put down for any other reason waits for the next prayer.
    private var parkedByRoute = false

    /// The Rosary the music is following: the one that last told it what
    /// to do. A Rosary put down after another has taken the music up (a
    /// page closing late, behind the one opened over it) must not stop it.
    private var owner: AnyHashable?

    /// What the music was last told to do, so a player the system stopped
    /// under it (a call, Siri, the media server reset) is brought back
    private var cue: BackgroundMusic.Cue?

    /// Whether music is loaded, playing or paused: a new Rosary taking it
    /// over from the one before (a voice changed) must tell it what to do
    /// even before it has music of its own to sound
    var isLoaded: Bool { loaded != .none }

    /// Whether the loaded music is on the player of its own (for the tests)
    var isOnOwnPlayer: Bool { loaded != .none && usesOwn }

    /// Whether the sound goes to an AirPlay speaker now, and what is done
    /// there (`AirPlayMix`); given by the tests
    private let onAirPlay: () -> Bool
    private let mix: () -> AirPlayMix

    init(
        onAirPlay: @escaping () -> Bool = AirPlayMix.routeIsAirPlay,
        mix: @escaping () -> AirPlayMix = { AirPlayMix.chosen }
    ) {
        self.onAirPlay = onAirPlay
        self.mix = mix
        // The media server reset takes every player with it: the next
        // prayer begins the music again on a new one
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.discardPlayer() }
        }
        // AirPlay chosen or left partway, or another way chosen for it:
        // the music goes where the route wants it, or gives way
        for name in [AVAudioSession.routeChangeNotification, AirPlayMix.changed] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.routeChanged() }
            }
        }
    }

    /// On AirPlay with no music there
    private var silentHere: Bool { onAirPlay() && mix() == .musicOff }

    /// On AirPlay with the music on a player of its own
    private var wantsOwn: Bool { onAirPlay() && mix() == .musicOwnPlayer }

    /// The route changed, or the way AirPlay is shared: music on the
    /// wrong kind of player for it is put down, and music the Rosary
    /// still wants is begun again on the right one
    func routeChanged() {
        if silentHere {
            park()
            return
        }
        if loaded != .none, usesOwn != wantsOwn { park() }
        if parkedByRoute, owner != nil, let cue, cue.audible, loaded == .none {
            start(cue.track, volume: cue.volume, over: BackgroundMusic.fadeRise)
        }
    }

    /// Brings the music to what `cue` asks, fading rather than cutting
    func follow(_ cue: BackgroundMusic.Cue, for owner: AnyHashable) {
        // A Rosary that is not the music's may take it only to sound it (a
        // new page opened over one not yet closed): its going quiet, from
        // under a newer Rosary, is not the music's to follow
        if let current = self.owner, current != owner, !cue.audible { return }
        self.owner = owner
        self.cue = cue
        // On AirPlay with no music there: the cue is kept for when the
        // sound comes back to the phone, and nothing is played
        if cue.audible, silentHere {
            park()
            return
        }
        if cue.audible, loaded != .none, usesOwn != wantsOwn { park() }
        if cue.audible, loaded != cue.track {
            if loaded == .none {
                start(cue.track, volume: cue.volume, over: cue.rise)
            } else {
                fadeTo(0, over: BackgroundMusic.fadeQuick) { [weak self] in
                    guard let self, let now = self.cue, now.audible else { return }
                    self.start(now.track, volume: now.volume, over: now.rise)
                }
            }
        } else if cue.audible {
            guard hasSound else { return }
            if !isRunning { resume() }
            // Coming up from a pause at the pace the voice comes back at;
            // still in the stillness, at the slow rise's own pace
            fadeTo(cue.volume, over: volume == 0 ? cue.rise : BackgroundMusic.fadeQuick)
        } else if cue.finished {
            fadeTo(0, over: BackgroundMusic.fadeOut) { [weak self] in self?.halt() }
        } else {
            fadeTo(0, over: BackgroundMusic.fadeQuick) { [weak self] in self?.pauseSound() }
        }
    }

    /// The Rosary is sounding a new prayer: music that should be heard and
    /// is not, because the system stopped it under the Rosary (a call in
    /// the breath between two prayers, the session taken and given back),
    /// starts again. Nothing for a Rosary that is not the music's.
    func keepGoing(for owner: AnyHashable) {
        guard self.owner == owner, let cue, cue.audible, fade == nil, !silentHere else { return }
        guard loaded == cue.track, usesOwn == wantsOwn, hasItem else {
            // A loop that cannot be played is not begun again on every prayer
            if !wantsOwn, looper?.status == .failed { return }
            start(cue.track, volume: cue.volume, over: BackgroundMusic.fadeRise)
            return
        }
        guard !isRunning else { return }
        resume()
        if volume < cue.volume { fadeTo(cue.volume, over: BackgroundMusic.fadeRise) }
    }

    /// The Rosary has closed: no music outlives it. Nothing when another
    /// Rosary has taken the music since.
    func stop(for owner: AnyHashable) {
        guard self.owner == owner else { return }
        self.owner = nil
        halt()
    }

    /// The Rosary is being begun again in another voice: the music plays
    /// on, for the new one to take up with its first cue
    func release(for owner: AnyHashable) {
        guard self.owner == owner else { return }
        self.owner = nil
    }

    // MARK: - The player the music is on

    private var hasSound: Bool { usesOwn ? own != nil : queue != nil }

    private var hasItem: Bool { usesOwn ? own != nil : queue?.currentItem != nil }

    private var isRunning: Bool { usesOwn ? own?.isPlaying == true : (queue?.rate ?? 0) > 0 }

    private var volume: Float {
        get { usesOwn ? own?.volume ?? 0 : queue?.volume ?? 0 }
        set {
            if usesOwn { own?.volume = newValue } else { queue?.volume = newValue }
        }
    }

    private func resume() {
        activateSession()
        if usesOwn { own?.play() } else { queue?.play() }
    }

    private func pauseSound() {
        own?.pause()
        queue?.pause()
    }

    /// Puts the music down for the route, to be brought back by it. Kept
    /// as put down by the route even when nothing was loaded yet (a Rosary
    /// begun on AirPlay with no music there).
    private func park() {
        if loaded != .none { halt() }
        parkedByRoute = true
    }

    /// Stops and unloads the music, whoever follows it
    private func halt() {
        parkedByRoute = false
        fade?.cancel()
        fade = nil
        queue?.pause()
        looper?.disableLooping()
        looper = nil
        queue?.removeAllItems()
        own?.stop()
        own = nil
        usesOwn = false
        loaded = .none
    }

    private func discardPlayer() {
        parkedByRoute = false
        fade?.cancel()
        fade = nil
        looper = nil
        queue = nil
        own?.stop()
        own = nil
        usesOwn = false
        loaded = .none
    }

    private func start(_ track: BackgroundMusic, volume: Float, over seconds: TimeInterval) {
        guard let name = track.resource,
              let url = Bundle.main.url(forResource: name, withExtension: "m4a")
        else { return }
        halt()
        if wantsOwn {
            guard let sound = try? AVAudioPlayer(contentsOf: url) else { return }
            sound.numberOfLoops = -1
            sound.volume = 0
            own = sound
            usesOwn = true
            activateSession()
            sound.play()
        } else {
            let queue = self.queue ?? AVQueuePlayer()
            // Never a Now Playing entry of its own: the Rosary's is the one shown
            queue.allowsExternalPlayback = false
            self.queue = queue
            looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: url))
            queue.volume = 0
            #if DEBUG
                // Silent testing (`-LVMuteAudio YES`) hears no music either
                if SilentTesting.isOn { queue.isMuted = true }
            #endif
            activateSession()
            queue.play()
        }
        loaded = track
        fadeTo(volume, over: seconds)
    }

    /// The app's session, `.playback` as AudioService set it, made active
    /// before the music plays: the music can begin before the voice's
    /// first recording has asked for it (in the stillness)
    private func activateSession() {
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    /// Eases the volume to `target` over `seconds` in small steps, then
    /// runs `then`
    private func fadeTo(_ target: Float, over seconds: TimeInterval, then: (@MainActor () -> Void)? = nil) {
        fade?.cancel()
        fade = nil
        guard hasSound else {
            then?()
            return
        }
        #if DEBUG
            // Silent testing: the player of its own has no mute, so it
            // stays at no volume
            let target: Float = usesOwn && SilentTesting.isOn ? 0 : target
        #endif
        let from = volume
        let steps = max(1, Int(seconds / 0.05))
        fade = Task { @MainActor [weak self] in
            for step in 1 ... steps {
                try? await Task.sleep(for: .milliseconds(50))
                if Task.isCancelled { return }
                self?.volume = from + (target - from) * Float(step) / Float(steps)
            }
            self?.fade = nil
            then?()
        }
    }
}
