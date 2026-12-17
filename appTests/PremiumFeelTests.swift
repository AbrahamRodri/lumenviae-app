//
//  PremiumFeelTests.swift
//  Lumen Viae Tests
//
//  The small things that make the app feel finished: the touch for
//  keeping, the touch of the beads, the voice eased in and out, a long
//  pause taken up at its sentence, the controls resting while the voice
//  prays, and titles broken near their middle.
//

import Foundation
import SwiftUI
import Testing
@testable import app

@MainActor
struct PremiumFeelTests {

    // MARK: - Keeping

    @Test func onlyOneThingKeptOrLetGoIsFelt() {
        #expect(KeepingTouch.isOneKept(from: 3, to: 4))
        #expect(KeepingTouch.isOneKept(from: 4, to: 3))
        #expect(!KeepingTouch.isOneKept(from: 0, to: 12))
        #expect(!KeepingTouch.isOneKept(from: 5, to: 5))
    }

    @Test func aDownloadIsFeltOnlyAsItFinishes() {
        let running = OfflineContentService.State.downloading(stage: "Audio", completed: 3, total: 9)
        let done = OfflineContentService.State.downloaded(at: Date(), bytes: 1)
        #expect(KeepingTouch.downloadFinished(from: running, to: done))
        #expect(!KeepingTouch.downloadFinished(from: .idle, to: done))
        #expect(!KeepingTouch.downloadFinished(from: running, to: .failed("x")))
    }

    // MARK: - The beads

    @Test func theDecadesLastHailMaryIsFirmerThanABead() {
        let bead = RosaryTouch.feedback(
            from: BeadPosition(mystery: 1, bead: 3), to: BeadPosition(mystery: 1, bead: 4), hailMarys: 10)
        let tenth = RosaryTouch.feedback(
            from: BeadPosition(mystery: 1, bead: 9), to: BeadPosition(mystery: 1, bead: 10), hailMarys: 10)
        let turn = RosaryTouch.feedback(
            from: BeadPosition(mystery: 1, bead: 11), to: BeadPosition(mystery: 2, bead: 0), hailMarys: 10)
        #expect(bead == .selection)
        #expect(tenth == .impact(weight: .light, intensity: 0.8))
        #expect(turn == .impact(weight: .medium))
    }

    @Test func theChapletsSeventhHailMaryIsItsLast() {
        let seventh = RosaryTouch.feedback(
            from: BeadPosition(mystery: 0, bead: 6), to: BeadPosition(mystery: 0, bead: 7), hailMarys: 7)
        #expect(seventh == .impact(weight: .light, intensity: 0.8))
    }

    // MARK: - The voice

    @Test func theVoiceEasesInOnlyWhenResumedPartway() {
        #expect(!AudioService.easesIn(resumingAt: 0, rampRunning: false))
        #expect(AudioService.easesIn(resumingAt: 12.4, rampRunning: false))
        #expect(AudioService.easesIn(resumingAt: 0, rampRunning: true))
    }

    @Test func aLongPauseTakesTheMeditationUpAtItsSentence() {
        let lines = [
            TimedLine(text: "First.", start: 0.4, end: 6),
            TimedLine(text: "Second.", start: 6.2, end: 14),
        ]
        #expect(lines.resumeTime(pausedAt: 10.5, for: 90) == 6.2)
        // A short pause goes on where it stopped
        #expect(lines.resumeTime(pausedAt: 10.5, for: 20) == nil)
        // Stopped right at a line's start: nothing to go back for
        #expect(lines.resumeTime(pausedAt: 6.4, for: 90) == nil)
        // Before the first line, and an untimed recording
        #expect(lines.resumeTime(pausedAt: 0.2, for: 90) == nil)
        #expect([TimedLine]().resumeTime(pausedAt: 10, for: 90) == nil)
    }

    // MARK: - Resting controls

    @Test func theControlsRestOnlyWhileTheVoicePraysUncovered() {
        #expect(ChromeRest.mayRest(playing: true, covered: false, voiceOver: false))
        #expect(!ChromeRest.mayRest(playing: false, covered: false, voiceOver: false))
        #expect(!ChromeRest.mayRest(playing: true, covered: true, voiceOver: false))
        #expect(!ChromeRest.mayRest(playing: true, covered: false, voiceOver: true))
        #expect(ChromeRest.restingOpacity > 0)
    }

    // MARK: - Titles

    @Test func aTitleBreaksNearItsMiddle() {
        #expect(BalancedLines.twoLines("The Scourging at the Pillar") == "The Scourging\nat the Pillar")
        #expect(BalancedLines.twoLines("Father Frederick William Faber") == "Father Frederick\nWilliam Faber")
    }

    @Test func aTitleNeverBreaksAtAHeldSpace() {
        let held = OneRosaryColumn<EmptyView>.keepingShortWordsWithNext("La Ascensión del Señor a los cielos")
        let broken = BalancedLines.twoLines(held)
        #expect(broken != nil)
        #expect(broken?.contains("a\nlos") == false)
    }

    @Test func oneWordOrABrokenTitleIsLeftAlone() {
        #expect(BalancedLines.twoLines("Pentecost") == nil)
        #expect(BalancedLines.twoLines("One\nTwo") == nil)
    }
}
