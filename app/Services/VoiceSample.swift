//
//  VoiceSample.swift
//  Lumen Viae
//
//  A voice heard before it is chosen: the introduction's Choose a Voice
//  slide plays the Hail Mary from the recordings the Rosary is already
//  said in (`GET /api/rosary/audio`), so nothing new is recorded and
//  nothing more is asked of the server than a Rosary asks.
//
//  One sample at a time; a second tap on the voice playing stops it. With
//  no signal the tap chooses the voice and nothing is heard.
//

import AVFoundation
import Foundation

@Observable
final class VoiceSample {

    /// The prayer every voice is heard saying, by the manifest's own id
    static let prayerID = "hail_mary"

    /// The voice being heard, by its slug
    private(set) var playing: String?

    /// The voice whose recording is being found
    private(set) var loading: String?

    @ObservationIgnored private var player: AVPlayer?
    @ObservationIgnored private var endObserver: NSObjectProtocol?
    @ObservationIgnored private var search: Task<Void, Never>?

    /// The links found this session, by voice. They live about a day,
    /// far longer than an introduction.
    @ObservationIgnored private var links: [String: URL] = [:]

    /// Plays the voice's sample, or stops it if it is the one playing
    func toggle(_ slug: String) {
        if playing == slug || loading == slug {
            stop()
            return
        }
        stop()
        loading = slug
        search = Task { [weak self] in
            let url = await self?.link(for: slug)
            guard let self, !Task.isCancelled, self.loading == slug else { return }
            self.loading = nil
            if let url { self.play(url, slug: slug) }
        }
    }

    func stop() {
        search?.cancel()
        search = nil
        loading = nil
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
        guard player != nil else { return }
        player?.pause()
        player = nil
        playing = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func link(for slug: String) async -> URL? {
        if let known = links[slug] { return known }
        guard let manifest = try? await APIService.shared.fetchRosaryAudio(voice: slug),
              let clip = manifest.prayers?[Self.prayerID],
              let url = URL(string: clip.audioUrl) else { return nil }
        links[slug] = url
        return url
    }

    private func play(_ url: URL, slug: String) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio)
        try? session.setActive(true)

        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        // To an AirPlay speaker through the app's own audio, as the Rosary's voice goes
        player.allowsExternalPlayback = false
        // Testing is silent (`SilentTesting`)
        if SilentTesting.isOn { player.volume = 0 }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.stop() }
        }
        self.player = player
        playing = slug
        player.play()
    }
}
