//
//  ArchivedPages.swift
//  Lumen Viae
//
//  Pages put away until they are ready. Their views, data and routes stay
//  in the app; every door to them asks here first and stands down, so no
//  surface shows a dead link or a gap where a door was.
//
//  To bring a page back, take its route out of `routes`.
//
//  The Chapel tab is archived the same way, by one switch: `chapel`.
//  While it is on, the Chant tab stands in the Chapel's place in the bar
//  and every door that asked for the Chapel opens Chant instead. Its
//  view, tiles and saved layout stay as they were.
//

import Foundation

enum ArchivedPages {

    /// Whether the Chapel tab is put away. Set it false to bring the
    /// Chapel back to the bar in Chant's place.
    static let chapel = true

    /// Whether learning a chant by heart is put away (Abraham, 17 Dec
    /// 2026: "get rid of sleep time chant and the learning part archive
    /// it however make the back and fourth the learning logo for now"):
    /// the chant page's Learn, the Learned tile and shelf, and Stop
    /// Learning. `ChantPracticeView` and what `ChantShelfStore` keeps of
    /// it stay. Set it false to bring it back, and give Take turns its
    /// two arrows again, since the cap is Learn's.
    static let chantLearning = true

    /// Whether the chant page's sleep timer is put away (the same day).
    /// `ChantSleepSheet` and the player's timer stay.
    static let chantSleepTimer = true

    /// The archived pages. Remove a route to bring its page back.
    static let routes: Set<AppRoute> = [
        .trueDevotion,  // The Devotion in Summary (the book itself stays)
        .scripture,  // In Scripture
        .marianLibrary,  // The Marian Library
        .carloAcutis,  // St. Carlo Acutis
        .howToPray,  // How to Pray, with its three lessons (Nov 2026)
    ]

    /// Whether a route leads into an archived page: the page itself, a
    /// passage of In Scripture, a lesson of How to Pray, or a reading on
    /// one of its shelves
    static func hides(_ route: AppRoute?) -> Bool {
        guard let route else { return false }
        switch route {
        case .mysteryInScripture:
            return routes.contains(.scripture)
        case .rosaryLesson:
            return routes.contains(.howToPray)
        case .libraryReading(let id):
            guard let shelf = LibraryReadings.locate(id: id)?.section else { return false }
            return hides(shelf: shelf)
        default:
            return routes.contains(route)
        }
    }

    /// Whether a shelf of readings belongs to an archived page
    static func hides(shelf: ReadingShelf) -> Bool {
        guard let page = LibraryReadings.page(of: shelf) else { return false }
        return routes.contains(page)
    }

    /// Whether a reading's door leads into an archived page
    static func hides(_ door: ReadingDoor) -> Bool {
        if case .page(let route, _, _, _) = door { return hides(route) }
        return false
    }
}
