//
//  ChantRiseTests.swift
//  appTests
//
//  What letting go of the mini player means: opened, put away, turned to
//  another chant of the set, or settled back.
//

import CoreGraphics
import Testing

@testable import app

@Suite("Chant mini player under the hand")
struct ChantRiseTests {

    private let travel: CGFloat = 700

    @Test func aQuarterOfTheWayOpens() {
        #expect(ChantRise.opens(pulled: 200, of: travel, velocity: 0))
        #expect(!ChantRise.opens(pulled: 120, of: travel, velocity: 0))
    }

    @Test func aFlickDecidesWhateverTheDistance() {
        #expect(ChantRise.opens(pulled: 40, of: travel, velocity: -900))
        #expect(!ChantRise.opens(pulled: 500, of: travel, velocity: 900))
        // Too short to have been meant
        #expect(!ChantRise.opens(pulled: 6, of: travel, velocity: -900))
        #expect(!ChantRise.opens(pulled: -60, of: travel, velocity: -900))
    }

    @Test func pulledDownItIsPutAway() {
        #expect(ChantRise.putsAway(down: 60, velocity: 0))
        #expect(ChantRise.putsAway(down: 20, velocity: 900))
        #expect(!ChantRise.putsAway(down: 20, velocity: 0))
        #expect(!ChantRise.putsAway(down: -300, velocity: 0))
    }

    @Test func pulledAcrossItTurns() {
        #expect(ChantRise.turns(across: -80, velocity: 0) == true)
        #expect(ChantRise.turns(across: 80, velocity: 0) == false)
        #expect(ChantRise.turns(across: -30, velocity: -900) == true)
        // Flicked back the way it came
        #expect(ChantRise.turns(across: -30, velocity: 900) == nil)
        #expect(ChantRise.turns(across: 30, velocity: 0) == nil)
    }

    @Test func theCardFollowsTheFingerAndNoFurther() {
        let rise = ChantRise()
        rise.follow(pulled: 350, of: travel)
        #expect(rise.progress == 0.5)
        #expect(rise.phase == .underHand)
        rise.follow(pulled: 900, of: travel)
        #expect(rise.progress == 1)
        rise.follow(pulled: -20, of: travel)
        #expect(rise.progress == 0)
        #expect(rise.phase == .rest)
    }
}
