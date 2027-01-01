//
//  ChantSetPlayerSnapshotTests.swift
//  appTests
//
//  The player a set of chants is carried through in: a chant of a short
//  set, one of a decade's Ave Marias in the Sung Rosary, a silence of the
//  reader's own, and the list of the set. The player cannot be made to
//  sing in a test, so the set and its place are handed to the page, and
//  the transport is drawn at rest.
//

import SwiftUI
import Testing

@testable import app

@Suite(
    "Chant set player snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct ChantSetPlayerSnapshotTests {

    init() async {
        ScoreFixtures.install()
        await ScreenSnapshot.preloadPaintings()
    }

    private func occasion(_ id: String, at index: Int) -> ChantQueue {
        ChantQueue.occasion(ChantOccasion.occasion(id)!).at(index)
    }

    @Test func aChantOfAShortSet() async {
        let queue = occasion("benediction", at: 1)
        if let score = queue.entry?.chant?.score.first { _ = await ChantScoreStore.shared.load(score) }
        ScreenSnapshot.assertScreen(ChantSetPlayer(drawn: queue) {}, named: "chant-set-player")
    }

    /// The third Ave Maria of the first decade
    @Test func oneOfADecade() async throws {
        let rosary = occasion("sung_rosary", at: 0)
        let ten = try #require(rosary.runs.first { $0.count == 10 })
        let queue = rosary.at(ten.first + 2)
        if let score = queue.entry?.chant?.score.first { _ = await ChantScoreStore.shared.load(score) }
        ScreenSnapshot.assertScreen(ChantSetPlayer(drawn: queue) {}, named: "chant-set-player-decade")
    }

    @Test func aSilence() {
        let set = ChantSet(name: "Thursday holy hour", items: [
            ChantSet.Item(kind: .chant(id: "adoro_te", times: 1)),
            ChantSet.Item(kind: .pause(note: "Silent prayer", seconds: 300)),
            ChantSet.Item(kind: .chant(id: "ave_verum", times: 1))
        ])
        ScreenSnapshot.assertScreen(
            ChantSetPlayer(drawn: ChantQueue.set(set).at(1)) {}, named: "chant-set-player-silence")
    }

    @Test func theList() {
        ScreenSnapshot.assertScreen(
            ChantSetListSheet(queue: occasion("sung_rosary", at: 3), goingOn: true) { _ in },
            named: "chant-set-player-list")
    }
}
