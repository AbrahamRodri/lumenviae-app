//
//  Routine.swift
//  Lumen Viae
//
//  The reader's routine: the times of day they pray, and what they pray
//  at each. It took the Pray button's place (Abraham, 24 Dec 2026:
//  "instead of the pray button i want to switch it to routine").
//
//  Pure rules only. What was prayed is handed in, so the same rules serve
//  the Routine page, the pill above the tab bar and the tests. A prayer
//  is kept by its act's raw value (`PrayerShortcut`), as the Pray button
//  kept its tray, so a value this build does not know is dropped.
//
//  Never a duration, a tally or a missed day: a time gone by is simply
//  not the open one any more.
//

import Foundation

// MARK: - RoutineTime

/// One time of day and its prayers, in order.
nonisolated struct RoutineTime: Codable, Equatable, Identifiable, Sendable {

    /// The four the routine begins with. A time made by the reader later
    /// is `own`, and wears its own name.
    enum Kind: String, Codable, Sendable {
        case morning, noon, evening, night, own
    }

    var id: String
    var kind: Kind
    /// A name the reader gave it; nil keeps the kind's own
    var name: String?
    /// When it begins, in minutes after midnight
    var minutes: Int
    /// Its prayers, each an act's raw value
    var items: [String]

    /// The time's glyph: the signs every phone already uses for the
    /// parts of a day (Abraham, 24 Dec 2026: "copy what peope use
    /// already and standard"). The rooster, bell, beads and lamp drawn
    /// first belong to the prayers, not to the hours.
    var glyph: String {
        switch kind {
        case .morning: return "ph-sun-horizon"
        case .noon: return "ph-sun"
        case .evening: return "ph-moon"
        case .night: return "ph-moon-stars"
        case .own: return "ph-clock-clockwise"
        }
    }
}

// MARK: - Routine

nonisolated struct Routine: Codable, Equatable, Sendable {

    var times: [RoutineTime]

    /// What everyone begins with: the day's own prayers at their hours
    static let starter = Routine(times: [
        RoutineTime(id: "morning", kind: .morning, name: nil, minutes: 6 * 60 + 30, items: ["morning_prayers", "mass"]),
        RoutineTime(id: "noon", kind: .noon, name: nil, minutes: 12 * 60, items: ["angelus"]),
        RoutineTime(id: "evening", kind: .evening, name: nil, minutes: 19 * 60, items: ["todays_rosary"]),
        RoutineTime(id: "night", kind: .night, name: nil, minutes: 21 * 60 + 30, items: ["night_prayers"]),
    ])

    /// The times in the order of the clock, whatever order they were kept in
    var ordered: [RoutineTime] {
        times.sorted { $0.minutes < $1.minutes }
    }
}

// MARK: - RoutineDay

/// Where a day of the routine stands at a moment: which time is open,
/// and what the page and the pill say of it.
nonisolated struct RoutineDay: Equatable, Sendable {

    /// What the open time is to the clock
    enum Moment: Equatable, Sendable {
        /// Its hour has come
        case now
        /// It begins later today
        case next
    }

    /// The times of the day, in the clock's order
    let times: [RoutineTime]
    /// The ids of the times wholly prayed, as far as the app can know
    let prayed: Set<String>
    /// The time that stands open, nil once every time is prayed
    let openID: String?
    let moment: Moment

    var open: RoutineTime? { times.first { $0.id == openID } }

    /// Every time prayed: the page shows tomorrow's first below
    var isPrayed: Bool { openID == nil && !times.isEmpty }

    /// - Parameters:
    ///   - isPrayed: whether a time is wholly prayed, as far as the app
    ///     can know; a time of prayers it cannot see is never prayed
    ///   - minutes: the clock, in minutes after midnight
    init(routine: Routine, minutes: Int, isPrayed: (RoutineTime) -> Bool) {
        let times = routine.ordered
        let prayed = Set(times.filter(isPrayed).map(\.id))
        self.times = times
        self.prayed = prayed

        // The time whose hour it is: the last one begun. Before the
        // first, the first, which is then still to come
        let current = times.last { $0.minutes <= minutes } ?? times.first

        if let current, !prayed.contains(current.id) {
            openID = current.id
            moment = current.minutes <= minutes ? .now : .next
        } else if let later = times.first(where: { $0.minutes > minutes && !prayed.contains($0.id) }) {
            openID = later.id
            moment = .next
        } else {
            // Nothing ahead: a time left unprayed earlier stays a strip,
            // unless all were prayed, and nothing is said of it either way
            openID = nil
            moment = .now
        }
    }

    /// The first prayer of a time the app does not know was prayed
    static func firstOpen(in time: RoutineTime, isPrayed: (String) -> Bool) -> String? {
        time.items.first { !isPrayed($0) } ?? time.items.first
    }
}

// MARK: - Clock words

nonisolated enum RoutineClock {

    /// Minutes after midnight at an instant
    static func minutes(of date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    /// "7:00 PM", in the reader's own way of writing the hour
    static func words(minutes: Int, on day: Date = Date(), calendar: Calendar = .current) -> String {
        let start = calendar.startOfDay(for: day)
        let date = calendar.date(byAdding: .minute, value: minutes, to: start) ?? start
        return date.formatted(date: .omitted, time: .shortened)
    }

    /// A debug build can be shown the routine at another hour, for
    /// screenshots: SIMCTL_CHILD_LUMEN_VIAE_ROUTINE_HOUR=19:30 xcrun
    /// simctl launch … Nil in a release build, or with no hour given.
    static var debugNow: Date? {
        #if DEBUG
        guard let value = ProcessInfo.processInfo.environment["LUMEN_VIAE_ROUTINE_HOUR"] else { return nil }
        let parts = value.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        let start = Calendar.current.startOfDay(for: Date())
        return Calendar.current.date(byAdding: .minute, value: parts[0] * 60 + parts[1], to: start)
        #else
        return nil
        #endif
    }
}
