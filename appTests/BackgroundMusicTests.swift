//
//  BackgroundMusicTests.swift
//  Lumen Viae Tests
//
//  The music beneath the Rosary: the raw values Android and the web keep
//  too, the levels under the voice, and when the music is heard.
//

import Foundation
import Testing
@testable import app

struct BackgroundMusicTests {

    @Test func keepsTheRawValuesTheOtherPlatformsKeep() {
        #expect(BackgroundMusic.allCases.map(\.rawValue) == ["none", "pianoStrings", "softPad", "sleepyHead"])
        #expect(BackgroundMusic(rawValue: "organ") == nil)
    }

    @Test func eachTrackIsBundledAndNoMusicIsNot() {
        #expect(BackgroundMusic.none.resource == nil)
        for track in [BackgroundMusic.pianoStrings, .softPad, .sleepyHead] {
            #expect(track.resource != nil)
            #expect(Bundle.main.url(forResource: track.resource, withExtension: "m4a") != nil)
        }
    }

    @Test func theSoftPadSitsNearerTheVoiceThanThePiano() {
        #expect(BackgroundMusic.softPad.volume > BackgroundMusic.pianoStrings.volume)
        #expect(BackgroundMusic.sleepyHead.volume == BackgroundMusic.pianoStrings.volume)
        #expect(BackgroundMusic.none.volume == 0)
    }

    @Test func theCueIsHeardOnlyWhileTheRosaryPlaysAndBeforeTheAmen() {
        let playing = BackgroundMusic.Cue(track: .pianoStrings, playing: true, muted: false, finished: false)
        #expect(playing.audible)
        var paused = playing
        paused.playing = false
        #expect(!paused.audible)
        var finished = playing
        finished.finished = true
        #expect(!finished.audible)
        var none = playing
        none.track = .none
        #expect(!none.audible)
    }

    @Test func theSpeakerSilencesTheMusicWithoutStoppingIt() {
        let muted = BackgroundMusic.Cue(track: .softPad, playing: true, muted: true, finished: false)
        #expect(muted.audible)
        #expect(muted.volume == 0)
    }
}
