//
//  ChantPageTests.swift
//  appTests
//
//  A chant's own page: Learn's words for each place a learner can stand,
//  the tools capsule's tools, what the ⋯ menu offers, and the score's
//  window: the rows it shows and the row each line is sung from.
//

import CoreGraphics
import Testing
import UIKit

@testable import app

@Suite("Chant page")
struct ChantPageTests {

    @Test func learnWordsForEachPlace() {
        let notBegun = ChantView.learnWords(learned: false, step: nil)
        #expect(notBegun.title == "Learn this chant")
        #expect(notBegun.note == "Four steps: listen, read along, sing along, on your own")

        let underWay = ChantView.learnWords(learned: false, step: .readAlong)
        #expect(underWay.title == "Continue learning")
        #expect(underWay.note == "Step 2 of 4 · Read along")

        // Learned outranks a step left behind
        let learned = ChantView.learnWords(learned: true, step: .singAlong)
        #expect(learned.title == "Practice again")
        #expect(learned.note == "Learned")
    }

    @Test func takeTurnsOnlyForTimedChants() throws {
        let timed = try #require(ChantCatalog.chant("salve_regina_simple"))
        #expect(timed.hasLines)
        #expect(ArchivedPages.chantLearning && ArchivedPages.chantSleepTimer)
        // The sleep timer and Learn are put away (17 Dec 2026)
        #expect(NowPlayingTools.tools(for: timed) == [.again, .speed, .takeTurns])

        var untimed = timed
        untimed.lines = []
        #expect(NowPlayingTools.tools(for: untimed) == [.again, .speed])
    }

    @Test func takeTurnsWearsTheCapWhileLearnIsPutAway() {
        #expect(NowPlayingTools.takeTurnsGlyph == "ph-graduation-cap")
    }

    @Test func theMoreMenuIsTheFavouriteASetAndTheWords() {
        // Stop Learning stays out while learning is put away
        #expect(ChantView.MoreItem.items(stepUnderWay: false) == [.favourite, .addToSet, .words])
        #expect(ChantView.MoreItem.items(stepUnderWay: true) == [.favourite, .addToSet, .words])
    }

    // MARK: The score sideways

    @Test func sidewaysShowsOneWholeRow() throws {
        let ends: [CGFloat] = [0.3, 0.6, 1]
        #expect(ChantScoreWindow.row(ends: ends, system: 0, partHeight: 200) == ChantScoreWindow(top: 0, height: 60))
        let second = try #require(ChantScoreWindow.row(ends: ends, system: 1, partHeight: 200))
        #expect(abs(second.top - 60) < 0.001 && abs(second.height - 60) < 0.001)
        // A row past the last is the last
        let last = try #require(ChantScoreWindow.row(ends: ends, system: 7, partHeight: 200))
        #expect(abs(last.top - 120) < 0.001 && abs(last.height - 80) < 0.001)
        #expect(ChantScoreWindow.row(ends: [], system: 0, partHeight: 200) == nil)
        #expect(abs(ChantScoreWindow.rowShare(ends: ends, system: 2) - 0.4) < 0.001)
        #expect(ChantScoreWindow.rowShare(ends: [], system: 0) == 1)
    }

    @Test func sidewaysShowsTheRowAndTheNext() throws {
        let ends: [CGFloat] = [0.3, 0.6, 1]
        let first = try #require(ChantScoreWindow.rowAndNext(ends: ends, system: 0, partHeight: 200))
        #expect(first.rows == 2 && abs(first.window.top) < 0.001 && abs(first.window.height - 120) < 0.001)
        // The last row has no next
        let last = try #require(ChantScoreWindow.rowAndNext(ends: ends, system: 2, partHeight: 200))
        #expect(last.rows == 1 && abs(last.window.top - 120) < 0.001 && abs(last.window.height - 80) < 0.001)
        #expect(abs(ChantScoreWindow.rowsShare(ends: ends, system: 1, count: 2) - 0.7) < 0.001)
        #expect(abs(ChantScoreWindow.rowsShare(ends: ends, system: 2, count: 2) - 0.4) < 0.001)
        #expect(ChantScoreWindow.rowAndNext(ends: [], system: 0, partHeight: 200) == nil)
    }

    @Test func sidewaysKeepsOneWindowForThePart() {
        // Rows 0.3, 0.3, 0.4: pairs 0.6 and 0.7, the usual pair the taller
        #expect(abs(ChantScoreWindow.sidewaysShare(ends: [0.3, 0.6, 1]) - 0.7) < 0.001)
        // A row taller than the usual pair still shows whole
        #expect(abs(ChantScoreWindow.sidewaysShare(ends: [0.1, 0.2, 0.3, 0.4, 0.5, 1]) - 0.5) < 0.001)
        #expect(abs(ChantScoreWindow.sidewaysShare(ends: [1]) - 1) < 0.001)
        #expect(ChantScoreWindow.sidewaysShare(ends: []) == 1)
    }

    @Test func thePhonesSideTurnsTheScore() {
        #expect(ChantSideways.from(.landscapeLeft, current: nil) == .left)
        #expect(ChantSideways.from(.landscapeRight, current: .left) == .right)
        #expect(ChantSideways.from(.portrait, current: .left) == nil)
        // Lying flat says nothing of a side
        #expect(ChantSideways.from(.faceUp, current: .right) == .right)
        #expect(ChantSideways.left.degrees == 90 && ChantSideways.right.degrees == -90)
    }

    // MARK: The score's window

    /// Three staves of 60 points and a short row of words, on a part 200 tall
    private let ends: [CGFloat] = [0.3, 0.6, 0.9, 1.0]

    private func near(_ window: ChantScoreWindow?, top: CGFloat, height: CGFloat) -> Bool {
        guard let window else { return false }
        return abs(window.top - top) < 0.001 && abs(window.height - height) < 0.001
    }

    /// The title stands lower on a tall phone and never above the bar on a
    /// short one, so the page under it has its room
    @Test func theTitleStandsWhereThePagesHeightLeavesRoom() {
        #expect(ChantView.titleTop(pageHeight: 667) == 107)
        #expect(ChantView.titleTop(pageHeight: 568) == 96)
        #expect(ChantView.titleTop(pageHeight: 874) == 240)
        #expect(ChantView.titleTop(pageHeight: nil) == 200)
    }

    @Test func theWindowShowsWholeRowsFromTheRowSung() {
        let room = ChantScoreWindow.room(ends: ends, partHeight: 200, limit: 132)
        #expect(abs(room - 122) < 0.001)

        // Two staves fit; the third would be cut, so it waits
        #expect(near(ChantScoreWindow.over(ends: ends, system: 0, partHeight: 200, room: room), top: 0, height: 120))
        // The last stave brings the row of words under it, which fits
        #expect(near(ChantScoreWindow.over(ends: ends, system: 2, partHeight: 200, room: room), top: 120, height: 80))
    }

    @Test func theWindowIsNeverTallerThanItsLimit() {
        #expect(ChantScoreWindow.room(ends: ends, partHeight: 400, limit: 132) == 132)
        // A row taller than the room is shown from its top and cut
        #expect(near(ChantScoreWindow.over(ends: ends, system: 1, partHeight: 400, room: 100), top: 120, height: 100))
    }

    @Test func aPartWithoutRowsHasNoWindow() {
        #expect(ChantScoreWindow.over(ends: [], system: 0, partHeight: 200, room: 132) == nil)
        #expect(ChantScoreWindow.room(ends: [], partHeight: 200, limit: 132) == 132)
        // A row past the last is the last
        #expect(near(ChantScoreWindow.over(ends: ends, system: 9, partHeight: 200, room: 132), top: 180, height: 20))
    }

    // MARK: The row a line is sung from

    @Test func aLineEngravedNowhereKeepsTheRowBeforeIt() throws {
        var chant = try #require(ChantCatalog.chant("salve_regina_simple"))
        chant.lines = [
            ChantLine(latin: "a", english: "a", start: 0, end: 1, part: 0, system: 0),
            ChantLine(latin: "b", english: "b", start: 1, end: 2, part: 0, system: 2),
            ChantLine(latin: "c", english: "c", start: 2, end: 3),
            ChantLine(latin: "d", english: "d", start: 3, end: 4, part: 1),
            ChantLine(latin: "e", english: "e", start: 4, end: 5, part: 1, system: 1)
        ]
        #expect(chant.scorePlace(atLine: nil) == ChantScorePlace(part: 0, system: 0))
        #expect(chant.scorePlace(atLine: 1) == ChantScorePlace(part: 0, system: 2))
        #expect(chant.scorePlace(atLine: 2) == ChantScorePlace(part: 0, system: 2))
        // A new part with no row of its own opens at its top
        #expect(chant.scorePlace(atLine: 3) == ChantScorePlace(part: 1, system: 0))
        #expect(chant.scorePlace(atLine: 4) == ChantScorePlace(part: 1, system: 1))
        #expect(chant.scorePlace(atLine: 99) == ChantScorePlace(part: 0, system: 0))
    }

    @Test func theBundledLibraryPlacesItsLinesOnRowsItsScoresHave() {
        for chant in ChantCatalog.all {
            for line in chant.lines {
                guard let system = line.system else { continue }
                let part = line.part ?? -1
                #expect(chant.score.indices.contains(part), "\(chant.id): a placed line names its part")
                if chant.score.indices.contains(part) {
                    #expect(chant.score[part].systemEnds.indices.contains(system), "\(chant.id): \(line.latin)")
                }
            }
        }
        let adoremus = ChantCatalog.chant("adoremus")
        // Sung once through, from its refrain cut to the one row it stands on
        #expect(adoremus?.score.first?.systemEnds == [1.0])
        #expect(adoremus?.lines.map(\.system) == [0, 0, 0, 0])
        let daPacem = ChantCatalog.chant("da_pacem")
        #expect(daPacem?.score.first?.systemEnds.count == 2)
        #expect(daPacem?.lines.map(\.system) == [0, 0, 0, 1, 1])
    }
}
