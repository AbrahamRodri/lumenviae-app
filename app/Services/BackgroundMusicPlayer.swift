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
//  none (and every test) never builds a player.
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

    /// Brings the music to what `cue` asks, fading rather than cutting
    func follow(_ cue: BackgroundMusic.Cue) {
        if cue.audible, loaded != cue.track {
            if loaded == .none {
                start(cue.track, volume: cue.volume)
            } else {
                fadeTo(0, over: BackgroundMusic.fadeQuick) { [weak self] in
                    self?.start(cue.track, volume: cue.volume)
                }
            }
        } else if cue.audible {
            guard let player else { return }
            if player.rate == 0 { player.play() }
            fadeTo(cue.volume, over: BackgroundMusic.fadeQuick)
        } else if cue.finished {
            fadeTo(0, over: BackgroundMusic.fadeOut) { [weak self] in self?.stop() }
        } else {
            fadeTo(0, over: BackgroundMusic.fadeQuick) { [weak self] in self?.player?.pause() }
        }
    }

    /// The Rosary has closed: no music outlives it
    func stop() {
        fade?.cancel()
        fade = nil
        player?.pause()
        looper?.disableLooping()
        looper = nil
        player?.removeAllItems()
        loaded = .none
    }

    private func start(_ track: BackgroundMusic, volume: Float) {
        guard let name = track.resource,
              let url = Bundle.main.url(forResource: name, withExtension: "m4a")
        else { return }
        stop()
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
        queue.play()
        loaded = track
        fadeTo(volume, over: BackgroundMusic.fadeIn)
    }

    /// Eases the volume to `target` over `seconds` in small steps, then
    /// runs `then`
    private func fadeTo(_ target: Float, over seconds: TimeInterval, then: (@MainActor () -> Void)? = nil) {
        fade?.cancel()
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
