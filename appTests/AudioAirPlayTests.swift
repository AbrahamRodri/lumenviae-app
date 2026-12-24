//
//  AudioAirPlayTests.swift
//  Lumen Viae Tests
//
//  The Rosary's voice on an AirPlay speaker: every recording said through
//  one and the same AVPlayer, its item replaced, and never in external
//  playback, as the music beside it is not. A player made afresh for
//  every prayer never reached the speaker while the music's, made once,
//  did. Only a real iPhone and speaker can hear the difference; these
//  keep the shape that lets it be heard.
//
//  Each test drives a service of its own that does not speak to the
//  system, loading recordings the app ships, played nowhere.
//

import AVFoundation
import Foundation
import Testing
@testable import app

@MainActor
@Suite(.serialized)
struct AudioAirPlayTests {

    private func makeService() -> AudioService {
        let defaults = UserDefaults(suiteName: "AudioAirPlayTests.\(UUID().uuidString)")!
        return AudioService(integratesWithSystem: false, defaults: defaults)
    }

    private var first: URL { Bundle.main.url(forResource: "chant_silence", withExtension: "m4a")! }
    private var second: URL { Bundle.main.url(forResource: "music_soft_pad", withExtension: "m4a")! }

    @Test func everyRecordingIsSaidThroughOnePlayer() async {
        let service = makeService()
        #expect(await service.loadAudio(from: first.absoluteString))
        let kept = service.keptPlayerForTesting
        #expect(kept != nil)

        #expect(await service.loadAudio(from: second.absoluteString))
        #expect(service.keptPlayerForTesting === kept)
        #expect((service.keptPlayerForTesting?.currentItem?.asset as? AVURLAsset)?.url == second)
    }

    @Test func theVoiceIsNeverExternalPlayback() async {
        let service = makeService()
        #expect(await service.loadAudio(from: first.absoluteString))
        #expect(service.keptPlayerForTesting?.allowsExternalPlayback == false)
    }

    @Test func aResetEmptiesThePlayerAndKeepsIt() async {
        let service = makeService()
        #expect(await service.loadAudio(from: first.absoluteString))
        let kept = service.keptPlayerForTesting
        service.reset()
        #expect(service.keptPlayerForTesting === kept)
        #expect(kept?.currentItem == nil)
        #expect(kept?.rate == 0)

        // And the next recording goes into it
        #expect(await service.loadAudio(from: second.absoluteString))
        #expect(service.keptPlayerForTesting === kept)
    }
}
