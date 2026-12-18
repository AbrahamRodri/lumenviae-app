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

    @Test func theMusicComesUpSlowlyOnlyBeforeTheFirstWord() {
        var cue = BackgroundMusic.Cue(track: .softPad, playing: true, muted: false, finished: false, still: true)
        #expect(cue.rise == BackgroundMusic.fadeIn)
        cue.still = false
        // The voice begins at once: the music is up with it, not seconds after
        #expect(cue.rise == BackgroundMusic.fadeRise)
        #expect(BackgroundMusic.fadeRise < 1)
    }

    @Test func theMusicHasFadedBeforeTheFinishedRosaryClosesItsPage() {
        // The page closes itself 1.5 s after the last Amen said aloud
        #expect(BackgroundMusic.fadeOut < 1.5)
    }

    @Test func onlyTheMusicGoingQuietWhileTheRosaryGoesOnWaitsToSettle() {
        let playing = BackgroundMusic.Cue(track: .pianoStrings, playing: true, muted: false, finished: false)
        var quiet = playing
        quiet.playing = false
        // A recording handing over to the next: waits
        #expect(BackgroundMusic.waitsToSettle(from: playing, to: quiet))
        // Nothing was heard before: told at once
        #expect(!BackgroundMusic.waitsToSettle(from: nil, to: quiet))
        #expect(!BackgroundMusic.waitsToSettle(from: quiet, to: quiet))
        // Coming up, the Amen, another track: told at once
        #expect(!BackgroundMusic.waitsToSettle(from: quiet, to: playing))
        var finished = playing
        finished.finished = true
        #expect(!BackgroundMusic.waitsToSettle(from: playing, to: finished))
        var none = quiet
        none.track = .none
        #expect(!BackgroundMusic.waitsToSettle(from: playing, to: none))
        // The speaker keeps the music going at no volume, not paused
        var muted = playing
        muted.muted = true
        #expect(!BackgroundMusic.waitsToSettle(from: playing, to: muted))
    }

    @Test func theTransportStoppingAtARecordingsEndIsNotAPause() {
        #expect(AudioService.reachedEnd(at: 4.98, of: 5))
        #expect(AudioService.reachedEnd(at: 5, of: 5))
        #expect(!AudioService.reachedEnd(at: 3, of: 5))
        #expect(!AudioService.reachedEnd(at: .nan, of: 5))
        #expect(!AudioService.reachedEnd(at: 0, of: .nan))
        #expect(!AudioService.reachedEnd(at: 0, of: 0))
    }
}
