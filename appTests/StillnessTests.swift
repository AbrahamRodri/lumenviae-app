//
//  StillnessTests.swift
//  appTests
//
//  The stillness before a prayer said aloud begins: the first word
//  comes three seconds after the page opened, or at once when the
//  recordings took longer than that to arrive.
//

import Foundation
import Testing

@testable import app

@Suite("Stillness")
struct StillnessTests {

    private let opened = Date(timeIntervalSinceReferenceDate: 800_000_000)

    @Test func theWholeStillnessWhenTheVoiceIsReadyAtOnce() {
        #expect(Stillness.remaining(since: opened, now: opened) == Stillness.voiceAfter)
    }

    @Test func whatIsLeftAfterTheRecordingsArrived() {
        let ready = opened.addingTimeInterval(1.25)
        #expect(Stillness.remaining(since: opened, now: ready) == Stillness.voiceAfter - 1.25)
    }

    @Test func noWaitOnceTheStillnessHasPassed() {
        let late = opened.addingTimeInterval(Stillness.voiceAfter + 4)
        #expect(Stillness.remaining(since: opened, now: late) == 0)
    }

    @Test func threeSeconds() {
        #expect(Stillness.voiceAfter == 3)
    }
}
