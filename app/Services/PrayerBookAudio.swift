//
//  PrayerBookAudio.swift
//  Lumen Viae
//
//  The Prayer Book said aloud: each prayer recorded by the server in
//  every narration voice (LumenViae.Rosary.PrayerAudio's `book` kind,
//  recorded with ElevenLabs), fetched and kept on the device by the same
//  pack as the spoken Rosary. A prayer the Rosary also says — the Our
//  Father, the Memorare — is the Rosary's recording, made once.
//
//  `PrayAlongVoice` is one pray-along screen's hold on the shared
//  player: it asks the pack for the recordings a run of prayers needs,
//  plays one prayer at a time, and hears when each ends, so the screen
//  can turn to the next. It owns the Lock Screen's arrows while it
//  plays, and gives them back when the screen goes.
//

import Foundation
import AVFoundation

@MainActor
@Observable
final class PrayAlongVoice {

    enum State: Equatable {
        /// Nothing asked for yet
        case idle
        /// Fetching the recordings: done of total
        case preparing(Int, Int)
        /// At least one prayer can be said aloud
        case ready
        /// None can: offline and never downloaded, or not recorded yet
        case unavailable(String)
    }

    private(set) var state: State = .idle

    /// Prayer id → the recording on disk
    private(set) var files: [String: URL] = [:]

    /// Whether the voice is sounding right now
    var isPlaying: Bool { AudioService.shared.isPlaying && ownsPlayer }

    /// The prayer whose recording is loaded
    private(set) var currentPrayerID: String?

    /// Heard when the loaded prayer's recording plays to its end
    var onFinish: (() -> Void)?
    /// The Lock Screen's and headphones' arrows
    var onNext: (() -> Void)?
    var onPrevious: (() -> Void)?
    /// Play and pause from the Lock Screen and the headphones, and
    /// headphones pulled out: the screen's own, so a pause taken in the
    /// breath between two prayers holds the next one back
    var onTransport: ((AudioService.TransportRequest) -> Void)?

    private let owner = UUID()
    private var loadedGeneration: Int?

    /// The Rosary's prayers are served as `prayers`, recorded once for
    /// the Rosary and the book alike
    private static let rosaryPrayerIDs = Set(RosaryPrayers.all.map(\.id))

    /// The book's name on the Lock Screen: its album line, and the second
    /// line for a prayer said alone
    static let bookName = String(
        localized: "Prayers",
        comment: "Lock Screen, a prayer from the Prayers tab read aloud: the book's name as the album line"
    )

    static func clipID(for prayerID: String) -> RosaryAudioPack.ClipID {
        rosaryPrayerIDs.contains(prayerID) ? .prayer(prayerID) : .book(prayerID)
    }

    // MARK: - Preparing

    /// Fetches (or finds on disk) the recordings of `prayers` in the
    /// chosen narration voice.
    func prepare(_ prayers: [BookPrayer]) async {
        guard !prayers.isEmpty else { return }
        state = .preparing(0, 0)
        let clips = Set(prayers.map { Self.clipID(for: $0.id) })
        do {
            let result = try await RosaryAudioPack.shared.prepare(
                voice: NarrationVoiceCatalog.shared.chosenSlug,
                clips: clips
            ) { [weak self] done, total in
                Task { @MainActor in
                    guard let self, case .preparing = self.state else { return }
                    self.state = .preparing(done, total)
                }
            }
            var found: [String: URL] = [:]
            for prayer in prayers {
                if let url = result.files[Self.clipID(for: prayer.id)] { found[prayer.id] = url }
            }

            // A prayer not yet recorded in the chosen voice is said in the
            // default voice, as a meditation is, rather than in silence
            let missing = prayers.filter { found[$0.id] == nil }
            let fallback = NarrationVoiceCatalog.shared.defaultVoice.slug
            if !missing.isEmpty, result.voice != fallback,
               let second = try? await RosaryAudioPack.shared.prepare(
                   voice: fallback,
                   clips: Set(missing.map { Self.clipID(for: $0.id) })
               ) {
                for prayer in missing {
                    if let url = second.files[Self.clipID(for: prayer.id)] { found[prayer.id] = url }
                }
            }

            files = found
            if found.isEmpty {
                state = .unavailable(result.offline
                    ? SpokenRosaryPlayer.Failure.offline.message
                    : String(
                        localized: "These prayers aren't recorded in this voice yet.",
                        comment: "Pray-along screen, read aloud: the note when the chosen voice has no recordings of these prayers"
                    ))
            } else {
                state = .ready
            }
        } catch {
            files = [:]
            state = .unavailable(SpokenRosaryPlayer.Failure.offline.message)
        }
    }

    func hasRecording(_ prayerID: String) -> Bool {
        files[prayerID] != nil
    }

    // MARK: - Playing

    /// Loads and plays one prayer's recording. False when it has none or
    /// it would not load — the screen then stays on the page, silent.
    /// `startsWhenLoaded` is asked once the recording is in: a pause taken
    /// while it loaded leaves it loaded and still.
    @discardableResult
    func play(
        _ prayer: BookPrayer,
        in title: String,
        index: Int,
        of count: Int,
        painting: String? = nil,
        startsWhenLoaded: () -> Bool = { true }
    ) async -> Bool {
        guard let url = files[prayer.id] else { return false }
        let audio = AudioService.shared

        audio.setTrackNavigation(
            owner: owner,
            canGoNext: index < count - 1,
            canGoPrevious: index > 0,
            onNext: { [weak self] in self?.onNext?() },
            onPrevious: { [weak self] in self?.onPrevious?() },
            onFinish: { [weak self] in self?.onFinish?() },
            onTransport: { [weak self] request in self?.onTransport?(request) }
        )

        currentPrayerID = prayer.id
        let ready = await audio.loadAudio(
            from: url.absoluteString,
            title: prayer.title,
            // The order it is said in, or the book's name for a prayer
            // said alone, whose title is already the line above
            subtitle: title == prayer.title ? Self.bookName : title,
            artworkAssetName: painting,
            album: Self.bookName,
            queueIndex: index,
            queueCount: count,
            claimNowPlaying: true
        )
        guard ready, currentPrayerID == prayer.id else { return false }
        loadedGeneration = audio.loadGeneration
        if startsWhenLoaded() { audio.play() }
        return true
    }

    /// Whether the shared player still holds this screen's recording —
    /// a Rosary or a chant that claims it silences the readouts here
    var ownsPlayer: Bool {
        guard let loadedGeneration else { return false }
        return AudioService.shared.loadGeneration == loadedGeneration
            && AudioService.shared.isTrackNavigationOwner(owner)
    }

    /// How far through the loaded prayer the voice is, 0…1
    var progress: Double {
        guard ownsPlayer else { return 0 }
        let audio = AudioService.shared
        guard audio.duration > 0 else { return 0 }
        return min(max(audio.currentTime / audio.duration, 0), 1)
    }

    /// Where the loaded prayer's recording stands and how long it is, in
    /// seconds: what a page that follows the voice sets its clock by
    var elapsed: Double { ownsPlayer ? AudioService.shared.currentTime : 0 }

    var length: Double { ownsPlayer ? AudioService.shared.duration : 0 }

    func pause() {
        guard ownsPlayer else { return }
        AudioService.shared.pauseGently()
    }

    func resume() {
        guard ownsPlayer else { return }
        AudioService.shared.play()
    }

    /// Lets the player go: stopped, the arrows handed back, and the Lock
    /// Screen cleared — paused, the prayer stood there after the page
    /// had closed. A prayer still loading is called off too: the arrows
    /// are this screen's from before the load begins, and the load would
    /// otherwise leave its prayer on the Lock Screen with no page behind it
    func stop() {
        let audio = AudioService.shared
        if ownsPlayer || audio.isTrackNavigationOwner(owner) {
            audio.reset()
            audio.deactivateSession()
        }
        audio.clearTrackNavigation(owner: owner)
        loadedGeneration = nil
        currentPrayerID = nil
    }
}

// MARK: - The Angelus Bell

/// The church bell, struck when the Angelus is prayed: once as it
/// begins, the way a parish bell calls the Angelus, and again at its
/// end. A short sound laid over whatever else is playing, never taking
/// the player.
@MainActor
final class AngelusBellSound {

    static let shared = AngelusBellSound()

    private var player: AVAudioPlayer?

    func ring() {
        guard let url = Bundle.main.url(forResource: "church_bell", withExtension: "caf") else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = SilentTesting.isOn ? 0 : 0.55
            player.prepareToPlay()
            player.play()
            self.player = player
        } catch {
            self.player = nil
        }
    }

    func silence() {
        player?.setVolume(0, fadeDuration: 0.6)
    }
}
