//
//  SpokenRosaryPlayerTests.swift
//  Lumen Viae Tests
//
//  The Rosary said aloud, walked through its player: the real
//  `SpokenRosaryPlayer` over a real script, a pack of its own kept in a
//  temporary folder (every recording a copy of a file the app ships, so
//  nothing is fetched) and an `AudioService` that keeps off the Lock
//  Screen. A recording's end is told by hand (`itemDidPlayToEnd`), as the
//  player's own observer tells it; the breaths between prayers are the
//  real ones.
//
//  What is walked: starting (from the first bead, from a kept place,
//  paused, with nothing recorded), pause and play at every kind of moment
//  (the stillness, mid-prayer, the breath, the next prayer on its way,
//  held words), Back and Next (playing, paused, many at once, across the
//  end), the rail and the pill, the Lock Screen's play, pause and arrows,
//  headphones pulled out, an interruption, the speaker, the speeds, a
//  missing recording, the last Amen, putting the Rosary down, and what
//  the music beneath is told at each.
//

import Foundation
import MediaPlayer
import Testing

@testable import app

@MainActor
@Suite(.serialized)
struct SpokenRosaryPlayerTests {

    // MARK: - The rig

    @MainActor
    private final class Host: SpokenRosaryHost {
        var moved: [[Int]] = []
        var reached: [SpokenStep] = []
        var meditation: String?
        /// A page's answer when another Rosary begins
        var givesWay: () -> Void = {}

        func spokenRosaryGivesWay() { givesWay() }
        func spokenRosaryMoved(mystery: Int, bead: Int) { moved.append([mystery, bead]) }
        func spokenMeditationURL(decade: Int) async -> String? { meditation }
        var spokenRosaryTitle: String { "The Audio Rosary" }
        func spokenMysteryName(decade: Int) -> String? { "Mystery \(decade + 1)" }
        func spokenArtwork(decade: Int) -> String? { nil }
        func spokenRosaryReached(_ step: SpokenStep) { reached.append(step) }
    }

    @MainActor
    private struct Rig {
        let player: SpokenRosaryPlayer
        let audio: AudioService
        let host: Host
        let pack: RosaryAudioPack
        let script: [SpokenSegment]
        let root: URL

        /// Another player over the same recordings, as a change of voice makes
        func again() -> SpokenRosaryPlayer {
            SpokenRosaryPlayer(script: script, host: host, audio: audio, pack: pack)
        }

        func end() {
            player.stop()
            audio.setSleepTimer(nil)
            try? FileManager.default.removeItem(at: root)
        }

        func index(where match: (SpokenSegment) -> Bool) -> Int {
            script.firstIndex(where: match) ?? -1
        }

        func step(at index: Int) -> SpokenStep {
            let segment = script[index]
            return SpokenStep(
                index: index, mystery: segment.mystery, bead: segment.bead,
                caption: segment.caption, kind: segment.kind.key)
        }

        /// A recording heard to its end: nothing sounding, and the flow
        /// told. The file here is longer than the test, so its player is
        /// stopped by hand, as the real one is at a recording's end
        func endRecording() {
            audio.pause()
            audio.itemDidPlayToEnd()
        }

        /// The prayer at the Rosary's place is the one sounding
        var speaking: Bool { !player.isFetching && player.isPlaying && audio.isPlaying }

        var title: String? { audio.nowPlayingInfo?[MPMediaItemPropertyTitle] as? String }
    }

    /// Every recording's lines, as the server times them: the first from
    /// the recording's start, the last to its end
    private static let lines = [
        TimedLine(text: "A line", start: 0, end: 1.2),
        TimedLine(text: "A second", start: 1.2, end: 2.3),
        TimedLine(text: "The last", start: 2.3, end: 5),
    ]

    private func litLine(_ rig: Rig) -> Int? {
        SimpleRosary.highlightedLine(timings: rig.player.currentTimings, at: rig.player.elapsed)
    }

    /// A recording the app ships, five seconds long
    private var recording: URL { Bundle.main.url(forResource: "chant_silence", withExtension: "m4a")! }

    /// A Rosary ready to be said, with every recording its script names on
    /// disk but `leavingOut`, or none at all
    private func makeRig(
        category: MysteryCategory = .joyful,
        style: SpokenRosaryScript.Style = .plain,
        novena: SpokenNovenaDay? = nil,
        leavingOut: Set<RosaryAudioPack.ClipID> = [],
        recorded: Bool = true,
        appRate: Double = 1.0
    ) async -> Rig {
        let mysteries = MysteryData.mysteries(for: category)
        let keys = mysteries.map { "\($0.category.lowercased())_\($0.order)" }
        let script = SpokenRosaryScript.build(
            category: category, mysteryKeys: keys, hailMarys: category == .sevenSorrows ? 7 : 10,
            style: style, novena: novena)

        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpokenRosaryPlayerTests-\(UUID().uuidString)", isDirectory: true)
        let pack = RosaryAudioPack(apiService: .shared, root: root)
        let voice = NarrationVoiceCatalog.shared.chosenSlug

        func clip(_ file: String) -> RosaryAudioClip {
            // A link that fails at once: a recording not on disk cannot be had
            RosaryAudioClip(
                file: file, audioUrl: "file:///nowhere/\(file)", text: nil, reference: nil,
                lines: Self.lines)
        }
        var prayers: [String: RosaryAudioClip] = [:]
        var announcements: [String: RosaryAudioClip] = [:]
        var verses: [String: [RosaryAudioClip]] = [:]
        let clips = SpokenRosaryScript.clips(in: script)
        for id in clips {
            switch id {
            case .prayer(let prayer): prayers[prayer] = clip("\(prayer).m4a")
            case .announcement(let key): announcements[key] = clip("\(key).m4a")
            case .verse(let key, _): verses[key] = (1...10).map { clip("\(key)_\($0).m4a") }
            case .book, .reading: break
            }
        }
        let manifest = RosaryAudioManifest(
            voice: voice,
            version: "1",
            expiresAt: ISO8601DateFormatter().string(from: Date().addingTimeInterval(24 * 60 * 60)),
            prayers: prayers,
            announcements: announcements,
            verses: verses.isEmpty ? nil : verses
        )
        await pack.save(manifest)

        if recorded {
            let files = FileManager.default
            for id in clips where !leavingOut.contains(id) {
                let name: String
                switch id {
                case .prayer(let prayer): name = "\(prayer).m4a"
                case .announcement(let key): name = "\(key).m4a"
                case .verse(let key, let number): name = "\(key)_\(number).m4a"
                case .book, .reading: continue
                }
                let folder = root.appendingPathComponent(voice).appendingPathComponent(id.kind)
                try? files.createDirectory(at: folder, withIntermediateDirectories: true)
                try? files.copyItem(at: recording, to: folder.appendingPathComponent(name))
            }
        }

        let defaults = UserDefaults(suiteName: "SpokenRosaryPlayerTests.\(UUID().uuidString)")!
        defaults.set(appRate, forKey: "userSettings.narrationRate")
        let audio = AudioService(integratesWithSystem: false, defaults: defaults)
        let host = Host()
        let player = SpokenRosaryPlayer(script: script, host: host, audio: audio, pack: pack)
        return Rig(player: player, audio: audio, host: host, pack: pack, script: script, root: root)
    }

    /// Waits on the main actor, a little at a time, until `done` holds.
    /// False when it never did, for the test to say so.
    private func until(seconds: Double = 3, _ done: () -> Bool) async -> Bool {
        for _ in 0..<Int(seconds / 0.02) where !done() {
            try? await Task.sleep(for: .milliseconds(20))
        }
        return done()
    }

    private func wait(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    /// A meditation's own narration, as a file of its own
    private func meditationFile(in rig: Rig) -> String {
        let url = rig.root.appendingPathComponent("meditation.m4a")
        try? FileManager.default.createDirectory(at: rig.root, withIntermediateDirectories: true)
        try? FileManager.default.copyItem(at: recording, to: url)
        return url.absoluteString
    }

    // MARK: - Prayed Together

    /// A place of the host's, as it is at this moment
    private func hostPlace(_ rig: Rig, _ index: Int, at: Double = 0, playing: Bool = true, finished: Bool = false) -> [String: Any] {
        let step = rig.step(at: index)
        return TogetherMessage.encode(TogetherPlace(
            step: index, mystery: step.mystery, bead: step.bead, kind: step.kind ?? "", at: at,
            playing: playing, finished: finished, asOf: TogetherClock.phone))!
    }

    @Test func aGuestPraysWhereTheHostIsAndNowhereElse() async {
        let rig = await makeRig()
        let session = TogetherSession.still(.guest)
        defer {
            session.leave()
            rig.end()
        }
        rig.player.voice = session.rosary?.voice
        rig.player.pray(with: session)
        await rig.player.start(mystery: 0, bead: 0)

        // Nothing until the host begins
        #expect(rig.player.phase == .running && !rig.player.isPlaying)
        session.pretend(.message("place", hostPlace(rig, 0, playing: false)))
        #expect(!rig.player.isPlaying)

        session.pretend(.message("place", hostPlace(rig, 2, at: 2)))
        #expect(await until { rig.speaking })
        #expect(rig.player.index == 2)
        // Come in where the host is in it, not at its start
        #expect(rig.audio.currentTime >= 1.9)

        // This phone's own hands move nothing
        rig.player.stepPrayer(forward: true)
        rig.player.move(toMystery: 2, bead: 3)
        #expect(rig.player.index == 2)

        session.pretend(.message("place", hostPlace(rig, 2, at: 3, playing: false)))
        #expect(!rig.player.isPlaying && !rig.audio.isPlaying)

        // Moved while paused, then played
        session.pretend(.message("place", hostPlace(rig, 7, playing: false)))
        #expect(rig.player.index == 7 && !rig.player.isPlaying)
        session.pretend(.message("place", hostPlace(rig, 7)))
        #expect(await until { rig.speaking })
        #expect(rig.player.index == 7)
    }

    @Test func aGuestPausedHereComesBackInWithTheHost() async {
        let rig = await makeRig()
        let session = TogetherSession.still(.guest)
        defer {
            session.leave()
            rig.end()
        }
        rig.player.pray(with: session)
        session.pretend(.message("place", hostPlace(rig, 1)))
        await rig.player.start(mystery: 0, bead: 0)
        #expect(await until { rig.speaking })

        rig.player.pause()
        #expect(rig.player.isHeldHere)
        session.pretend(.message("place", hostPlace(rig, 4)))
        #expect(rig.player.index == 1 && !rig.player.isPlaying)
        rig.player.resume()
        #expect(await until { rig.speaking })
        #expect(rig.player.index == 4 && !rig.player.isHeldHere)
    }

    @Test func aGuestWhoseHostHasLeftHasTheirOwnHandsBack() async {
        let rig = await makeRig()
        let session = TogetherSession.still(.guest)
        defer { rig.end() }
        rig.player.pray(with: session)
        session.pretend(.message("place", hostPlace(rig, 1)))
        await rig.player.start(mystery: 0, bead: 0)
        #expect(await until { rig.speaking })

        session.pretend(.message("ended", [:]))
        #expect(rig.player.isPlaying)
        session.leave()
        rig.player.pray(with: nil)
        rig.player.stepPrayer(forward: true)
        #expect(rig.player.index == 2)
    }

    @Test func aGuestPausedByAHostOutOfReachCanGoOn() async {
        let rig = await makeRig()
        let session = TogetherSession.still(.guest)
        defer {
            session.leave()
            rig.end()
        }
        rig.player.pray(with: session)
        session.pretend(.message("place", hostPlace(rig, 1)))
        await rig.player.start(mystery: 0, bead: 0)
        #expect(await until { rig.speaking })
        // Nothing seeks a guest's Rosary from the Lock Screen
        let offered = rig.audio.remoteCommandAvailability
        #expect(!offered.skipForward && !offered.skipBackward && !offered.scrubs)

        session.pretend(.message("place", hostPlace(rig, 1, at: 1, playing: false)))
        #expect(!rig.player.isPlaying && !rig.player.waitsForPlay)
        // The phone is kept awake for the host's play
        #expect(rig.player.keepsVigil)
        session.pretend(.message("host", ["here": false]))
        #expect(rig.player.waitsForPlay)
        rig.player.resume()
        #expect(await until { rig.speaking })
        #expect(!rig.player.waitsForPlay)

        rig.player.pause()
        #expect(rig.player.waitsForPlay && !rig.player.keepsVigil)
    }

    @Test func aHostsPrayerStillToBeLoadedIsToldAsItBegins() async {
        let rig = await makeRig()
        let session = TogetherSession.still(.host)
        defer {
            session.leave()
            rig.end()
        }
        session.begin()
        rig.player.pray(with: session)
        await rig.player.start(mystery: 0, bead: 0)
        // The voice being said is told, not the one chosen on this phone
        rig.player.voice = "the-hosts-before"
        rig.player.pause()
        #expect(session.rosary?.voice == "the-hosts-before")
        rig.player.stepPrayer(forward: true)
        rig.player.resume()
        #expect(session.place?.playing == false)
        #expect(await until { rig.speaking })
        #expect(session.place?.playing == true)

        // Begun again in another voice: the guests wait for it
        rig.player.stop(keepingMusic: true)
        #expect(session.place?.playing == false)
    }

    @Test func aHostWhoseVoiceCannotBeHadStopsLeading() async {
        let rig = await makeRig(recorded: false)
        let session = TogetherSession.still(.host)
        defer {
            session.leave()
            rig.end()
        }
        session.begin()
        rig.player.pray(with: session)
        #expect(session.isLeading)
        await rig.player.start(mystery: 0, bead: 0)
        #expect(rig.player.phase == .failed(.notRecorded))
        #expect(!session.isLeading, "the guests are let go on alone")
    }

    @Test func theHostsEveryMoveIsTold() async {
        let rig = await makeRig()
        let session = TogetherSession.still(.host)
        defer {
            session.leave()
            rig.end()
        }
        session.begin()
        rig.player.pray(with: session)
        await rig.player.start(mystery: 0, bead: 0)
        #expect(session.place?.step == 0 && session.place?.playing == true)

        rig.player.pause()
        #expect(session.place?.playing == false)
        rig.player.stepPrayer(forward: true)
        #expect(session.place?.step == 1 && session.place?.playing == false)
        rig.player.resume()
        #expect(await until { rig.speaking })
        #expect(session.place?.step == 1 && session.place?.playing == true)
        #expect(session.place?.kind == rig.step(at: 1).kind)

        let last = rig.script.count - 1
        rig.player.jump(to: .closing)
        while rig.player.index < last { rig.player.stepPrayer(forward: true) }
        rig.player.stepPrayer(forward: true)
        #expect(session.place?.finished == true && session.place?.step == last)
    }

    // MARK: - Starting

    @Test func prayBeginsOnTheSignOfTheCrossAndNamesItOnTheLockScreen() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        #expect(rig.player.phase == .running)
        #expect(rig.player.index == 0)
        #expect(rig.player.isPlaying)
        #expect(rig.audio.isPlaying)
        #expect(rig.title == rig.script[0].caption)
        #expect(rig.audio.nowPlayingInfo?[MPMediaItemPropertyArtist] as? String == "The Audio Rosary")
        #expect(rig.audio.nowPlayingInfo?[MPNowPlayingInfoPropertyPlaybackQueueCount] as? Int == 5)
        // From the opening prayers the arrow goes on to the first decade,
        // and there is nothing behind
        #expect(
            rig.audio.remoteCommandAvailability
                == .init(next: true, previous: false, skipForward: false, skipBackward: false))
        #expect(rig.host.moved.last == [0, 0])
        #expect(rig.host.reached.last?.index == 0)
        #expect(rig.player.currentTimings?.isEmpty == false, "a timed recording lights its lines")
    }

    @Test(arguments: [MysteryCategory.joyful, .sorrowful, .glorious, .luminous, .sevenSorrows])
    func everySetOfMysteriesBeginsTheSameWay(category: MysteryCategory) async {
        for style in SpokenRosaryScript.Style.allCases where style != .meditation {
            let rig = await makeRig(category: category, style: style)
            await rig.player.start(mystery: 0, bead: 0)
            #expect(rig.player.phase == .running)
            #expect(rig.player.isPlaying)
            #expect(rig.audio.isPlaying)
            #expect(rig.title == rig.script[0].caption)
            rig.end()
        }
    }

    @Test func aRosaryTakenUpBeginsAtItsBeadNotTheOpeningPrayers() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 2, bead: 4)

        let segment = rig.player.currentSegment
        #expect(segment?.phase == .decade)
        #expect(segment?.mystery == 2)
        #expect(segment?.bead == 4)
        #expect(rig.audio.isPlaying)
        #expect(rig.audio.nowPlayingInfo?[MPNowPlayingInfoPropertyPlaybackQueueIndex] as? Int == 2)
    }

    @Test func aRosaryTakenUpAtAStepBeginsOnThatPrayer() async {
        let rig = await makeRig()
        defer { rig.end() }
        // The closing prayers all rest on the last bead: only the step
        // tells the Hail, Holy Queen from the last Sign of the Cross
        let last = rig.script.count - 1
        await rig.player.start(mystery: 4, bead: 11, resumingAt: rig.step(at: last))

        #expect(rig.player.index == last)
        #expect(rig.audio.isPlaying)
    }

    @Test func aRosaryBegunPausedWaitsAtItsPlaceForPlay() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 1, bead: 0, autoplay: false)

        #expect(rig.player.phase == .running)
        #expect(!rig.player.isPlaying)
        #expect(!rig.player.isPlayingOrAboutTo)
        #expect(rig.audio.currentURL == nil)
        #expect(!rig.player.musicCue.playing)

        let place = rig.player.index
        rig.player.resume()
        #expect(rig.player.isPlaying, "on its way counts as playing")
        #expect(await until { rig.speaking })
        #expect(rig.player.index == place)
    }

    @Test func withNothingRecordedTheRosarySaysWhy() async {
        let rig = await makeRig(recorded: false)
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        #expect(rig.player.phase == .failed(.notRecorded))
        #expect(!rig.player.isPlaying)
        #expect(!rig.player.musicCue.audible)
        #expect(rig.audio.currentURL == nil)
        // Nothing to pause or play
        rig.player.togglePlayback()
        #expect(rig.player.phase == .failed(.notRecorded))
    }

    // MARK: - The stillness

    @Test func theFirstWordWaitsOutTheStillness() async {
        let rig = await makeRig()
        defer { rig.end() }
        // Opened 2.6 seconds ago: 0.4 of the stillness is left
        await rig.player.start(
            mystery: 0, bead: 0, stillSince: Date().addingTimeInterval(-(Stillness.voiceAfter - 0.4)))

        #expect(rig.player.isStill)
        #expect(rig.player.isPlaying, "the stillness counts as playing")
        #expect(rig.player.musicCue.playing)
        #expect(rig.player.musicCue.still, "the music may come up slowly")
        #expect(rig.audio.currentURL == nil)
        #expect(await until { rig.speaking })
        #expect(!rig.player.isStill)
        #expect(rig.player.index == 0)
        #expect(!rig.player.musicCue.still)
    }

    @Test func aPauseInTheStillnessHoldsTheFirstWord() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(
            mystery: 0, bead: 0, stillSince: Date().addingTimeInterval(-(Stillness.voiceAfter - 0.3)))

        rig.player.pause()
        #expect(!rig.player.isPlaying)
        #expect(!rig.player.musicCue.playing)
        await wait(0.6)
        #expect(!rig.audio.isPlaying)
        #expect(rig.audio.currentURL == nil)

        rig.player.resume()
        #expect(await until { rig.speaking })
        #expect(rig.player.index == 0)
    }

    // MARK: - Pause and play

    @Test func aPauseMidPrayerResumesTheSamePrayer() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        let loaded = rig.audio.currentURL

        rig.player.pause()
        #expect(!rig.player.isPlaying)
        #expect(!rig.audio.isPlaying)
        #expect(!rig.player.musicCue.playing, "the music goes down with a pause by hand")

        rig.player.resume()
        #expect(rig.player.isPlaying)
        #expect(rig.audio.isPlaying)
        #expect(rig.audio.currentURL == loaded)
        #expect(rig.player.index == 0)
        #expect(rig.player.musicCue.playing)
    }

    @Test func aRecordingsEndGoesOnAfterItsBreath() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.endRecording()
        #expect(rig.player.inPause)
        #expect(rig.player.isPlaying, "the breath between two prayers is not a pause")
        #expect(rig.player.musicCue.playing, "the music never dips between two prayers")
        #expect(rig.player.index == 0)
        #expect(await until { rig.player.index == 1 && rig.audio.isPlaying })
        #expect(rig.title == rig.script[1].caption)
        #expect(rig.host.reached.last?.index == 1)
    }

    @Test func aPauseInTheBreathHoldsTheNextPrayer() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.endRecording()
        rig.player.pause()
        #expect(!rig.player.isPlaying)
        await wait(1.2)
        #expect(rig.player.index == 0, "the next prayer did not begin under the pause")
        #expect(!rig.audio.isPlaying)

        rig.player.resume()
        #expect(await until { rig.player.index == 1 && rig.audio.isPlaying })
    }

    @Test func aPauseWhileTheNextPrayerIsOnItsWayHoldsIt() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.player.stepPrayer(forward: true)
        rig.player.pause()
        #expect(!rig.player.isPlaying)
        await wait(0.4)
        #expect(!rig.audio.isPlaying)
        #expect(rig.player.index == 1)

        rig.player.resume()
        #expect(await until { rig.speaking })
        #expect(rig.player.index == 1)
        #expect(rig.title == rig.script[1].caption)
    }

    @Test func tapsOnPlayEndInTheStateOfTheLastOne() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        for _ in 0..<7 { rig.player.togglePlayback() }
        #expect(!rig.player.isPlaying)
        #expect(!rig.audio.isPlaying)
        rig.player.togglePlayback()
        #expect(rig.player.isPlaying)
        #expect(rig.audio.isPlaying)
        #expect(rig.player.index == 0)
    }

    // MARK: - Held words

    @Test func wordsWithNoRecordingAreHeldAndAPauseKeepsTheirTime() async {
        let words = HeldWords(id: "day", title: "Today", text: "A few words to read.", source: nil)
        let novena = SpokenNovenaDay(opening: [.words(caption: "Today's Meditation", words)])
        let rig = await makeRig(novena: novena)
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        #expect(rig.script[1].held == words)

        rig.player.stepPrayer(forward: true)
        #expect(await until { rig.player.holdEnds != nil })
        #expect(rig.player.isPlaying, "holding is going on")
        #expect(!rig.audio.isPlaying)

        rig.player.pause()
        #expect(!rig.player.isPlaying)
        #expect(rig.player.holdEnds == nil)
        let left = rig.player.holdPausedRemaining ?? 0
        #expect(left > words.readingSeconds - 2 && left <= words.readingSeconds)

        rig.player.resume()
        #expect(rig.player.holdEnds != nil)
        #expect(rig.player.isPlaying)

        // Next goes on at once
        rig.player.stepPrayer(forward: true)
        #expect(rig.player.index == 2)
        #expect(await until { rig.speaking })
        #expect(rig.player.holdProgress() == nil)
    }

    // MARK: - Back and Next

    @Test func nextAndBackWhilePlayingSayTheNewPrayerAtOnce() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.player.stepPrayer(forward: true)
        #expect(rig.player.index == 1)
        #expect(rig.player.isPlaying, "on its way counts as playing")
        #expect(rig.player.musicCue.playing, "the music is unbroken by a step")
        #expect(await until { rig.audio.isPlaying && rig.title == rig.script[1].caption })

        rig.player.stepPrayer(forward: false)
        #expect(rig.player.index == 0)
        #expect(await until { rig.audio.isPlaying && rig.title == rig.script[0].caption })
        // Nothing before the first prayer
        rig.player.stepPrayer(forward: false)
        #expect(rig.player.index == 0)
    }

    @Test func nextAndBackWhilePausedMoveTheHandAndStayPaused() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        rig.player.pause()

        rig.player.stepPrayer(forward: true)
        rig.player.stepPrayer(forward: true)
        #expect(rig.player.index == 2)
        #expect(!rig.player.isPlaying)
        #expect(rig.player.currentTimings == nil, "the lines of the prayer left are not this one's")
        await wait(0.3)
        #expect(!rig.audio.isPlaying)
        #expect(rig.host.reached.last?.index == 2)

        rig.player.resume()
        #expect(await until { rig.audio.isPlaying && rig.title == rig.script[2].caption })
    }

    @Test func manyNextsAtOnceSayOnlyTheLastPrayer() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        for _ in 0..<10 { rig.player.stepPrayer(forward: true) }
        #expect(rig.player.index == 10)
        #expect(await until { rig.audio.isPlaying && rig.title == rig.script[10].caption })
        await wait(0.4)
        #expect(rig.player.index == 10, "nothing still on its way passed over it")
        #expect(rig.audio.isPlaying)
        let segment = rig.script[10]
        #expect(rig.host.moved.last == [segment.mystery, segment.bead])
    }

    @Test func aHailMaryAfterAHailMaryBeginsFromItsFirstWord() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 1)
        #expect(rig.player.currentSegment?.kind == .prayer("hail_mary"))
        #expect(await until { rig.audio.currentTime >= 0.5 })
        let first = rig.audio.currentURL

        rig.player.stepPrayer(forward: true)
        #expect(await until { rig.audio.isPlaying && rig.player.currentSegment?.bead == 2 })
        await wait(0.1)
        #expect(rig.audio.currentURL == first, "the same recording, not loaded again")
        #expect(rig.audio.currentTime < 0.4, "said from its first word")
    }

    @Test func nextOnTheLastPrayerEndsTheRosaryAndBackTakesItUpAgain() async {
        let rig = await makeRig()
        defer { rig.end() }
        let last = rig.script.count - 1
        await rig.player.start(mystery: 4, bead: 11, resumingAt: rig.step(at: last))

        rig.player.stepPrayer(forward: true)
        #expect(rig.player.isFinished)
        #expect(!rig.player.isPlaying)
        #expect(!rig.audio.isPlaying)
        #expect(rig.player.musicCue.finished)
        #expect(!rig.player.musicCue.audible)

        // Play after the last Amen is nothing; AMEN stands
        rig.player.resume()
        rig.player.togglePlayback()
        #expect(rig.audio.handleRemoteCommand(.play) == .success)
        await wait(0.2)
        #expect(rig.player.isFinished)
        #expect(!rig.audio.isPlaying)

        rig.player.stepPrayer(forward: false)
        #expect(rig.player.phase == .running)
        #expect(rig.player.index == last)
        #expect(!rig.player.isPlaying, "taken up again paused")
        rig.player.resume()
        #expect(await until { rig.speaking })
    }

    // MARK: - The last Amen

    @Test func theLastAmenSaidFinishesTheRosaryOnce() async {
        let rig = await makeRig()
        defer { rig.end() }
        let last = rig.script.count - 1
        await rig.player.start(mystery: 4, bead: 11, resumingAt: rig.step(at: last))

        rig.endRecording()
        #expect(!rig.player.isFinished, "its breath first")
        #expect(await until { rig.player.isFinished })
        #expect(!rig.player.isPlaying)
        #expect(rig.player.musicCue.finished)
        #expect(rig.host.moved.last == [4, 11])
        #expect(rig.player.pendant?.phase == .closing, "it ends on the cross")
        // Nothing ahead; the arrow back still stands
        #expect(
            rig.audio.remoteCommandAvailability
                == .init(next: false, previous: true, skipForward: false, skipBackward: false))
        #expect(rig.audio.handleRemoteCommand(.nextTrack) == .noSuchContent)

        // The Lock Screen's arrow back takes up the last decade, playing
        #expect(rig.audio.handleRemoteCommand(.previousTrack) == .success)
        #expect(rig.player.phase == .running)
        #expect(rig.player.index == rig.index { $0.phase == .decade && $0.mystery == 4 })
        #expect(await until { rig.speaking })
    }

    // MARK: - The rail and the pill

    @Test func theHandOnTheRailIsFollowedPlayingOrPaused() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.player.move(toMystery: 1, bead: 3)
        let there = rig.index { $0.phase == .decade && $0.mystery == 1 && $0.bead == 3 }
        #expect(rig.player.index == there)
        #expect(await until { rig.audio.isPlaying && rig.title == rig.script[there].caption })

        rig.player.pause()
        rig.player.move(toMystery: 1, bead: 5)
        #expect(!rig.player.isPlaying)
        #expect(rig.audio.currentURL == nil)
        await wait(0.3)
        #expect(!rig.audio.isPlaying)
        rig.player.resume()
        #expect(await until { rig.speaking })
        #expect(rig.player.currentSegment?.bead == 5)
    }

    @Test func aPartChosenOnThePillBeginsAtOnceEvenFromAPause() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        rig.player.pause()

        rig.player.jump(to: .mystery(2))
        #expect(rig.player.isPlaying)
        #expect(rig.player.currentSegment?.kind == .announcement)
        #expect(rig.player.currentSegment?.mystery == 2)
        #expect(await until { rig.speaking })
        #expect(rig.title == "Mystery 3", "the announcement is named for its mystery")

        rig.player.jump(to: .closing)
        #expect(rig.player.currentSegment?.phase == .closing)
        rig.player.jump(to: .opening)
        #expect(rig.player.index == 0)
        #expect(await until { rig.audio.isPlaying && rig.title == rig.script[0].caption })
    }

    // MARK: - The Lock Screen and the headphones

    @Test func playAndPauseFromOutsideAreTheRosarysOwn() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        #expect(rig.audio.handleRemoteCommand(.pause) == .success)
        #expect(!rig.player.isPlaying)
        #expect(rig.audio.handleRemoteCommand(.play) == .success)
        #expect(rig.player.isPlaying)

        // In the breath nothing is playing, and the headphones' one
        // button still holds the next prayer, then lets it go on
        rig.endRecording()
        #expect(rig.audio.handleRemoteCommand(.togglePlayPause) == .success)
        #expect(!rig.player.isPlaying)
        await wait(1.2)
        #expect(rig.player.index == 0)
        #expect(rig.audio.handleRemoteCommand(.togglePlayPause) == .success)
        #expect(await until { rig.player.index == 1 && rig.audio.isPlaying })
    }

    @Test func theArrowsStepADecadeAtATime() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        let decade = { (n: Int) in rig.index { $0.phase == .decade && $0.mystery == n } }

        // Nothing behind the opening prayers
        #expect(rig.audio.handleRemoteCommand(.previousTrack) == .noSuchContent)
        // From the opening prayers, on to the first decade
        #expect(rig.audio.handleRemoteCommand(.nextTrack) == .success)
        #expect(rig.player.index == decade(0))
        #expect(await until { rig.speaking })
        #expect(rig.audio.handleRemoteCommand(.nextTrack) == .success)
        #expect(rig.player.index == decade(1))
        #expect(await until { rig.speaking })

        // Back from a decade's first word is the decade before; from
        // inside it, its own beginning
        #expect(rig.audio.handleRemoteCommand(.previousTrack) == .success)
        #expect(rig.player.index == decade(0))
        #expect(await until { rig.speaking })
        rig.player.move(toMystery: 3, bead: 6)
        #expect(await until { rig.speaking })
        #expect(rig.audio.handleRemoteCommand(.previousTrack) == .success)
        #expect(rig.player.index == decade(3))
        #expect(await until { rig.speaking })

        // No decade follows the last: its arrow is dimmed, and the closing
        // prayers are reached by praying on
        rig.player.jump(to: .mystery(4))
        #expect(await until { rig.speaking })
        #expect(!rig.audio.remoteCommandAvailability.next)
        #expect(rig.audio.handleRemoteCommand(.nextTrack) == .noSuchContent)
        #expect(rig.player.currentSegment?.mystery == 4)
    }

    @Test func anArrowFromAPauseBeginsTheDecade() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        rig.player.pause()

        #expect(rig.audio.handleRemoteCommand(.nextTrack) == .success)
        #expect(rig.player.isPlaying)
        #expect(await until { rig.speaking })
        #expect(rig.player.currentSegment?.kind == .announcement)
    }

    @Test func headphonesPulledOutPauseTheRosaryEvenBetweenPrayers() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.audio.audioRouteLost()
        #expect(!rig.player.isPlaying)
        #expect(!rig.audio.isPlaying)
        #expect(!rig.player.musicCue.playing)

        rig.player.resume()
        rig.endRecording()
        rig.audio.audioRouteLost()
        #expect(!rig.player.isPlaying)
        await wait(1.2)
        #expect(rig.player.index == 0, "the next prayer never began from the phone's speaker")
        #expect(!rig.audio.isPlaying)
    }

    @Test func headphonesPulledOutInTheStillnessHoldTheFirstWord() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0, stillSince: Date().addingTimeInterval(-(Stillness.voiceAfter - 0.3)))
        #expect(rig.player.isStill)

        rig.audio.audioRouteLost()
        #expect(!rig.player.isPlaying)
        #expect(!rig.player.musicCue.playing)
        await wait(0.6)
        #expect(!rig.audio.isPlaying, "nothing began from the phone's speaker")
        #expect(rig.audio.currentURL == nil)

        #expect(rig.audio.handleRemoteCommand(.play) == .success)
        #expect(await until { rig.speaking })
        #expect(rig.player.index == 0)
    }

    /// A recording still to be fetched keeps the Rosary getting ready for
    /// long enough to be paused there
    @Test func aPauseFromOutsideWhileTheRecordingsAreFetchedLeavesTheRosaryReady() async {
        let rig = await makeRig(leavingOut: [.prayer("fatima_prayer")])
        defer { rig.end() }
        let starting = Task { await rig.player.start(mystery: 0, bead: 0) }
        while rig.player.phase == .idle { await Task.yield() }
        guard case .preparing = rig.player.phase else {
            Issue.record("the Rosary was ready before it could be paused")
            return
        }
        #expect(rig.player.isPlayingOrAboutTo)

        rig.audio.audioRouteLost()
        #expect(!rig.player.isPlayingOrAboutTo)
        #expect(!rig.player.musicCue.playing)
        await starting.value

        #expect(rig.player.phase == .running)
        #expect(!rig.player.isPlaying)
        await wait(0.4)
        #expect(!rig.audio.isPlaying, "nothing began from the phone's speaker")
        #expect(rig.audio.currentURL == nil)

        #expect(rig.audio.handleRemoteCommand(.togglePlayPause) == .success)
        #expect(await until { rig.speaking })
        #expect(rig.player.index == 0)
    }

    @Test func aPauseThenAPlayWhileTheRecordingsAreFetchedBeginsByItself() async {
        let rig = await makeRig(leavingOut: [.prayer("fatima_prayer")])
        defer { rig.end() }
        let starting = Task { await rig.player.start(mystery: 0, bead: 0) }
        while rig.player.phase == .idle { await Task.yield() }
        guard case .preparing = rig.player.phase else {
            Issue.record("the Rosary was ready before it could be paused")
            return
        }

        #expect(rig.audio.handleRemoteCommand(.togglePlayPause) == .success)
        #expect(!rig.player.isPlayingOrAboutTo)
        #expect(rig.audio.handleRemoteCommand(.togglePlayPause) == .success)
        #expect(rig.player.isPlayingOrAboutTo)
        await starting.value
        #expect(rig.player.isPlaying)
        #expect(rig.audio.isPlaying)
    }

    @Test func aRosaryThatCouldNotBeginLeavesNothingOnTheHeadphones() async {
        let rig = await makeRig(recorded: false)
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        #expect(rig.player.phase == .failed(.notRecorded))
        #expect(rig.audio.handleRemoteCommand(.play) == .noActionableNowPlayingItem)
    }

    // MARK: - The words lit with the voice

    @Test func theLastLineStaysLitThroughTheBreathAfterAPrayer() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        #expect(litLine(rig) == 0)

        rig.audio.seek(to: 2.5)
        #expect(litLine(rig) == 2)

        // Heard to its end: the player is wound back to its start, and the
        // words are not
        rig.endRecording()
        #expect(rig.player.index == 0, "the breath, before the next prayer")
        #expect(litLine(rig) == 2, "the first line is not lit again")
        #expect(SimpleRosary.litLineProgress(timings: rig.player.currentTimings, at: rig.player.elapsed) == 1)

        // Held there by a pause too
        rig.player.pause()
        #expect(litLine(rig) == 2)

        // The next prayer begins on its own first line
        rig.player.resume()
        #expect(await until { rig.player.index == 1 && rig.speaking })
        #expect(litLine(rig) == 0)
    }

    @Test func theLastLineStaysLitAfterTheLastAmen() async {
        let rig = await makeRig()
        defer { rig.end() }
        let last = rig.script.count - 1
        await rig.player.start(mystery: 4, bead: 11, resumingAt: rig.step(at: last))
        rig.audio.seek(to: 2.5)
        #expect(litLine(rig) == 2)

        // Nothing comes after it, so nothing takes its place
        rig.endRecording()
        #expect(litLine(rig) == 2)
        #expect(await until { rig.player.isFinished })
        #expect(litLine(rig) == 2, "the first line is not lit again while AMEN waits")
    }

    @Test func aStepToAnotherPrayerLightsNothingOfTheOneLeft() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        rig.audio.seek(to: 2.5)
        #expect(litLine(rig) == 2)

        rig.player.stepPrayer(forward: true)
        #expect(litLine(rig) == nil, "the new prayer's words wait for its recording")
        #expect(await until { rig.speaking })
        #expect(litLine(rig) == 0)

        // The same recording again, a Hail Mary after a Hail Mary
        rig.player.move(toMystery: 0, bead: 1)
        #expect(await until { rig.speaking })
        rig.audio.seek(to: 2.5)
        rig.player.stepPrayer(forward: true)
        #expect(await until { rig.speaking && rig.player.currentSegment?.bead == 2 })
        #expect(litLine(rig) == 0)
    }

    @Test func aLineIsLitAsTheVoiceBeginsItNotAtTheClocksNextTick() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        #expect(litLine(rig) == 0)

        // The second line begins 1.2 s in. The player's clock ticks at
        // 1.0 and 1.5, so on it alone the line waited for 1.5
        var lit: Double?
        _ = await until(seconds: 2.2) {
            if lit == nil, litLine(rig) == 1 { lit = rig.audio.currentTime }
            return lit != nil
        }
        let at = try? #require(lit)
        #expect((at ?? 9) >= 1.2)
        #expect((at ?? 9) < 1.45, "lit with the voice, within a breath of the line's start")
    }

    // MARK: - An interruption

    @Test func aPrayerBrokenOffByACallIsSaidAgainFromItsFirstWord() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        #expect(await until { rig.audio.currentTime >= 0.5 })

        rig.audio.interruptionBegan()
        #expect(!rig.player.isPlaying, "the screen shows it stopped")
        #expect(rig.audio.isInUse, "and it is still wanted when the call ends")

        // The call's end plays again
        rig.audio.play()
        #expect(rig.player.isPlaying)
        #expect(rig.audio.currentTime == 0)
        #expect(rig.player.index == 0)
    }

    @Test func aPausePressedDuringACallStaysAPauseAfterIt() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.audio.interruptionBegan()
        rig.player.pause()
        #expect(!rig.audio.isInUse, "nothing is wanted back when the call ends")
        #expect(!rig.player.isPlaying)
    }

    @Test func aCallInTheBreathLeavesTheNextPrayerWanted() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.endRecording()
        #expect(!rig.audio.isInUse, "a recording heard to its end is not wanted back")
        rig.audio.interruptionBegan()
        // The Rosary goes on to its next prayer and asks to play it
        #expect(await until { rig.player.index == 1 && rig.audio.isInUse })
    }

    // MARK: - The speaker

    @Test func theSpeakerOffKeepsTheRosaryMovingInSilence() async {
        let rig = await makeRig()
        defer { rig.end() }
        rig.player.setMuted(true)
        await rig.player.start(mystery: 0, bead: 0)

        #expect(rig.audio.isMuted)
        #expect(rig.player.isPlaying)
        #expect(rig.player.musicCue.muted)
        #expect(rig.player.musicCue.playing, "the music runs on, at no volume")
        rig.endRecording()
        #expect(await until { rig.player.index == 1 && rig.audio.isPlaying })
        #expect(rig.audio.isMuted, "held across the Rosary's own recordings")

        rig.player.setMuted(false)
        #expect(!rig.audio.isMuted)
        #expect(!rig.player.musicCue.muted)
    }

    @Test func theSpeakerStaysOffWhenThePlayerIsTornDownUnderTheRosary() async {
        let rig = await makeRig()
        defer { rig.end() }
        rig.player.setMuted(true)
        await rig.player.start(mystery: 0, bead: 0)
        #expect(rig.audio.isMuted)

        // The audio system reset: every player gone, the Rosary shown paused
        rig.audio.reset()
        #expect(!rig.player.isPlaying)
        #expect(rig.player.isMuted, "the speaker is still shown off")

        rig.player.resume()
        #expect(await until { rig.speaking })
        #expect(rig.audio.isMuted, "and the prayer said again is not heard")
        #expect(rig.player.index == 0)
    }

    // MARK: - The speeds

    @Test func aMeditationIsReadAtItsOwnPaceAndThePrayersAtTheirs() async {
        let rig = await makeRig(style: .meditation, appRate: 1.3)
        defer { rig.end() }
        rig.host.meditation = meditationFile(in: rig)
        await rig.player.start(mystery: 0, bead: 0)
        #expect(rig.audio.playbackRate == 1.3)

        rig.player.jump(to: .mystery(0))
        #expect(await until { rig.speaking })
        #expect(rig.audio.playbackRate == 1.3, "the announcement is a prayer's pace")

        rig.player.stepPrayer(forward: true)
        #expect(rig.player.currentSegment?.kind == .meditation)
        #expect(await until { rig.audio.isPlaying && rig.audio.currentURL?.lastPathComponent == "meditation.m4a" })
        #expect(rig.audio.playbackRate == 1.0)
        #expect(rig.audio.appRate == 1.3)
        #expect(rig.title == "Mystery 1")

        // A speed chosen during the meditation is the prayers', heard
        // when a prayer follows
        rig.audio.setAppRate(1.2)
        #expect(rig.audio.playbackRate == 1.0)
        rig.endRecording()
        #expect(
            await until(seconds: 4) { rig.player.currentSegment?.kind == .prayer("our_father") && rig.audio.isPlaying })
        #expect(rig.audio.playbackRate == 1.2)
    }

    @Test func aSpeedChosenMidPrayerIsHeardAtOnce() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.audio.setAppRate(0.8)
        #expect(rig.audio.playbackRate == 0.8)
        rig.endRecording()
        #expect(await until { rig.player.index == 1 && rig.audio.isPlaying })
        #expect(rig.audio.playbackRate == 0.8)
    }

    // MARK: - A recording that cannot be had

    @Test func aMissingRecordingIsPassedOverAndTheRosaryGoesOn() async {
        let rig = await makeRig(leavingOut: [.prayer("apostles_creed")])
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)
        #expect(rig.script[1].kind == .prayer("apostles_creed"))

        rig.endRecording()
        #expect(await until { rig.player.index == 2 && rig.audio.isPlaying })
        #expect(rig.title == rig.script[2].caption)
    }

    @Test func aMeditationWithNoNarrationIsPassedOver() async {
        let rig = await makeRig(style: .meditation)
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.player.jump(to: .mystery(0))
        #expect(await until { rig.speaking })
        rig.endRecording()
        #expect(
            await until(seconds: 4) { rig.player.currentSegment?.kind == .prayer("our_father") && rig.audio.isPlaying })
    }

    @Test func aRecordingThatStopsPartWayIsPassedOver() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.audio.itemDidFail()
        #expect(await until { rig.player.index == 1 && rig.audio.isPlaying })
    }

    // MARK: - A change of voice

    @Test func aRosaryBegunAgainTakesUpThePrayerItWasOn() async {
        let rig = await makeRig()
        defer { rig.end() }
        let queen = rig.index { $0.kind == .prayer("hail_holy_queen") }
        await rig.player.start(mystery: 4, bead: 11, resumingAt: rig.step(at: queen))
        let step = rig.player.currentStep
        #expect(rig.player.isPlayingOrAboutTo)

        // As a change of voice does: the old one put down, keeping the
        // music, and a new one begun at its step
        rig.player.stop(keepingMusic: true)
        let next = rig.again()
        await next.start(mystery: 4, bead: 11, autoplay: true, resumingAt: step)
        #expect(next.index == queen, "not the fifth decade's Glory Be")
        #expect(rig.audio.isPlaying)
        next.stop()
    }

    // MARK: - Putting the Rosary down

    @Test func puttingTheRosaryDownGivesEverythingBack() async {
        let rig = await makeRig(style: .meditation, appRate: 1.3)
        defer { rig.end() }
        rig.host.meditation = meditationFile(in: rig)
        rig.player.setMuted(true)
        let meditation = rig.index { $0.kind == .meditation }
        await rig.player.start(mystery: 0, bead: 0, resumingAt: rig.step(at: meditation))
        #expect(rig.audio.playbackRate == 1.0)

        rig.player.stop()
        #expect(rig.player.phase == .idle)
        #expect(!rig.player.isPlaying)
        #expect(rig.audio.currentURL == nil)
        #expect(rig.audio.nowPlayingInfo == nil)
        #expect(!rig.audio.isMuted)
        #expect(rig.audio.playbackRate == 1.3, "the prayers' speed is back")
        #expect(
            rig.audio.remoteCommandAvailability
                == .init(next: false, previous: false, skipForward: true, skipBackward: true))
        #expect(rig.audio.handleRemoteCommand(.play) == .noActionableNowPlayingItem)
        // A breath still waiting says nothing afterwards
        await wait(0.3)
        #expect(!rig.audio.isPlaying)
    }

    @Test func oneRosaryIsSaidAtATime() async {
        let rig = await makeRig(), other = await makeRig()
        defer { other.end(); rig.end() }
        rig.host.givesWay = { rig.player.pause() }
        other.host.givesWay = { other.player.pause() }

        await rig.player.start(mystery: 0, bead: 1)
        #expect(await until { rig.speaking })
        await other.player.start(mystery: 0, bead: 1)
        #expect(await until { other.speaking })
        #expect(!rig.player.isPlaying)
        #expect(SpokenRosaryPlayer.underWay === other.player)

        // Taken up again, the first has it back
        rig.player.resume()
        #expect(await until { rig.speaking })
        #expect(!other.player.isPlaying)
        #expect(SpokenRosaryPlayer.underWay === rig.player)
        rig.player.stop()
        #expect(SpokenRosaryPlayer.underWay == nil)
    }

    @Test func aPausedRosaryLeavesTheOneBeingSaidAlone() async {
        let rig = await makeRig()
        defer { rig.end() }
        rig.host.givesWay = { rig.player.pause() }
        await rig.player.start(mystery: 0, bead: 1)
        #expect(await until { rig.speaking })
        rig.player.setMuted(true)

        // Another over the same player, as the car's is
        let car = rig.again()
        await car.start(mystery: 0, bead: 1)
        #expect(await until { car.isPlaying && !car.isFetching && rig.audio.isPlaying })
        #expect(!rig.audio.isMuted, "The speaker is each Rosary's own")

        rig.player.setMuted(false)
        rig.player.setMuted(true)
        #expect(!rig.audio.isMuted, "A tap on the paused one's speaker is its own")

        // The hand moved on the paused one, and then its page closed
        rig.player.move(toMystery: 1, bead: 2)
        #expect(car.isPlaying && rig.audio.isPlaying)
        rig.player.stop()
        #expect(car.isPlaying && rig.audio.isPlaying && rig.audio.isSounding)
        #expect(SpokenRosaryPlayer.underWay === car)
        car.stop()
        #expect(!rig.audio.isSounding)
    }

    @Test func aPauseWhileTheRecordingsComeHoldsTheFirstPrayer() async {
        let rig = await makeRig()
        defer { rig.end() }
        let starting = Task { await rig.player.start(mystery: 0, bead: 1) }
        while rig.player.phase == .idle { await Task.yield() }
        guard case .preparing = rig.player.phase else {
            Issue.record("The recordings were in hand before the pause")
            return
        }
        rig.player.pause()
        await starting.value
        #expect(rig.player.phase == .running)
        #expect(!rig.player.isPlaying && !rig.audio.isPlaying)
        rig.player.resume()
        #expect(await until { rig.speaking })
    }

    @Test func aRosaryPutDownInItsBreathSaysNothingMore() async {
        let rig = await makeRig()
        defer { rig.end() }
        await rig.player.start(mystery: 0, bead: 0)

        rig.endRecording()
        rig.player.stop()
        await wait(1.2)
        #expect(!rig.audio.isPlaying)
        #expect(rig.audio.currentURL == nil)
        #expect(rig.player.index == 0)
    }
}
