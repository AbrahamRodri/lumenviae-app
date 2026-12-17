//
//  WatchRosary.swift
//  Lumen Viae
//
//  A Rosary prayed on the wrist: its beads in order, where the hand is,
//  and the note sent to the iPhone when it is finished. Shared by the
//  watch app, which prays it, and the iPhone, which counts it
//  (`docs/ai/watch.md`). The order of the prayers is `SpokenRosaryScript`'s,
//  so the wrist and the phone never pray it two ways.
//

import Foundation

// MARK: - WatchStep

/// One move of the hand: a bead, and what is said on it
struct WatchStep: Hashable {
    let phase: SpokenSegment.Phase
    /// The decade, from 0
    let mystery: Int
    /// `RosaryStrand`'s bead of the decade
    let bead: Int
    let title: String
    /// By the app's prayer ids (`RosaryPrayers`): two on the bead that
    /// closes a decade
    let prayerIDs: [String]
}

// MARK: - WatchRosary

struct WatchRosary: Codable, Equatable {

    /// Goes with it to the iPhone, so it is counted once however often the
    /// note arrives
    let id: UUID
    let category: MysteryCategory

    /// Whether it opens and closes with the prayers around the decades, as
    /// the iPhone's setting had it when this one began
    let saysOpening: Bool

    private(set) var step = 0
    /// Time spent praying: a wrist left alone for an hour is not an hour
    private(set) var seconds: Double = 0
    private(set) var movedAt: Date

    /// The most one bead is counted for
    static let longestBead: Double = 180

    init(id: UUID = UUID(), category: MysteryCategory, saysOpening: Bool, now: Date = Date()) {
        self.id = id
        self.category = category
        self.saysOpening = saysOpening
        movedAt = now
    }

    // MARK: The beads

    static func strand(for category: MysteryCategory) -> RosaryStrand {
        category == .sevenSorrows
            ? RosaryStrand(decades: 7, hailMarys: 7, saysFatimaPrayer: false)
            : RosaryStrand(decades: 5, hailMarys: 10)
    }

    var strand: RosaryStrand { Self.strand(for: category) }

    /// Every bead in order. The Glory Be and the Fatima Prayer share one,
    /// as they do on the phone's strand.
    var steps: [WatchStep] {
        let strand = strand
        let script = SpokenRosaryScript.build(
            category: category, mysteryKeys: (1...strand.decades).map { "\(category.rawValue)_\($0)" },
            hailMarys: strand.hailMarys, style: .plain)
        var steps: [WatchStep] = []
        for segment in script where saysOpening || segment.phase == .decade {
            guard case .prayer(let id) = segment.kind else { continue }
            if segment.phase == .decade, let last = steps.last, last.phase == .decade,
                last.mystery == segment.mystery, last.bead == segment.bead {
                steps[steps.count - 1] = WatchStep(
                    phase: .decade, mystery: last.mystery, bead: last.bead, title: last.title,
                    prayerIDs: last.prayerIDs + [id])
                continue
            }
            steps.append(WatchStep(
                phase: segment.phase, mystery: segment.mystery, bead: segment.bead,
                title: segment.phase == .decade ? strand.label(bead: segment.bead) : segment.caption,
                prayerIDs: [id]))
        }
        return steps
    }

    // MARK: The touch

    enum Touch: Equatable { case bead, decadeEnd }

    /// What the wrist feels on coming to a bead
    static func touch(at step: WatchStep, of strand: RosaryStrand) -> Touch {
        step.phase == .decade && step.bead == strand.gloryBe ? .decadeEnd : .bead
    }

    // MARK: Moving

    mutating func move(to step: Int, of count: Int, now: Date = Date()) {
        seconds += min(max(now.timeIntervalSince(movedAt), 0), Self.longestBead)
        movedAt = now
        self.step = min(max(step, 0), count - 1)
    }

    /// The note for the iPhone, once the last Amen is said
    func finished(now: Date = Date()) -> FinishedOnWatch {
        let last = min(max(now.timeIntervalSince(movedAt), 0), Self.longestBead)
        return FinishedOnWatch(id: id, category: category.rawValue, finishedAt: now, seconds: Int(seconds + last))
    }
}

// MARK: - WatchPlace

/// Where the hand stopped, written at every bead, so a wrist that drops,
/// an app put away or a watch that restarts keeps the place
struct WatchPlace {
    let defaults: UserDefaults
    static let key = "watch.rosary"

    /// The Rosary begun this prayer day and not finished. Yesterday's is
    /// let go, as the phone's Continue lets it go.
    func rosary(now: Date = Date()) -> WatchRosary? {
        guard let data = defaults.data(forKey: Self.key),
            let rosary = try? JSONDecoder().decode(WatchRosary.self, from: data),
            PrayerDay.isSameDay(rosary.movedAt, now)
        else { return nil }
        return rosary
    }

    func keep(_ rosary: WatchRosary?) {
        defaults.set(rosary.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.key)
    }
}

// MARK: - FinishedOnWatch

/// What crosses from the watch: a Rosary was finished, and when. Plain
/// values, as `transferUserInfo` takes them.
nonisolated struct FinishedOnWatch: Equatable, Sendable {
    let id: UUID
    let category: String
    let finishedAt: Date
    let seconds: Int

    init(id: UUID, category: String, finishedAt: Date, seconds: Int) {
        self.id = id
        self.category = category
        self.finishedAt = finishedAt
        self.seconds = seconds
    }

    var message: [String: Any] {
        [
            "kind": "rosary", "id": id.uuidString, "category": category,
            "finishedAt": finishedAt.timeIntervalSince1970, "seconds": seconds,
        ]
    }

    /// Nil for anything else a later watch app may send
    init?(_ message: [String: Any]) {
        guard message["kind"] as? String == "rosary",
            let id = (message["id"] as? String).flatMap(UUID.init(uuidString:)),
            let category = message["category"] as? String,
            let finishedAt = message["finishedAt"] as? Double
        else { return nil }
        self.init(
            id: id, category: category, finishedAt: Date(timeIntervalSince1970: finishedAt),
            seconds: max(0, message["seconds"] as? Int ?? 0))
    }
}

// MARK: - WatchChoices

/// What the watch is told of the iPhone's settings, so both name the same
/// mysteries today
nonisolated struct WatchChoices: Equatable, Sendable {
    /// The keys `UserSettings` keeps them under, on both
    static let scheduleKey = "userSettings.mysterySchedule"
    static let openingKey = "userSettings.showsOpeningPrayers"

    var schedule: String
    var saysOpening: Bool

    init(schedule: String, saysOpening: Bool) {
        self.schedule = schedule
        self.saysOpening = saysOpening
    }

    var message: [String: Any] { ["schedule": schedule, "saysOpening": saysOpening] }

    init?(_ message: [String: Any]) {
        guard let schedule = message["schedule"] as? String, let opening = message["saysOpening"] as? Bool
        else { return nil }
        self.init(schedule: schedule, saysOpening: opening)
    }
}
