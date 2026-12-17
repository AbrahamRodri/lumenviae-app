//
//  RosaryLiveActivityTests.swift
//  Lumen Viae Tests
//
//  The Lock Screen Rosary: what it says at each step of a Rosary said
//  aloud, that it is changed only when a bead or a mystery changes, and
//  that it goes when the Rosary is finished or left, but not for a change
//  of voice. ActivityKit is stood in for; nothing is put up.
//

import Foundation
import Testing

@testable import app

@MainActor
@Suite(.serialized)
struct RosaryLiveActivityTests {

    private typealias State = RosaryActivityAttributes.ContentState

    private final class Presenter: RosaryActivityPresenter {
        var started: [State] = []
        var updates: [State] = []
        var ends = 0
        var prepared: [Set<String>] = []
        var allowed = true

        func start(_ attributes: RosaryActivityAttributes, state: State) -> Bool {
            guard allowed else { return false }
            started.append(state)
            return true
        }
        func update(_ state: State) { updates.append(state) }
        func endAll() { ends += 1 }
        func prepare(paintings: Set<String>) async { prepared.append(paintings) }
    }

    private let attributes = RosaryActivityAttributes(
        hailMarys: 10, link: "lumenviae://rosary/continue", continueWord: "Continue")

    private func segment(
        _ kind: SpokenSegment.Kind = .prayer("hail_mary"), phase: SpokenSegment.Phase = .decade,
        mystery: Int = 1, bead: Int, key: String = "joyful_2"
    ) -> SpokenSegment {
        SpokenSegment(kind: kind, phase: phase, mystery: mystery, bead: bead, mysteryKey: key, caption: "")
    }

    private func state(_ segment: SpokenSegment, hailMarys: Int = 10) -> State {
        .make(segment: segment, mysteryName: "The Visitation", painting: "joyful_visitation", hailMarys: hailMarys)
    }

    private func follow(_ activity: RosaryLiveActivity, _ state: State) {
        activity.follow(state, attributes: attributes, paintings: ["joyful_visitation"])
    }

    /// Lets the copying of the paintings, and what waits on it, run
    private func settle() async {
        for _ in 0..<20 { await Task.yield() }
    }

    // MARK: - What it says

    @Test func aHailMaryNamesItsMysteryAndItsPlace() {
        let shown = state(segment(bead: 6))
        #expect(shown.title == "The Visitation")
        #expect(shown.place.hasSuffix("2nd mystery"))
        #expect(shown.mysteryIndex == 1)
        #expect(shown.bead == 6)
        #expect(shown.beadLine == "6 of 10")
        #expect(shown.painting == "joyful_visitation")
    }

    @Test func theChapletCountsSorrowsInSevens() {
        let shown = state(segment(mystery: 2, bead: 7, key: "seven_sorrows_3"), hailMarys: 7)
        #expect(shown.place.hasSuffix("3rd sorrow"))
        #expect(shown.beadLine == "7 of 7")
        #expect(shown.decadeFraction(hailMarys: 7) == 1)
    }

    @Test func theOurFatherAndTheGloryBeHaveNoCount() {
        #expect(state(segment(.prayer("our_father"), bead: 0)).beadLine.isEmpty)
        let gloryBe = state(segment(.prayer("glory_be"), bead: 11))
        #expect(gloryBe.beadLine.isEmpty)
        #expect(gloryBe.decadeFraction(hailMarys: 10) == 1)
    }

    @Test func theOpeningAndClosingPrayersHaveNoMystery() {
        let opening = state(segment(phase: .opening, mystery: 0, bead: 0, key: "joyful_1"))
        let closing = state(segment(phase: .closing, mystery: 4, bead: 0, key: "joyful_5"))
        #expect(opening.title == "The Opening Prayers")
        #expect(closing.title == "The Closing Prayers")
        #expect(opening.mysteryIndex == nil && opening.bead == nil)
    }

    @Test func aWholeRosaryChangesItOncePerBead() {
        let script = SpokenRosaryScript.build(
            category: .joyful, mysteryKeys: (1...5).map { "joyful_\($0)" }, hailMarys: 10, style: .scriptural)
        let states = script.map { state($0) }
        let changes = zip(states, states.dropFirst()).filter { $0 != $1 }.count + 1
        // Each decade: the Our Father's bead, ten Hail Marys, the Glory
        // Be; and once each for the opening and the closing prayers
        #expect(changes == 5 * 12 + 2)
    }

    // MARK: - Its life

    @Test func itStartsOnceAndChangesOnlyWithTheBead() async {
        let presenter = Presenter()
        let activity = RosaryLiveActivity(presenter: presenter, grace: .milliseconds(10))
        follow(activity, state(segment(.announcement, bead: 0)))
        follow(activity, state(segment(.prayer("our_father"), bead: 0)))
        await settle()
        #expect(presenter.prepared == [["joyful_visitation"]])
        #expect(presenter.started.count == 1)
        #expect(presenter.updates.isEmpty)
        follow(activity, state(segment(.verse(1), bead: 1)))
        follow(activity, state(segment(bead: 1)))
        follow(activity, state(segment(bead: 2)))
        #expect(presenter.updates.map(\.bead) == [1, 2])
    }

    @Test func itOpensAtThePlaceReachedWhileThePaintingsWereCopied() async {
        let presenter = Presenter()
        let activity = RosaryLiveActivity(presenter: presenter)
        follow(activity, state(segment(bead: 1)))
        follow(activity, state(segment(bead: 2)))
        await settle()
        #expect(presenter.started.map(\.bead) == [2])
    }

    @Test func itGoesWhenTheRosaryIsFinished() async {
        let presenter = Presenter()
        let activity = RosaryLiveActivity(presenter: presenter)
        follow(activity, state(segment(bead: 1)))
        await settle()
        activity.finish()
        #expect(presenter.ends == 1)
        #expect(activity.shown == nil)
    }

    @Test func leavingEndsItAndAChangeOfVoiceDoesNot() async throws {
        let presenter = Presenter()
        let activity = RosaryLiveActivity(presenter: presenter, grace: .milliseconds(60))
        follow(activity, state(segment(bead: 1)))
        await settle()
        activity.stop()
        follow(activity, state(segment(bead: 1)))
        try await Task.sleep(for: .milliseconds(150))
        #expect(presenter.ends == 0, "The Rosary began again in another voice")
        activity.stop()
        try await Task.sleep(for: .milliseconds(150))
        #expect(presenter.ends == 1)
    }

    @Test func leftBeforeItWasUpItNeverIs() async {
        let presenter = Presenter()
        let activity = RosaryLiveActivity(presenter: presenter)
        follow(activity, state(segment(bead: 1)))
        activity.finish()
        await settle()
        #expect(presenter.started.isEmpty)
    }

    @Test func refusedItAsksAgainAtTheNextBead() async {
        let presenter = Presenter()
        presenter.allowed = false
        let activity = RosaryLiveActivity(presenter: presenter)
        follow(activity, state(segment(bead: 1)))
        await settle()
        presenter.allowed = true
        follow(activity, state(segment(bead: 2)))
        await settle()
        #expect(presenter.started.map(\.bead) == [2])
    }
}
