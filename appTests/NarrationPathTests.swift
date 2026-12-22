//
//  NarrationPathTests.swift
//  Lumen Viae Tests
//
//  Where on a page a narration is at a moment of its recording
//  (`NarrationPath`): what the meditation page's scroll follows.
//

import Foundation
import Testing
@testable import app

@MainActor
struct NarrationPathTests {

    private let paragraphs = [
        "Let us contemplate in this mystery how the angel Gabriel saluted our Blessed Lady. She was troubled at his saying.",
        "O Holy Mary, Queen of virgins, obtain for us light to understand the greatness of the benefit.",
        "Amen."
    ]

    private let timings = [
        TimedLine(text: "Let us contemplate in this mystery how the angel Gabriel saluted our Blessed Lady.", start: 1, end: 6),
        TimedLine(text: "She was troubled at his saying.", start: 6.5, end: 9),
        TimedLine(text: "O Holy Mary, Queen of virgins, obtain for us light", start: 10, end: 14),
        TimedLine(text: "to understand the greatness of the benefit.", start: 14, end: 18),
        TimedLine(text: "Amen.", start: 19, end: 20)
    ]

    @Test func linesOfOneParagraphMakeOneStretch() {
        let path = NarrationPath(timings: timings, paragraphs: paragraphs)
        #expect(path.stretches == [
            .init(paragraph: 0, start: 1, end: 9),
            .init(paragraph: 1, start: 10, end: 18),
            .init(paragraph: 2, start: 19, end: 20)
        ])
    }

    @Test func thePageIsNotMovedBeforeTheVoiceIsOnIt() {
        let path = NarrationPath(timings: timings, paragraphs: paragraphs)
        #expect(path.place(at: 0.5) == nil)
    }

    @Test func aParagraphIsReadThroughByItsOwnClock() {
        let path = NarrationPath(timings: timings, paragraphs: paragraphs)
        let begun = path.place(at: 1)
        #expect(begun?.paragraph == 0 && begun?.progress == 0)
        let half = path.place(at: 5)
        #expect(half?.paragraph == 0 && half?.progress == 0.5)
        let second = path.place(at: 16)
        #expect(second?.paragraph == 1 && second?.progress == 0.75)
    }

    @Test func aBreathBetweenParagraphsHoldsTheOneJustRead() {
        let path = NarrationPath(timings: timings, paragraphs: paragraphs)
        let breath = path.place(at: 9.5)
        #expect(breath?.paragraph == 0 && breath?.progress == 1)
        let after = path.place(at: 400)
        #expect(after?.paragraph == 2 && after?.progress == 1)
    }

    @Test func aLineNoParagraphHoldsIsPassedOver() {
        var heard = timings
        heard.insert(TimedLine(text: "Words the page does not print at all here.", start: 9, end: 10), at: 2)
        let path = NarrationPath(timings: heard, paragraphs: paragraphs)
        #expect(path.stretches.map(\.paragraph) == [0, 1, 2])
        #expect(path.place(at: 9.6)?.paragraph == 0)
    }

    @Test func noTimingsMeansNothingToFollow() {
        #expect(NarrationPath(timings: [], paragraphs: paragraphs).place(at: 3) == nil)
        #expect(NarrationPath(timings: timings, paragraphs: []).place(at: 3) == nil)
    }
}
