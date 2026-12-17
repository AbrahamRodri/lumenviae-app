//
//  PaintingDepthTests.swift
//  appTests
//
//  The painting under the hand, the card a page grew out of, and the lines
//  a reading offers for a picture.
//

import CoreGraphics
import Testing

@testable import app

@MainActor
struct PaintingDepthTests {

    @Test func pulledDownThePaintingGrowsByThePull() {
        #expect(PaintingDepth.scale(top: 0, height: 360) == 1)
        #expect(PaintingDepth.scale(top: 36, height: 360) == 1.1)
        #expect(PaintingDepth.scale(top: -200, height: 360) == 1)
        #expect(PaintingDepth.scale(top: 10, height: 0) == 1)
    }

    @Test func scrolledThePaintingLagsAndThenStops() {
        #expect(PaintingDepth.lag(top: 40, height: 360) == 0)
        #expect(PaintingDepth.lag(top: -100, height: 360) == 100 * PaintingDepth.lagShare)
        #expect(PaintingDepth.lag(top: -5000, height: 360) == 360 * PaintingDepth.lagShare)
    }

    @Test func onlyAPageOpenedFromItsCardRemembersADoor() {
        let router = AppRouter()
        let route = AppRoute.meditationSelection(category: .joyful)
        router.navigateToMeditationSelection(category: .joyful, from: PaintingDoor.mysteries(.joyful))
        #expect(router.doors[route] == "mysteries:joyful")
        router.popToRoot()
        router.navigateToMeditationSelection(category: .joyful)
        #expect(router.doors[route] == nil)
    }

    @Test func aReadingIsPartedAtItsSentences() {
        let text = "# The Annunciation\n\nThe angel came in to her quietly that day. She was troubled at his saying, and thought within herself.\n\nAmen."
        let lines = ShareLines.lines(of: text)
        #expect(lines.contains("The angel came in to her quietly that day."))
        #expect(lines.contains("She was troubled at his saying, and thought within herself."))
        #expect(lines.allSatisfy { $0.count <= ShareLines.longest })
    }

    @Test func aSentenceTooLongIsLeftOutNeverCut() {
        let long = Array(repeating: "word", count: 80).joined(separator: " ") + "."
        #expect(ShareLines.lines(of: long).isEmpty)
        #expect(LineShare(text: long, name: "A", painting: nil) == nil)
        #expect(ShareLines.lines(of: long + " This short one can stand alone.") == ["This short one can stand alone."])
    }

    @Test func aShortSentenceJoinsTheNext() {
        #expect(ShareLines.lines(of: "Hail, Mary! The Lord is with thee always.") == ["Hail, Mary! The Lord is with thee always."])
    }
}
