//
//  ScrollChaseTests.swift
//  Lumen Viae Tests
//
//  The maths of a page that moves by itself (`ScrollChase`, `ScrollYield`):
//  that it keeps its speed when the target changes, never bounces or
//  leaves the page, holds a steady pace behind a steady voice, stops with
//  it, reaches a far place at once, and gives the page to a finger and
//  takes it back by the rule.
//

import Foundation
import Testing

@testable import app

@MainActor
struct ScrollChaseTests {

    private let viewport = 600.0
    private let room = 4000.0

    /// Steps a chase for `seconds` toward a target that may move
    private func run(
        _ chase: inout ScrollChase, seconds: Double, dt: Double = 1.0 / 60, response: Double = 0.9,
        maxSpeed: Double = 2, snapBeyond: Double = 1.5, target: (Double) -> Double
    ) {
        var time = 0.0
        while time < seconds {
            _ = chase.step(
                toward: target(time), dt: dt, response: response, maxSpeed: maxSpeed,
                snapBeyond: snapBeyond, viewport: viewport, room: room)
            time += dt
        }
    }

    @Test("From rest it arrives without passing the target")
    func itNeverBounces() {
        var chase = ScrollChase(offset: 100, velocity: 0)
        var highest = 0.0
        for _ in 0..<600 {
            _ = chase.step(
                toward: 500, dt: 1.0 / 60, response: 0.9, maxSpeed: 2, snapBeyond: 1.5, viewport: viewport, room: room)
            highest = max(highest, chase.offset)
        }
        #expect(highest <= 500.0001)
        #expect(chase.offset == 500)
        #expect(chase.velocity == 0)
    }

    @Test("A target that changes bends the travel: the speed is kept, not started again")
    func itKeepsItsSpeedAcrossTargets() {
        var chase = ScrollChase(offset: 0, velocity: 0)
        run(&chase, seconds: 0.3) { _ in 400 }
        let before = chase.velocity
        #expect(before > 50)
        _ = chase.step(
            toward: 700, dt: 1.0 / 60, response: 0.9, maxSpeed: 2, snapBeyond: 1.5, viewport: viewport, room: room)
        // One frame later it still has its speed, and a little more toward the farther place: a new
        // animation would have begun again from none
        #expect(chase.velocity > before)
        #expect(chase.velocity < before + 300)
    }

    @Test("Behind a steadily moving target it holds that speed, response over pi behind")
    func itHoldsASteadyPace() {
        let speed = 15.0  // a long paragraph read down: points a second
        var chase = ScrollChase(offset: 1000, velocity: 0)
        run(&chase, seconds: 6) { 1000 + speed * $0 }
        #expect(abs(chase.velocity - speed) < speed * 0.02)
        let lag = (1000 + speed * 6) - chase.offset
        #expect(abs(lag - speed * 0.9 / Double.pi) < 0.5)
    }

    /// The driver's frame without the page: steps the chase and writes
    /// as the driver does, and gives back where the page was last set
    private func page(_ chase: inout ScrollChase, _ written: inout ScrollWritten, seconds: Double, target: (Double) -> Double)
        -> Double?
    {
        var time = 0.0
        while time < seconds {
            _ = chase.step(
                toward: target(time), dt: 1.0 / 60, response: 0.9, maxSpeed: 2, snapBeyond: 1.5,
                viewport: viewport, room: room)
            if written.needs(chase.offset) { written.wrote(chase.offset) }
            time += 1.0 / 60
        }
        return written.last
    }

    @Test("From rest, a target that creeps takes the page with it", arguments: [0.5, 3.6, 10, 14.9, 16])
    func aCreepingTargetIsFollowedFromRest(speed: Double) {
        var chase = ScrollChase(offset: 1000, velocity: 0)
        var written = ScrollWritten()
        written.wrote(1000)
        let set = page(&chase, &written, seconds: 2) { 1000 + speed * $0 }
        #expect(abs((set ?? 0) - (1000 + speed * 2)) < max(1, speed * 0.9 / Double.pi + 0.5))
    }

    @Test("After the voice stops and starts again, the page goes on with it")
    func itGoesOnAfterAStop() {
        var chase = ScrollChase(offset: 1000, velocity: 0)
        var written = ScrollWritten()
        _ = page(&chase, &written, seconds: 3) { 1000 + 3.6 * $0 }
        let paused = 1000 + 3.6 * 3
        _ = page(&chase, &written, seconds: 2) { _ in paused }
        #expect(abs((written.last ?? 0) - paused) < 0.2)
        let set = page(&chase, &written, seconds: 2) { paused + 3.6 * $0 }
        #expect(abs((set ?? 0) - (paused + 3.6 * 2)) < 1)
    }

    @Test("The page is set when it is a tenth of a point from the chase, and always after something else moved it")
    func whenThePageIsSet() {
        var written = ScrollWritten()
        #expect(written.needs(40))
        written.wrote(40)
        #expect(!written.needs(40.05))
        #expect(written.needs(40.1))
        written.forget()
        #expect(written.needs(40))
    }

    @Test("The path is the same at 60 and 120 frames a second, and with frames dropped")
    func theFrameRateDoesNotChangeThePath() {
        var sixty = ScrollChase(offset: 0, velocity: 0)
        var fast = ScrollChase(offset: 0, velocity: 0)
        var uneven = ScrollChase(offset: 0, velocity: 0)
        run(&sixty, seconds: 1, dt: 1.0 / 60) { _ in 300 }
        run(&fast, seconds: 1, dt: 1.0 / 120) { _ in 300 }
        var time = 0.0
        var frame = 0
        while time < 1 - 1e-9 {
            let dt = min(frame % 7 == 3 ? 3.0 / 60 : 1.0 / 60, 1 - time)
            _ = uneven.step(
                toward: 300, dt: dt, response: 0.9, maxSpeed: 2, snapBeyond: 1.5, viewport: viewport, room: room)
            time += dt
            frame += 1
        }
        #expect(abs(sixty.offset - fast.offset) < 0.5)
        #expect(abs(sixty.offset - uneven.offset) < 0.5)
    }

    @Test("When the voice stops, the page stops within its response and does not pass the place")
    func itStopsWithTheVoice() {
        var chase = ScrollChase(offset: 1000, velocity: 0)
        run(&chase, seconds: 4) { 1000 + 15 * $0 }
        let held = 1000 + 15 * 4.0
        var highest = chase.offset
        var steps = 0
        while chase.step(
            toward: held, dt: 1.0 / 60, response: 0.9, maxSpeed: 2, snapBeyond: 1.5, viewport: viewport, room: room)
            != .resting
        {
            highest = max(highest, chase.offset)
            steps += 1
            if steps > 600 { break }
        }
        #expect(Double(steps) / 60 < 1.5)
        #expect(highest <= held + 0.0001)
    }

    @Test("A place too far to travel to is reached at once")
    func aFarTargetSnaps() {
        var chase = ScrollChase(offset: 0, velocity: 40)
        let step = chase.step(
            toward: 2000, dt: 1.0 / 60, response: 0.9, maxSpeed: 2, snapBeyond: 1.5, viewport: viewport, room: room)
        #expect(step == .snapped)
        #expect(chase.offset == 2000)
        #expect(chase.velocity == 0)
    }

    @Test("The page never leaves what it can scroll, and never travels faster than its cap")
    func itStaysOnThePage() {
        var chase = ScrollChase(offset: 50, velocity: -4000)
        var lowest = chase.offset
        for _ in 0..<120 {
            _ = chase.step(
                toward: -300, dt: 1.0 / 60, response: 0.9, maxSpeed: 2, snapBeyond: 1.5, viewport: viewport, room: room)
            lowest = min(lowest, chase.offset)
        }
        #expect(lowest == 0)
        #expect(chase.offset == 0)
        #expect(chase.velocity == 0)

        var end = ScrollChase(offset: 3990, velocity: 0)
        run(&end, seconds: 3) { _ in 9000 }
        #expect(end.offset == room)

        var quick = ScrollChase(offset: 0, velocity: 0)
        var fastest = 0.0
        for _ in 0..<120 {
            _ = quick.step(
                toward: 800, dt: 1.0 / 60, response: 0.2, maxSpeed: 1, snapBeyond: 5, viewport: viewport, room: room)
            fastest = max(fastest, abs(quick.velocity))
        }
        #expect(fastest <= viewport + 0.0001)
        #expect(quick.offset <= 800.0001)
    }

    // MARK: - Where a place stands

    @Test("A unit rests with its top a share of the window down; a tall one is read down as the player's words are")
    func whereAUnitStands() {
        #expect(ScrollChase.target(unitTop: 900, unitHeight: 200, progress: 0.7, viewport: 600, restShare: 0.3) == 720)
        // Taller than the window: begins where it rests, ends with its foot above the fade
        let start = ScrollChase.target(unitTop: 900, unitHeight: 800, progress: 0, viewport: 600, restShare: 0.3)
        let end = ScrollChase.target(unitTop: 900, unitHeight: 800, progress: 1, viewport: 600, restShare: 0.3)
        #expect(start == 720)
        let foot: Double = 900 + 800 - end
        #expect(abs(foot - SimpleRosaryWords.tallLineFoot * 600) < 0.001)
    }

    @Test("With Reduce Motion a unit's progress moves in fiftieths")
    func reducedMotionSteps() {
        #expect(ScrollChase.steppedProgress(0.019) == 0)
        #expect(ScrollChase.steppedProgress(0.021) == 0.02)
        #expect(ScrollChase.steppedProgress(1.4) == 1)
        #expect(ScrollChase.steppedProgress(-1) == 0)
    }

    // MARK: - The finger

    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let rule = ScrollFollow.reading

    @Test("A touch takes the page at once; it goes back the rule's wait after the page comes to rest")
    func aTouchTakesThePage() {
        var yield = ScrollYield()
        #expect(yield.follows(at: start))
        yield.note(.touched, at: start, rule: rule)
        #expect(!yield.follows(at: start))
        yield.note(.released, at: start.addingTimeInterval(1), rule: rule)
        // Coasting: still the reader's, however long
        #expect(!yield.follows(at: start.addingTimeInterval(30)))
        yield.note(.cameToRest, at: start.addingTimeInterval(2), rule: rule)
        #expect(!yield.follows(at: start.addingTimeInterval(5.9)))
        #expect(yield.follows(at: start.addingTimeInterval(6)))
    }

    @Test("A new line ends the wait only where the rule says so, and never while the finger is down")
    func aNewUnitEndsTheWaitByRule() {
        var waits = ScrollYield()
        waits.note(.touched, at: start, rule: rule)
        waits.note(.cameToRest, at: start, rule: rule)
        waits.note(.newUnit, at: start.addingTimeInterval(1), rule: rule)
        #expect(!waits.follows(at: start.addingTimeInterval(1)))

        var quick = rule
        quick.resumesOnNewUnit = true
        var resumes = ScrollYield()
        resumes.note(.touched, at: start, rule: quick)
        resumes.note(.newUnit, at: start, rule: quick)
        #expect(!resumes.follows(at: start))
        resumes.note(.cameToRest, at: start, rule: quick)
        resumes.note(.newUnit, at: start.addingTimeInterval(1), rule: quick)
        #expect(resumes.follows(at: start.addingTimeInterval(1)))
    }

    @Test("With no wait in the rule the page stays the reader's until asked back")
    func askedBack() {
        var patient = rule
        patient.resumeAfter = nil
        var yield = ScrollYield()
        yield.note(.touched, at: start, rule: patient)
        yield.note(.cameToRest, at: start, rule: patient)
        #expect(!yield.follows(at: start.addingTimeInterval(3600)))
        yield.note(.tappedReturn, at: start.addingTimeInterval(3600), rule: patient)
        #expect(yield.follows(at: start.addingTimeInterval(3600)))
    }

    @Test("Where no touch is reported, a page found moved is the reader's, and each move starts the wait again")
    func aMovedPageIsTheReaders() {
        var yield = ScrollYield()
        yield.note(.movedBy(2), at: start, rule: rule)
        #expect(yield.follows(at: start))
        yield.note(.movedBy(-40), at: start, rule: rule)
        #expect(!yield.follows(at: start.addingTimeInterval(3.9)))
        yield.note(.movedBy(25), at: start.addingTimeInterval(3), rule: rule)
        #expect(!yield.follows(at: start.addingTimeInterval(6.9)))
        #expect(yield.follows(at: start.addingTimeInterval(7)))
    }

    // MARK: A move from rest

    @Test func theFirstFrameAfterIdlingIsChargedOneFrame() {
        // Idling, frames come a tenth of a second apart
        #expect(ScrollDriver.interval(from: 0, to: 0.1, idling: true) == 1.0 / 60)
        #expect(ScrollDriver.interval(from: 0, to: 0.1, idling: false) == 0.1)
        #expect(ScrollDriver.interval(from: nil, to: 10, idling: false) == 0)
        #expect(ScrollDriver.interval(from: 10, to: 14, idling: false) == 0.1, "a long gap is one frame")
    }

    @Test func aMoveFromRestBeginsSmall() {
        // The target leaves by more than a window's half while the link idles
        var chase = ScrollChase(offset: -24, velocity: 0)
        let dt = ScrollDriver.interval(from: 0, to: 0.1, idling: true)
        _ = chase.step(
            toward: 515, dt: dt, response: 0.9, maxSpeed: 2, snapBeyond: 3, viewport: 700, room: 3000)
        #expect(abs(chase.offset - -24) < 8, "it was 77 points when the idle interval was charged")
    }
}
