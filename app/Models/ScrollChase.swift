//
//  ScrollChase.swift
//  app
//
//  The maths of a page that moves by itself, with no view in it: where
//  the page should stand, how it gets there, and whose page it is while a
//  finger is on it. `ScrollDriver` steps these once a frame.
//

import Foundation

// MARK: - ScrollChase

/// A page's offset chasing a target. A critically damped spring, stepped
/// exactly for any frame length: it never bounces, and because its speed
/// is kept from one step to the next, a target that moves (the next line
/// lighting, a long paragraph being read down) bends the travel and
/// never restarts it. Chasing a target that moves steadily it settles to
/// that speed, `response / π` seconds behind.
nonisolated struct ScrollChase: Equatable {
    /// Where the page stands, in points from its top
    var offset: Double = 0
    /// Points a second
    var velocity: Double = 0

    enum Step: Equatable {
        case moved
        /// The target was too far to travel to: the page is there
        case snapped
        /// At the target and still
        case resting
    }

    /// Nearer than this, and slower than `restSpeed`, the page is there
    static let restDistance = 0.25
    static let restSpeed = 2.0

    /// One frame of `dt` seconds toward `target`. `room` is how far the
    /// page can scroll (content less window); the page never leaves
    /// `0...room`. `maxSpeed` and `snapBeyond` are in windows (`viewport`).
    mutating func step(
        toward target: Double, dt: Double, response: Double,
        maxSpeed: Double, snapBeyond: Double, viewport: Double, room: Double
    ) -> Step {
        let room = max(room, 0)
        let goal = min(max(target, 0), room)
        let away = offset - goal

        if abs(away) > snapBeyond * viewport {
            offset = goal
            velocity = 0
            return .snapped
        }
        if abs(away) < Self.restDistance, abs(velocity) < Self.restSpeed {
            offset = goal
            velocity = 0
            return .resting
        }
        guard dt > 0, response > 0 else { return .moved }

        // x'' = -2ωx' - ω²x, solved over dt
        let omega = 2 * Double.pi / response
        let decay = exp(-omega * dt)
        let pull = velocity + omega * away
        var next = (away + pull * dt) * decay
        var speed = (velocity - omega * pull * dt) * decay

        let cap = maxSpeed * viewport
        if cap > 0, abs(speed) > cap {
            speed = speed < 0 ? -cap : cap
            next = away + speed * dt
            // Held to the cap, it must not be carried past the target
            if (next > 0) != (away > 0) {
                next = 0
                speed = 0
            }
        }

        offset = goal + next
        velocity = speed
        if offset <= 0, velocity < 0 {
            offset = 0
            velocity = 0
        } else if offset >= room, velocity > 0 {
            offset = room
            velocity = 0
        }
        return .moved
    }

    // MARK: Where a place stands

    /// The offset that stands a measured unit where it rests: its top
    /// `restShare` of the window down. A unit taller than the window is
    /// read down by `progress` (`SimpleRosaryWords.tallLineTop`: it begins
    /// where a line rests and ends with its foot above the fade).
    static func target(
        unitTop: Double, unitHeight: Double, progress: Double,
        viewport: Double, restShare: Double
    ) -> Double {
        let rest = restShare * viewport
        guard unitHeight > viewport * Double(SimpleRosaryWords.tallLineShare) else { return unitTop - rest }
        let top = SimpleRosaryWords.tallLineTop(
            progress: progress, lineHeight: CGFloat(unitHeight), wordsHeight: CGFloat(viewport), restTop: CGFloat(rest))
        return unitTop - top
    }

    /// With Reduce Motion the page is set, not glided: a unit's progress
    /// in fiftieths, so a tall unit is set down in small steps and any
    /// other only as it begins
    static func steppedProgress(_ progress: Double) -> Double {
        (min(max(progress, 0), 1) * 50).rounded(.down) / 50
    }
}

// MARK: - ScrollWritten

/// Whether the page stands where the chase does. The page is set
/// whenever the two differ by a tenth of a point, whatever the step
/// reported: a target that creeps (a long paragraph read down at four
/// points a second) is met inside the rest zone on every frame, and a
/// page set only on a "moved" step would stand still under it.
nonisolated struct ScrollWritten: Equatable {
    private(set) var last: Double?

    static let grain = 0.1

    func needs(_ offset: Double) -> Bool {
        guard let last else { return true }
        return abs(offset - last) >= Self.grain
    }

    mutating func wrote(_ offset: Double) { last = offset }

    /// The page was moved by something else: the next offset is written
    mutating func forget() { last = nil }
}

// MARK: - ScrollYield

/// Whose page it is. A touch takes it from the voice at once; it goes
/// back when the page has come to rest and the rule's wait has passed, at
/// a new line where the rule says so, or when asked.
nonisolated struct ScrollYield: Equatable {

    enum Event: Equatable {
        /// A finger is on the page
        case touched
        /// The finger has lifted; the page may still be coasting
        case released
        /// The page has stopped moving
        case cameToRest
        /// The voice has begun a new line or paragraph
        case newUnit
        /// The reader asked to go back to the voice
        case tappedReturn
        /// The page stands this many points from where it was last set,
        /// with no touch reported: a hand moved it (the only sign of one
        /// before iOS 18)
        case movedBy(Double)
    }

    private enum State: Equatable {
        case following
        /// In the hand, or coasting from it
        case held
        /// Let go and at rest: the voice has it back at `until`, or never
        case waiting(until: Date?)
    }

    private var state: State = .following

    /// Farther than this from where the page was set, a hand moved it
    static let handDistance = 3.0

    mutating func note(_ event: Event, at date: Date, rule: ScrollFollow) {
        switch event {
        case .touched, .released:
            state = .held
        case .cameToRest:
            guard state == .held else { return }
            state = .waiting(until: rule.resumeAfter.map { date.addingTimeInterval($0) })
        case .movedBy(let distance):
            guard abs(distance) > Self.handDistance, state != .held else { return }
            // No touch was reported, so each move starts the wait again
            state = .waiting(until: rule.resumeAfter.map { date.addingTimeInterval($0) })
        case .newUnit:
            guard rule.resumesOnNewUnit, case .waiting = state else { return }
            state = .following
        case .tappedReturn:
            state = .following
        }
    }

    /// Whether the voice moves the page at `date`
    func follows(at date: Date) -> Bool {
        switch state {
        case .following: return true
        case .held: return false
        case .waiting(let until): return until.map { date >= $0 } ?? false
        }
    }

    /// Takes the page back once a wait has run out, so the next touch
    /// starts from following
    mutating func settle(at date: Date) {
        if case .waiting = state, follows(at: date) { state = .following }
    }
}
