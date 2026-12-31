//
//  WhatsNew.swift
//  Lumen Viae
//
//  What a version added, shown once to someone who knew the version
//  before it: after launch, on the home page, never over a prayer. A new
//  install never sees it — the introduction and the first-use tour meet
//  it instead — so the notes are only ever news. Every version's stay in
//  Help & About (`WhatsNewPage`).
//
//  To write the next version's notes, add a `WhatsNewRelease` to `all`,
//  newest first, whose `version` is the new MARKETING_VERSION exactly
//  ("4.1"). The rules (Abraham, 24 Dec 2026: "our current one is plain and
//  super wordy"; he chose "B, the 3 paintings"), held by
//  `WhatsNewNotesTests`:
//
//    - three things at most, the one that matters most first. What is
//      left out is in CHANGELOG.md and on the App Store
//    - each its own name in the app, a painting the app carries, and one
//      line of 40 characters at most that says what it is
//    - each a door straight to it
//
//  A version with no entry shows nothing, a point release included, and
//  its number is still recorded as seen. Someone who skips a version sees
//  only the notes of the one they arrive at.
//

import SwiftUI

// MARK: - WhatsNewItem

/// One thing a version added: its painting, its own name, one short line,
/// and the door straight to it.
struct WhatsNewItem: Identifiable {

    /// Where a card leads: a page, or one of the bar's tabs
    enum Door: Hashable {
        case page(AppRoute)
        case tab(AppTab)
    }

    let painting: String
    let focal: UnitPoint
    let title: String
    let detail: String
    let door: Door

    /// Each item opens its own place, so the place names it
    var id: Door { door }

    /// Whether what it opens is put away (`ArchivedPages`)
    var isArchived: Bool {
        guard case .page(let route) = door else { return false }
        return ArchivedPages.hides(route)
    }
}

extension AppRouter {
    /// Goes where one of What's New's cards leads
    func open(_ door: WhatsNewItem.Door) {
        switch door {
        case .page(let route): push(route)
        case .tab(let tab): switchTo(tab)
        }
    }
}

// MARK: - WhatsNewRelease

/// A version's notes. Few items, the app's own names, and no counts,
/// durations or praise.
struct WhatsNewRelease: Identifiable {

    /// The most a version may name, and the longest a line may run
    static let mostItems = 3
    static let longestDetail = 40

    let version: String
    let items: [WhatsNewItem]

    var id: String { version }

    static let all: [WhatsNewRelease] = [
        WhatsNewRelease(version: "4.7", items: [
            WhatsNewItem(
                painting: "glorious_pentecost",
                focal: UnitPoint(x: 0.5, y: 0.34),
                title: String(
                    localized: "Pray with Others",
                    comment: "What's New sheet: name of a 4.7 change, sending a link to a Rosary to pray together"
                ),
                detail: String(
                    localized: "One leads, the others follow live",
                    comment: "What's New sheet: the one short line under Pray with Others; 40 characters at most"
                ),
                // Today's mysteries: each Rosary's page has Pray with Others in
                // the menu of its share button
                door: .page(.meditationSelection(category: ScheduleService.categoryForToday()))
            ),
            WhatsNewItem(
                painting: "hour_morning",
                focal: UnitPoint(x: 0.5, y: 0.12),
                title: String(
                    localized: "Your Routine",
                    comment: "Routine tab: the page's title"
                ),
                detail: String(
                    localized: "Your day’s prayers in one place",
                    comment: "What's New sheet: the one short line under Your Routine, the tab with the day's times of prayer; 40 characters at most"
                ),
                door: .tab(.routine)
            ),
            WhatsNewItem(
                painting: PrayerBookPainting.intentions.resolvedAsset,
                focal: PrayerBookPainting.intentions.focal,
                title: String(
                    localized: "My Intentions",
                    comment: "Prayers tab and its page: the reader's private list of whom and what they pray for"
                ),
                detail: String(
                    localized: "Whom and what you pray for",
                    comment: "What's New sheet: the one short line under My Intentions; 40 characters at most"
                ),
                door: .page(.intentions)
            )
        ]),
        WhatsNewRelease(version: "4.6", items: [
            WhatsNewItem(
                painting: "psalm_king_david",
                focal: UnitPoint(x: 0.4, y: 0.22),
                title: String(
                    localized: "Music under the Rosary",
                    comment: "Settings, Voice & Music: over the choices of quiet music played beneath the Rosary said aloud"
                ),
                detail: String(
                    localized: "Quiet music beneath the prayers",
                    comment: "What's New sheet: the one short line under Music under the Rosary; 40 characters at most"
                ),
                door: .page(.settingsPage(.sound))
            ),
            WhatsNewItem(
                painting: "joyful_nativity",
                focal: UnitPoint(x: 0.35, y: 0.66),
                title: String(
                    localized: "The Nativity App Icon",
                    comment: "What's New in Help & About: name of a 4.6 change, an app icon with the Nativity on it"
                ),
                detail: String(
                    localized: "A new icon, chosen in Settings",
                    comment: "What's New sheet: the one short line under The Nativity App Icon; 40 characters at most"
                ),
                door: .page(.settingsPage(.appearance))
            )
        ]),
        WhatsNewRelease(version: "4.2", items: [
            WhatsNewItem(
                painting: "feast_our_lady_of_the_rosary",
                focal: UnitPoint(x: 0.45, y: 0.36),
                title: String(
                    localized: "A Simpler Rosary",
                    comment: "What's New sheet: name of a 4.2 change, the Rosary prayed on one simple screen"
                ),
                detail: String(
                    localized: "Every prayer aloud, on one screen",
                    comment: "What's New sheet: the one short line under A Simpler Rosary; 40 characters at most"
                ),
                door: .page(.meditationSelection(category: ScheduleService.categoryForToday()))
            ),
            WhatsNewItem(
                painting: "luminous_proclamation",
                focal: UnitPoint(x: 0.7, y: 0.25),
                title: String(
                    localized: "Lumen Viae in Spanish (beta)",
                    comment: "What's New sheet: name of a 4.2 change, the app in Spanish, as a beta"
                ),
                detail: String(
                    localized: "The screens, prayers and meditations",
                    comment: "What's New sheet: the one short line under Lumen Viae in Spanish (beta), what is in Spanish; 40 characters at most"
                ),
                // Settings' page where the App Language row stands
                door: .page(.settingsPage(.language))
            )
        ]),
        WhatsNewRelease(version: "4.1", items: [
            WhatsNewItem(
                painting: "saint_gertrude",
                focal: UnitPoint(x: 0.5, y: 0.22),
                title: String(
                    localized: "My Prayers",
                    comment: "What's New sheet: name of a new feature, My Prayers, the reader's own prayers and playlists"
                ),
                detail: String(
                    localized: "Your own prayers, in playlists",
                    comment: "What's New sheet: the one short line under My Prayers; 40 characters at most"
                ),
                door: .page(.myPrayers)
            )
        ]),
        WhatsNewRelease(version: "4.0", items: [
            WhatsNewItem(
                painting: "topic_first_prayers",
                focal: UnitPoint(x: 0.45, y: 0.3),
                title: String(
                    localized: "Prayers",
                    comment: "What's New sheet: name of a new feature, Prayers, the Prayer Book tab"
                ),
                detail: String(
                    localized: "The Church’s common prayers",
                    comment: "What's New sheet: the one short line under Prayers, the Prayer Book tab; 40 characters at most"
                ),
                door: .tab(.prayers)
            ),
            WhatsNewItem(
                painting: "saint_ambrose",
                focal: UnitPoint(x: 0.5, y: 0.3),
                title: String(
                    localized: "The Chant Library",
                    comment: "What's New sheet: name of a new feature, the Chant Library"
                ),
                detail: String(
                    localized: "Gregorian chant, with its score",
                    comment: "What's New sheet: the one short line under The Chant Library; 40 characters at most"
                ),
                door: .page(.chantLibrary)
            ),
            WhatsNewItem(
                painting: "mary_sistine_madonna",
                focal: UnitPoint(x: 0.48, y: 0.1),
                title: String(
                    localized: "The Audio Rosary",
                    comment: "What's New sheet: name of a new feature, the Audio Rosary, every prayer said aloud"
                ),
                detail: String(
                    localized: "Every prayer said aloud",
                    comment: "What's New sheet: the one short line under The Audio Rosary; 40 characters at most"
                ),
                // The form's name as the Rosary's own screens say it
                // (`ScripturalRosaryViewModel.displayName`), on today's mysteries
                door: .page(.rosaryAloud(ScheduleService.categoryForToday()))
            )
        ])
    ]

    /// Every version's notes, newest first, without a thing whose page is
    /// archived; a version left with none is left out
    static var shown: [WhatsNewRelease] {
        all.compactMap { release in
            let items = release.items.filter { !$0.isArchived }
            return items.isEmpty ? nil : WhatsNewRelease(version: release.version, items: items)
        }
    }

    static func release(for version: String) -> WhatsNewRelease? {
        shown.first { $0.version == version }
    }
}

// MARK: - WhatsNewStore

/// Whether this launch owes someone a version's notes, and the record that
/// it has paid them.
@Observable
final class WhatsNewStore {

    static let shared = WhatsNewStore()

    private static let lastVersionKey = "whatsNew.lastVersionSeen"

    /// The notes this launch owes, until they are shown
    private(set) var due: WhatsNewRelease?

    private init() {}

    /// Decided once, at launch, before the introduction can finish: an
    /// install that had not finished it by now is new, and its first
    /// version's notes are not news to it.
    func decideAtLaunch() {
        let defaults = UserDefaults.standard
        let current = Bundle.main.appVersion
        guard defaults.string(forKey: Self.lastVersionKey) != current else { return }

        guard defaults.bool(forKey: "hasSeenOnboarding"),
              let release = WhatsNewRelease.release(for: current) else {
            defaults.set(current, forKey: Self.lastVersionKey)
            return
        }
        due = release
    }

    /// Records the notes as seen the moment they are shown: once, whether
    /// or not they are read to the end.
    func markSeen() {
        guard let due else { return }
        UserDefaults.standard.set(due.version, forKey: Self.lastVersionKey)
        self.due = nil
    }
}
