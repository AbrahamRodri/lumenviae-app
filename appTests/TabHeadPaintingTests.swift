//
//  TabHeadPaintingTests.swift
//  appTests
//
//  The painting behind a tab's head: its subject landed a fixed depth into
//  it, as near as the painting allows with no edge showing, and a face for
//  every painting Prayers, Chant and the Consecration hang there.
//

import CoreGraphics
import SwiftUI
import Testing

@testable import app

@MainActor
struct TabHeadPaintingTests {

    /// A portrait painting filling a frame 402 wide and 324 tall is drawn
    /// 536 tall: 212 points of it can move
    private let frame = CGSize(width: 402, height: 324)
    private let drawn = CGSize(width: 402, height: 536)

    private func top(focalY: CGFloat, landing: CGFloat?) -> CGFloat {
        let offset = FocalFill.offset(drawn: drawn, frame: frame, focal: UnitPoint(x: 0.5, y: focalY), landing: landing)
        return offset.height + frame.height / 2 - drawn.height / 2
    }

    @Test func withoutALandingTheSubjectLandsAsFarDownAsItStands() {
        #expect(top(focalY: 0, landing: nil) == 0)
        #expect(top(focalY: 1, landing: nil) == frame.height - drawn.height)
        #expect(abs(top(focalY: 0.5, landing: nil) - (frame.height - drawn.height) / 2) < 0.001)
    }

    @Test func aLandingPutsTheSubjectThereWhereThePaintingAllows() {
        // A face 30% down lands 92 points into the frame
        let landing: CGFloat = 92 / 324
        let painted = top(focalY: 0.3, landing: landing)
        #expect(abs(painted + 0.3 * drawn.height - 92) < 0.001)
    }

    @Test func aLandingNeverShowsAnEdge() {
        // A face at the very top cannot come down 92 points: the painting's
        // top stays at the frame's
        #expect(top(focalY: 0.05, landing: 0.5) == 0)
        // Nor one at the foot go up past the painting's foot
        #expect(top(focalY: 0.98, landing: 0.1) == frame.height - drawn.height)
    }

    @Test func everyHeadPaintingHasAFace() {
        let hung = ["hour_morning", "joyful_annunciation", "hour_night", "easter_appears_to_mary"]
            + ChantLibraryData.feasts.compactMap(\.painting)
            + ChantLibraryData.weekdays.map(\.painting)
            + ConsecrationPhase.allCases.map(\.heroImageName)
        for name in Set(hung) {
            #expect(TabHeadPainting.faces[name] != nil, "\(name) has no face for the head")
        }
    }
}
