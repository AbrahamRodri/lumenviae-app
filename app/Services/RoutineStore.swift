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

    static let shared = RoutineStore()

    private static let key = "routine.v1"

    private let defaults: UserDefaults

    /// The routine, kept as it changes
    var routine: Routine {
        didSet {
            guard routine != oldValue, let data = try? JSONEncoder().encode(routine) else { return }
            defaults.set(data, forKey: Self.key)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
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
    /// A Rosary reached its Amen this prayer day
    var rosaryPrayedToday = false
    /// The preparation under way, or one made today
    var consecration: ConsecrationProgress?
    var book: PrayerBookStore = .shared
    var resume: PrayerResumeService = .shared

    // MARK: A time's prayers

    /// A time's prayers as they stand today. A Consecration under way
    /// stands first in the day's first time of its own accord.
    func prayers(of time: RoutineTime, in routine: Routine) -> [RoutinePrayer] {
        var acts = PrayerShortcut.decode(time.items)
        if time.id == routine.ordered.first?.id, consecrationIsUnderWay, !acts.contains(.consecration) {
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
            let mysteries: MysteryCategory = act == .sevenSorrows ? .sevenSorrows : ScheduleService.categoryForToday()
            let session = resume.continuation(for: act, now: now)
            return RoutinePrayer(
                act: act,
                title: act.actName,
                painting: mysteries.cardImageName,
                focal: UnitPoint(x: 0.5, y: 0.3),
                fact: nil,
                isPrayed: act == .chooseMeditation ? nil : rosaryPrayedToday,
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

    // MARK: The day

    /// Where the day stands. A time is prayed when every prayer of it the
    /// app can see was prayed, and it holds at least one such prayer.
    func day(of routine: Routine) -> RoutineDay {
        RoutineDay(routine: routine, minutes: RoutineClock.minutes(of: now)) { time in
            let known = prayers(of: time, in: routine).compactMap(\.isPrayed)
            return !known.isEmpty && known.allSatisfy { $0 }
        }
    }

    /// The prayer BEGIN opens: the first of the time not known prayed
    func next(in time: RoutineTime, of routine: Routine) -> RoutinePrayer? {
        let prayers = prayers(of: time, in: routine)
        return prayers.first { $0.isPrayed != true } ?? prayers.first
    }
}

// MARK: - RoutineFactsQuery

/// Reads the facts a view needs from the store: the last Rosary finished
/// and the Consecration under way.
struct RoutineFactsQuery: DynamicProperty {

    @Query(RoutineFactsQuery.lastRosary) private var sessions: [PrayerSession]

    @Query(sort: \ConsecrationProgress.createdAt, order: .reverse)
    private var consecrations: [ConsecrationProgress]

    private static var lastRosary: FetchDescriptor<PrayerSession> {
        var descriptor = FetchDescriptor<PrayerSession>(sortBy: [SortDescriptor(\.completedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }

    func facts(at now: Date = PrayerDay.now) -> RoutineFacts {
        RoutineFacts(
            now: now,
            rosaryPrayedToday: sessions.first.map { PrayerDay.day(of: $0.completedAt) == PrayerDay.today(now: now) } ?? false,
            consecration: TodaysPrayerRow.shownConsecration(among: consecrations, at: now)
        )
    }
}
