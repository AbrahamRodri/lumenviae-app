//
//  ScrollMotion.swift
//  app
//
//  How a page moves by itself, named once. A page that follows a voice,
//  or travels to a place, asks for one of these and never writes a
//  duration or an anchor of its own (`ScrollDriver` does the moving).
//  Values only; the maths is in `ScrollChase`.
//

import SwiftUI
import UIKit

/// Where the thing followed comes to rest in the page's window
nonisolated enum ScrollRest: Equatable {
    /// A page of prose: the paragraph being read, a third of the way down
    case reading
    case top, center, bottom

    /// How far down the window the place's top stands, as a share of the
    /// window's height
    var share: Double {
        switch self {
        case .reading: return 1.0 / 3
        case .top: return 0
        case .center: return 0.5
        case .bottom: return 1
        }
    }
}

/// Following a place that moves with a voice. The page chases it with a
/// spring that never bounces and keeps its speed from one target to the
/// next, and gives way to a finger at once. The Rosary player's words
/// get their own preset when they move onto the driver.
nonisolated struct ScrollFollow: Equatable {
    var rest: ScrollRest
    /// The spring's response, in seconds: how soon the page answers
    var response: Double
    /// How far ahead of the voice the page aims, in seconds, so a line has
    /// arrived as it is begun
    var lead: Double
    /// The fastest the page travels, in windows a second
    var maxSpeed: Double
    /// A place farther than this many windows away is reached at once,
    /// not travelled to
    var snapBeyond: Double
    /// How long after the finger and its coast the page goes back to the
    /// voice; nil waits to be asked
    var resumeAfter: Double?
    /// Whether a new line or paragraph ends that wait early
    var resumesOnNewUnit: Bool

    /// A page of prose read aloud: a meditation, a book. Abraham's
    /// choices (21 December 2026): the paragraph rests about a third of
    /// the way down; the page moves about a fifth of a second early, so a
    /// line is in place as it begins; after a touch it goes back to the
    /// voice by a timer, 4 seconds on a reading page, never because a new
    /// paragraph began; and it travels to anything within three windows.
    static let reading = ScrollFollow(
        rest: .reading, response: 0.9, lead: 0.2, maxSpeed: 2, snapBeyond: 3,
        resumeAfter: 4, resumesOnNewUnit: false)
}

/// One travel to a place. A touch ends it.
nonisolated struct ScrollGoTo: Equatable {
    var rest: ScrollRest
    var response: Double
    var snapBeyond: Double
    /// How long the travel takes where the system moves the page (a lazy
    /// list, reached by id: `ScrollViewProxy.go(to:)`)
    var duration: Double = 0.45
    /// Whether the page moves the moment it is asked, on the design
    /// system's ease-out, rather than easing in: a travel a tap asked for
    /// has to answer the finger, or the page seems to wait
    var leavesAtOnce = false

    /// A section of a long page: a part of the Mass, an hour, a shelf
    static let section = ScrollGoTo(rest: .top, response: 0.5, snapBeyond: 3)

    /// A section the reader tapped on a rail of the page's parts. The
    /// travel once eased in, so the page stood still a moment after the
    /// tap (Abraham, 22 Dec 2026: "flickers and for a bit then starts
    /// the scroll")
    static let chosenSection = ScrollGoTo(rest: .top, response: 0.5, snapBeyond: 3, leavesAtOnce: true)

    /// One thing in a list: a bookmark, a lesson's card
    static let item = ScrollGoTo(rest: .center, response: 0.45, snapBeyond: 3)

    /// Where the place comes to rest, as a ScrollView's anchor
    var anchor: UnitPoint { UnitPoint(x: 0.5, y: rest.share) }

    /// The travel's animation where the page is moved by a binding
    /// (`scrollPosition(id:)`), not a proxy: leaves as gently as it
    /// arrives, and nil with Reduce Motion, when the page is set there
    @MainActor var animation: Animation? {
        if UIAccessibility.isReduceMotionEnabled { return nil }
        return leavesAtOnce ? Motion.ease(duration) : Motion.travel(duration)
    }
}

extension ScrollViewProxy {

    /// One travel to an identified view, the same everywhere: a part of
    /// the Mass, an hour's section, a shelf, a lesson's part. For a list
    /// that is lazy, or a page with no driver; a page that has a
    /// `ScrollDriver` asks it instead. With Reduce Motion the page is set
    /// there. `anchor` is for the one place that must rest elsewhere (the
    /// last section of a leaf, by its foot).
    @MainActor func go(
        to id: some Hashable, _ how: ScrollGoTo = .section, anchor: UnitPoint? = nil,
        then: (() -> Void)? = nil
    ) {
        withAnimation(how.animation) {
            scrollTo(id, anchor: anchor ?? how.anchor)
        } completion: {
            then?()
        }
    }
}

/// Where a strip of names keeps its lit one: a reader's rail, a row of
/// tabs, a sheet's sections.
nonisolated enum ScrollStripRest: Equatable {
    /// Near the leading edge, so the names still to come show beside it:
    /// a rail that follows a page being read
    case leading
    /// In the middle: a row the reader chooses from
    case center

    var anchor: UnitPoint {
        switch self {
        case .leading: return UnitPoint(x: 0.22, y: 0.5)
        case .center: return .center
        }
    }
}

extension ScrollViewProxy {

    /// Brings a strip's lit name into view, the same glide on every
    /// strip: a spring with no bounce (`Motion.follow`), which keeps its
    /// speed when the lit name changes again mid-flight. With Reduce
    /// Motion the strip is set there.
    @MainActor func keepLit(_ id: some Hashable, at rest: ScrollStripRest = .center) {
        withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : Motion.follow) {
            scrollTo(id, anchor: rest.anchor)
        }
    }
}

/// A place in a driven page
nonisolated enum ScrollPlace: Equatable {
    case top
    /// A measured line or paragraph (`scrollUnit`), and how far through it
    /// the voice is, 0 to 1
    case unit(AnyHashable, progress: Double = 0)
}
