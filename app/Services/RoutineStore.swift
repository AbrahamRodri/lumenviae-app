//
//  RoutineStore.swift
//  Lumen Viae
//
//  Keeps the reader's routine on the device, and reads a day of it
//  against what the app knows was prayed. Nothing here is sent anywhere.
//

import SwiftData
import SwiftUI

// MARK: - RoutineStore

@Observable
final class RoutineStore {

    static let shared = RoutineStore(laysReminders: true)

    private static let key = "routine.v1"
    private static let remindersKey = "routine.reminders"

    private let defaults: UserDefaults

    /// The routine, kept as it changes
    var routine: Routine {
        didSet {
            guard routine != oldValue, let data = try? JSONEncoder().encode(routine) else { return }
            defaults.set(data, forKey: Self.key)
            layReminders()
        }
    }

    /// The one switch over every time's reminder (Settings, Reminders).
    /// On from the first: a time reminds only once the reader turns its
    /// own switch on, so nothing is sent until then.
    var remindersEnabled: Bool {
        didSet {
            guard remindersEnabled != oldValue else { return }
            defaults.set(remindersEnabled, forKey: Self.remindersKey)
            layReminders()
        }
    }

    /// The phone refused when a reminder was asked for
    private(set) var remindersDenied = false

    /// The time whose reminder was tapped: ContentView turns to the
    /// Routine tab, and the page opens that time and clears this
    var requested: String?

    /// Whether this store lays the phone's requests: the app's own does,
    /// a test's or a snapshot's never
    private let laysReminders: Bool

    @ObservationIgnored private var laying: Task<Void, Never>?

    /// Lays the routine's reminders again, the last asked for winning.
    /// Never prompts.
    func layReminders() {
        guard laysReminders else { return }
        let routine = routine
        let enabled = remindersEnabled
        // One after another: a laying under way finishes before the
        // next begins, so an older one never takes down or adds after a
        // newer one read what stands
        let earlier = laying
        laying = Task {
            await earlier?.value
            await RoutineReminder.lay(routine, enabled: enabled)
        }
    }

    /// The app came forward: notifications may have been allowed or
    /// refused in the iPhone's Settings meanwhile. Never prompts.
    func refreshReminders() {
        guard laysReminders else { return }
        Task {
            let refused = await RoutineReminder.isRefused()
            if remindersDenied != refused { remindersDenied = refused }
        }
        layReminders()
    }

    /// A time's reminder turned on by the reader: the phone is asked
    /// once, where they can see what for. False when it refuses.
    func askToRemind() async -> Bool {
        let allowed = await RoutineReminder.ask()
        remindersDenied = !allowed
        return allowed
    }

    init(defaults: UserDefaults = .standard, laysReminders: Bool = false) {
        self.defaults = defaults
        self.laysReminders = laysReminders
        remindersEnabled = defaults.object(forKey: Self.remindersKey) as? Bool ?? true
        if let data = defaults.data(forKey: Self.key),
           let kept = try? JSONDecoder().decode(Routine.self, from: data), !kept.times.isEmpty {
            routine = kept
        } else {
            routine = .starter
        }
    }
}

// MARK: - RoutinePrayer

/// One prayer of a time of day as the page draws it: its painting, its
/// name, the small capitals under it, and whether the app knows it prayed.
struct RoutinePrayer: Identifiable, Equatable {
    let act: PrayerShortcut
    let title: String
    let painting: String
    let focal: UnitPoint
    /// "DAY 4 OF 33", or where an unfinished Rosary stopped
    var fact: String?
    /// Nil where the app cannot see the prayer prayed (the Mass, the Hours)
    var isPrayed: Bool?
    /// A Rosary of this act left off today
    var stoppedAt: String?

    var id: String { act.rawValue }
}

// MARK: - RoutineFacts

/// What the app knows of today, read once for a drawing of the routine.
struct RoutineFacts {

    var now: Date = PrayerDay.now
    /// The mysteries of each Rosary that reached its Amen this prayer
    /// day, as `PrayerSession.categoryRaw` keeps them
    var rosariesToday: [String] = []
    /// The preparation under way, or one made today
    var consecration: ConsecrationProgress?
    var book: PrayerBookStore = .shared
    var resume: PrayerResumeService = .shared
    /// Today's mysteries; the schedule's own unless a snapshot names them
    var mysteries: MysteryCategory?

    // MARK: A time's prayers

    /// A time's prayers as they stand today. A Consecration under way
    /// stands first in the day's first time of its own accord.
    func prayers(of time: RoutineTime, in routine: Routine) -> [RoutinePrayer] {
        var acts = PrayerShortcut.decode(time.items)
        if time.id == routine.ordered(on: RoutineClock.weekday(of: now)).first?.id, consecrationIsUnderWay, !acts.contains(.consecration) {
            acts.insert(.consecration, at: 0)
        }
        return acts.map(prayer)
    }

    private var consecrationIsUnderWay: Bool {
        guard let consecration else { return false }
        return !consecration.isCompleted && consecration.hasBegun(asOf: now)
    }

    private func prayer(_ act: PrayerShortcut) -> RoutinePrayer {
        switch act {
        case .todaysRosary, .chooseMeditation, .scripturalRosary, .rosaryAloud, .sevenSorrows:
            let mysteries: MysteryCategory = act == .sevenSorrows ? .sevenSorrows : (self.mysteries ?? ScheduleService.categoryForToday())
            let session = resume.continuation(for: act, now: now)
            return RoutinePrayer(
                act: act,
                title: act.actName,
                painting: mysteries.cardImageName,
                focal: UnitPoint(x: 0.5, y: 0.3),
                fact: nil,
                isPrayed: act == .chooseMeditation ? nil : Self.rosaryIsPrayed(act, among: rosariesToday),
                stoppedAt: session?.placeLabel
            )

        case .morningPrayers, .angelus, .nightPrayers:
            guard let id = act.prayerOrderID, let order = PrayerBook.order(id) else {
                return RoutinePrayer(act: act, title: act.actName, painting: "", focal: .center)
            }
            let painting = PrayerBookPainting.order(order, on: now)
            return RoutinePrayer(
                act: act,
                title: order.title(on: now),
                painting: painting.resolvedAsset,
                focal: painting.focal,
                isPrayed: book.wasOffered(order.id, on: now)
            )

        case .mass:
            let painting = PrayerBookPainting.topic(id: "mass")
            return RoutinePrayer(
                act: act,
                title: String(localized: "Today's Mass", comment: "Home, Today's Prayer: name of the row opening the day's Mass"),
                painting: painting.asset,
                focal: painting.focal
            )

        case .office:
            let painting = PrayerBookPainting.topic(id: "day")
            return RoutinePrayer(act: act, title: act.actName, painting: painting.asset, focal: painting.focal)

        case .consecration:
            let row = TodaysPrayerRow.consecration(consecration, now: now)
            return RoutinePrayer(
                act: act,
                title: act.actName,
                painting: row.painting,
                focal: row.focal,
                fact: row.fact,
                isPrayed: row.isPrayed
            )
        }
    }

    /// Whether a Rosary act was prayed today, by the mysteries of the
    /// Rosaries finished: the Seven Sorrows only by the chaplet, every
    /// other Rosary by any Rosary of the mysteries. A chaplet is not a
    /// Rosary, and a Rosary is not the chaplet.
    static func rosaryIsPrayed(_ act: PrayerShortcut, among categories: [String]) -> Bool {
        let chaplet = MysteryCategory.sevenSorrows.rawValue
        return act == .sevenSorrows
            ? categories.contains(chaplet)
            : categories.contains { $0 != chaplet }
    }

    // MARK: The day

    /// Where the day stands. A time is prayed when every prayer of it the
    /// app can see was prayed, and it holds at least one such prayer.
    func day(of routine: Routine) -> RoutineDay {
        RoutineDay(routine: routine, minutes: RoutineClock.prayerMinutes(of: now), weekday: RoutineClock.weekday(of: now)) { time in
            let known = prayers(of: time, in: routine).compactMap(\.isPrayed)
            return !known.isEmpty && known.allSatisfy { $0 }
        }
    }

    /// Whether a time is waiting: its hour has come, and it holds a
    /// prayer the app can see is not yet prayed. The Routine tab wears a
    /// dot for it. A time of prayers the app cannot see (the Mass, the
    /// Hours) never waits: nothing the reader did could clear the dot.
    func isWaiting(in routine: Routine) -> Bool {
        let day = day(of: routine)
        guard day.moment == .now, let open = day.open else { return false }
        return prayers(of: open, in: routine).contains { $0.isPrayed == false }
    }

    /// The prayer BEGIN opens: the first of the time not known prayed
    func next(in time: RoutineTime, of routine: Routine) -> RoutinePrayer? {
        let prayers = prayers(of: time, in: routine)
        return prayers.first { $0.isPrayed != true } ?? prayers.first
    }
}

// MARK: - RoutineFactsQuery

/// Reads the facts a view needs from the store: the Rosaries finished
/// this prayer day and the Consecration under way.
struct RoutineFactsQuery: DynamicProperty {

    @Query(RoutineFactsQuery.lastRosaries) private var sessions: [PrayerSession]

    @Query(sort: \ConsecrationProgress.createdAt, order: .reverse)
    private var consecrations: [ConsecrationProgress]

    /// The last few finished, newest first: more than a day holds, and
    /// the prayer day is chosen from them below (a query's predicate
    /// cannot follow the clock)
    private static var lastRosaries: FetchDescriptor<PrayerSession> {
        var descriptor = FetchDescriptor<PrayerSession>(sortBy: [SortDescriptor(\.completedAt, order: .reverse)])
        descriptor.fetchLimit = 24
        return descriptor
    }

    func facts(
        at now: Date = PrayerDay.now,
        book: PrayerBookStore = .shared,
        resume: PrayerResumeService = .shared,
        mysteries: MysteryCategory? = nil
    ) -> RoutineFacts {
        let today = PrayerDay.interval(of: PrayerDay.today(now: now))
        return RoutineFacts(
            now: now,
            rosariesToday: sessions.filter { today.contains($0.completedAt) && $0.completedAt < today.end }.map(\.categoryRaw),
            consecration: TodaysPrayerRow.shownConsecration(among: consecrations, at: now),
            book: book,
            resume: resume,
            mysteries: mysteries
        )
    }
}
