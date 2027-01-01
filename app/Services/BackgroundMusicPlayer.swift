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

import AVFoundation
import Foundation

@MainActor
final class BackgroundMusicPlayer {

    static let shared = BackgroundMusicPlayer()

    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var loaded: BackgroundMusic = .none
    private var fade: Task<Void, Never>?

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

    /// Whether the sound goes to an AirPlay speaker now. An AirPlay
    /// speaker plays one of the app's players at a time, not both: with
    /// the music sounding, the prayers were not heard until a pause and a
    /// play handed the speaker to them (Abraham, 1 Jan 2027, build 284).
    /// So the music is not played on AirPlay at all, and the prayers
    /// always are; it comes back on the phone or headphones.
    private let onAirPlay: () -> Bool

    init(onAirPlay: @escaping () -> Bool = BackgroundMusicPlayer.routeIsAirPlay) {
        self.onAirPlay = onAirPlay
        // The media server reset takes every player with it: the next
        // prayer begins the music again on a new one
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.discardPlayer() }
        }
        // AirPlay chosen or left partway: the music gives way, or comes
        // back where the Rosary wants it
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.routeChanged() }
        }
    }

    /// Whether the app's sound goes to an AirPlay speaker
    nonisolated static func routeIsAirPlay() -> Bool {
        AVAudioSession.sharedInstance().currentRoute.outputs.contains { $0.portType == .airPlay }
    }

    /// Whether music is playing or loaded to play, for the tests
    var isSounding: Bool { player?.rate ?? 0 > 0 }

    /// The route changed: onto AirPlay the music stops at once, so the
    /// speaker is the prayers'; off it, music the Rosary still wants
    /// comes back with the next prayer, or now if one is being said
    func routeChanged() {
        if onAirPlay() {
            if loaded != .none { halt() }
        } else if owner != nil, let cue, cue.audible, loaded == .none {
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
        // On AirPlay the speaker is the prayers': the cue is kept for
        // when the sound comes back to the phone, and nothing is played
        if cue.audible, onAirPlay() {
            if loaded != .none { halt() }
            return
        }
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
            guard let player else { return }
            if player.rate == 0 {
                activateSession()
                player.play()
            }
            // Coming up from a pause at the pace the voice comes back at;
            // still in the stillness, at the slow rise's own pace
            fadeTo(cue.volume, over: player.volume == 0 ? cue.rise : BackgroundMusic.fadeQuick)
        } else if cue.finished {
            fadeTo(0, over: BackgroundMusic.fadeOut) { [weak self] in self?.halt() }
        } else {
            fadeTo(0, over: BackgroundMusic.fadeQuick) { [weak self] in self?.player?.pause() }
        }
    }

    /// The Rosary is sounding a new prayer: music that should be heard and
    /// is not, because the system stopped it under the Rosary (a call in
    /// the breath between two prayers, the session taken and given back),
    /// starts again. Nothing for a Rosary that is not the music's.
    func keepGoing(for owner: AnyHashable) {
        guard self.owner == owner, let cue, cue.audible, fade == nil, !onAirPlay() else { return }
        guard let player, loaded == cue.track, player.currentItem != nil else {
            // A loop that cannot be played is not begun again on every prayer
            if looper?.status == .failed { return }
            start(cue.track, volume: cue.volume, over: BackgroundMusic.fadeRise)
            return
        }
        guard player.rate == 0 else { return }
        activateSession()
        player.play()
        if player.volume < cue.volume { fadeTo(cue.volume, over: BackgroundMusic.fadeRise) }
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

    /// Stops and unloads the music, whoever follows it
    private func halt() {
        fade?.cancel()
        fade = nil
        player?.pause()
        looper?.disableLooping()
        looper = nil
        player?.removeAllItems()
        loaded = .none
    }

    private func discardPlayer() {
        fade?.cancel()
        fade = nil
        looper = nil
        player = nil
        loaded = .none
    }

    private func start(_ track: BackgroundMusic, volume: Float, over seconds: TimeInterval) {
        guard let name = track.resource,
              let url = Bundle.main.url(forResource: name, withExtension: "m4a")
        else { return }
        halt()
        let queue = player ?? AVQueuePlayer()
        // Never a Now Playing entry of its own: the Rosary's is the one shown
        queue.allowsExternalPlayback = false
        player = queue
        looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: url))
        queue.volume = 0
        #if DEBUG
            // Silent testing (`-LVMuteAudio YES`) hears no music either
            if SilentTesting.isOn { queue.isMuted = true }
        #endif
        activateSession()
        queue.play()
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
        guard let player else {
            then?()
            return
        }
        let from = player.volume
        let steps = max(1, Int(seconds / 0.05))
        fade = Task { @MainActor [weak self] in
            for step in 1 ... steps {
                try? await Task.sleep(for: .milliseconds(50))
                if Task.isCancelled { return }
                player.volume = from + (target - from) * Float(step) / Float(steps)
            }
            self?.fade = nil
            then?()
        }
    }
}
