//
//  Routine.swift
//  Lumen Viae
//
//  The reader's routine: the times of day they pray, and what they pray
//  at each. It took the Pray button's place (Abraham, 24 Dec 2026:
//  "instead of the pray button i want to switch it to routine").
//
//  Pure rules only. What was prayed is handed in, so the same rules serve
//  the Routine page, the Routine tab's dot and the tests. A prayer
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

        /// A kind a later build made is kept as the reader's own, not
        /// lost with the whole routine
        init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Kind(rawValue: raw) ?? .own
        }
    }

    var id: String
    var kind: Kind
    /// A name the reader gave it; nil keeps the kind's own
    var name: String?
    /// When it begins, in minutes after midnight
    var minutes: Int
    /// Its prayers, each an act's raw value
    var items: [String]
    /// The weekdays it is prayed on, as the calendar numbers them (1 is
    /// Sunday); nil is every day, as every routine kept before the
    /// reader could choose
    var days: [Int]? = nil
    /// Whether the phone reminds the reader at its hour; nil is no, as
    /// every routine kept before a time could remind (off until the
    /// reader turns it on: an update must not begin sending notifications
    /// nobody asked for)
    var remind: Bool? = nil

    var sendsReminder: Bool { remind ?? false }

    /// Whether the time belongs to a day of the week
    func falls(on weekday: Int) -> Bool {
        days.map { $0.contains(weekday) } ?? true
    }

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

    /// The times in the order of the clock, whatever order they were
    /// kept in; two at the same minute keep the order they were kept in
    var ordered: [RoutineTime] {
        times.enumerated()
            .sorted { ($0.element.minutes, $0.offset) < ($1.element.minutes, $1.offset) }
            .map(\.element)
    }

    /// The times of one day of the week, in the order of the clock; nil
    /// asks for every time
    func ordered(on weekday: Int?) -> [RoutineTime] {
        guard let weekday else { return ordered }
        return ordered.filter { $0.falls(on: weekday) }
    }
}

// MARK: - RoutineDay

/// Where a day of the routine stands at a moment: which time is open,
/// and what the page says of it.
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
    ///   - minutes: the clock, in minutes after the prayer day's
    ///     midnight (`RoutineClock.prayerMinutes`): past midnight and
    ///     before the day turns at four, more than a day's 1440
    ///   - weekday: the prayer day's day of the week, for the times kept
    ///     to some days only; nil shows every time
    init(routine: Routine, minutes: Int, weekday: Int? = nil, isPrayed: (RoutineTime) -> Bool) {
        let times = routine.ordered(on: weekday)
        let prayed = Set(times.filter(isPrayed).map(\.id))
        self.times = times
        self.prayed = prayed

        // The hour that has come: the last one begun. Before the first,
        // the first, which is then still to come. Of two times at that
        // hour, the first not prayed, in the order they were kept
        // A time with nothing in it yet is never the open one: it has
        // nothing to begin, and would hold the day at a stand
        let held = times.filter { !$0.items.isEmpty }
        let begun = held.last { $0.minutes <= minutes }?.minutes ?? held.first?.minutes
        let current = held.first { $0.minutes == begun && !prayed.contains($0.id) }

        if let current {
            openID = current.id
            moment = current.minutes <= minutes ? .now : .next
        } else if let later = held.first(where: { $0.minutes > minutes && !prayed.contains($0.id) }) {
            openID = later.id
            moment = .next
        } else {
            // Nothing ahead: a time left unprayed earlier stays a small tile,
            // unless all were prayed, and nothing is said of it either way
            openID = nil
            moment = .now
        }
    }
}

// MARK: - Reminders

/// One notification the routine asks the phone for: a time of day at its
/// hour, every day or on one day of the week.
nonisolated struct RoutineReminderSlot: Equatable, Sendable {
    let timeID: String
    /// As the calendar numbers it (1 is Sunday); nil is every day
    let weekday: Int?
    let minutes: Int

    /// The name its request stands under, so the next laying replaces it
    var identifier: String {
        "\(Routine.reminderPrefix)\(timeID).\(weekday ?? 0)"
    }
}

extension Routine {

    /// Every request of the routine's begins with this
    nonisolated static let reminderPrefix = "lumenviae.routine."

    /// The phone keeps 64 requests for an app, and the daily reminder,
    /// the Angelus bell, the novenas and an invitation have theirs
    nonisolated static let reminderLimit = 36

    /// What the phone is asked for: each time that reminds and holds a
    /// prayer, in the clock's order. A time kept every day is one
    /// request; a time kept on some days is one for each. Past the limit
    /// the later times go without, whole: never a time reminded on some
    /// of its days only. The weekday is the calendar's: a time set
    /// between midnight and four on chosen days rings on the calendar
    /// day, a day after the prayer day the page shows it on.
    func reminderSlots(limit: Int = Routine.reminderLimit) -> [RoutineReminderSlot] {
        var slots: [RoutineReminderSlot] = []
        for time in ordered where time.sendsReminder && !time.items.isEmpty {
            let own: [RoutineReminderSlot]
            if let days = time.days, Set(days).count < 7 {
                own = Set(days).filter { (1...7).contains($0) }.sorted()
                    .map { RoutineReminderSlot(timeID: time.id, weekday: $0, minutes: time.minutes) }
            } else {
                own = [RoutineReminderSlot(timeID: time.id, weekday: nil, minutes: time.minutes)]
            }
            guard slots.count + own.count <= limit else { break }
            slots += own
        }
        return slots
    }
}

// MARK: - Clock words

nonisolated enum RoutineClock {

    /// Minutes after midnight at an instant
    static func minutes(of date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    /// Minutes after the prayer day's own midnight. Past midnight and
    /// before the day turns at four the evening is not over: half past
    /// twelve is 1470, so an unprayed Night stays open, as every fact of
    /// what was prayed is read by the prayer day (`PrayerDay`)
    static func prayerMinutes(of date: Date, calendar: Calendar = .current) -> Int {
        let clock = minutes(of: date, calendar: calendar)
        return calendar.component(.hour, from: date) < PrayerDay.beginsAtHour ? 24 * 60 + clock : clock
    }

    /// The prayer day after this instant's, named by its calendar
    /// midnight: at half past twelve on Friday, Friday
    static func tomorrow(after date: Date, calendar: Calendar = .current) -> Date {
        PrayerDay.adding(days: 1, to: PrayerDay.day(of: date, calendar: calendar), calendar: calendar)
    }

    /// The prayer day's day of the week at an instant, as the calendar
    /// numbers it (1 is Sunday): at half past twelve on Friday morning,
    /// still Thursday's
    static func weekday(of date: Date, calendar: Calendar = .current) -> Int {
        calendar.component(.weekday, from: PrayerDay.day(of: date, calendar: calendar))
    }

    /// The day of the week of the prayer day after this instant's
    static func weekdayTomorrow(after date: Date, calendar: Calendar = .current) -> Int {
        // `tomorrow` is a calendar midnight, which `weekday(of:)` would
        // read as the night before
        calendar.component(.weekday, from: tomorrow(after: date, calendar: calendar))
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
