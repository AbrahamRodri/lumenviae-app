//
//  TabBarRowTests.swift
//  Lumen Viae
//
//  The bottom bar's row: five equal cells, so the icons are evenly spaced
//  whatever the labels' widths (`EvenTabRow`).
//

import CoreGraphics
import Testing

@testable import app

@Suite struct TabBarRowTests {

    @Test func theTabsStandTheSameDistanceApartAndFromEitherEdge() {
        let centres = EvenTabRow.centres(count: 5, in: 350)
        #expect(centres == [35, 105, 175, 245, 315])
        // The middle tab is on the bar's centre axis
        #expect(centres[2] == 175)
        // As far from the leading edge as from the trailing one
        #expect(centres[0] == 350 - centres[4])
    }

    @Test func noTabsNoCentres() {
        #expect(EvenTabRow.centres(count: 0, in: 350).isEmpty)
        #expect(EvenTabRow.neededWidth([], minimumGap: 8, edgeSpill: 10) == 0)
    }

    @Test func aRowNeedsRoomForItsWidestNeighbours() {
        // HOME, PRAYERS, ROUTINE, CHANT, CONSECRATE, roughly
        let widths: [CGFloat] = [32, 56, 56, 40, 80]
        // CHANT and CONSECRATE: half of each and the gap between centres
        #expect(EvenTabRow.neededWidth(widths, minimumGap: 8, edgeSpill: 10) == CGFloat(68 * 5))
    }

    @Test func anEndLabelMayHangOverItsCellOnlyByTheSpill() {
        // A long last label beside a short one: the edge decides
        let widths: [CGFloat] = [30, 30, 30, 10, 100]
        #expect(EvenTabRow.neededWidth(widths, minimumGap: 8, edgeSpill: 10) == CGFloat(80 * 5))
    }

    @Test func equalLabelsNeedTheirWidthAndTheGap() {
        #expect(EvenTabRow.neededWidth([50, 50, 50, 50, 50], minimumGap: 8, edgeSpill: 10) == CGFloat(58 * 5))
    }
}
