//
//  ChantPlayback.swift
//  Lumen Viae
//
//  The values `ChantPlayer` works with, apart from the player itself: a
//  set unrolled into the chants and silences it sings, what happens at a
//  line's end, the reader's turn, a set's silence, the clock carried
//  between the player's ticks, and what went wrong when a chant would not
//  play. Pure, so each is tested without sounding anything.
//

import Foundation

// MARK: - ChantQueue

/// Chants sung one after another: an occasion, a set, a day's devotion.
struct ChantQueue: Equatable {

    enum Entry: Equatable {
        case chant(Chant)
        /// A pause the set keeps, in silence, with what it is for
        case silence(note: String, seconds: Int)

        var chant: Chant? {
            if case .chant(let chant) = self { return chant }
            return nil
        }
    }

    /// "Benediction", "Thursday Holy Hour"
    let title: String
    var entries: [Entry]
    /// For each entry, the step of the occasion or the item of the set it
    /// was unrolled from — so a page lights the row that is sounding
    /// without unrolling the set again itself
    var origins: [Int]
    /// What was unrolled: "occasion:benediction", "set:<id>"; nil for a
    /// list of chants
    let source: String?
    var index: Int = 0
    /// For each entry, the part of the set it stands in, counted from
    /// none: an occasion's blocks, each round of one a part of its own
    /// (the five decades), or a set's items. Empty for a list of chants,
    /// whose every chant is a part.
    var parts: [Int] = []

    var entry: Entry? { entries.indices.contains(index) ? entries[index] : nil }
    var hasNext: Bool { index + 1 < entries.count }
    var hasPrevious: Bool { index > 0 }

    /// The step or item sounding now
    var origin: Int? { origins.indices.contains(index) ? origins[index] : nil }

    /// The next chant to sound, past any silence
    var nextChant: Chant? {
        entries.dropFirst(index + 1).lazy.compactMap(\.chant).first
    }

    /// "2 of 4", counting the chants alone
    var position: String {
        let chants = entries.compactMap(\.chant)
        let sung = entries.prefix(index + 1).compactMap(\.chant).count
        return String(
            localized: "\(max(1, sung)) of \(chants.count)",
            comment: "Chant player: where a sung set stands, counting its chants, like 2 of 4"
        )
    }

    /// The part sounding now, and how many the set has
    var part: Int { parts.indices.contains(index) ? parts[index] : index }
    var partCount: Int { (parts.last ?? entries.count - 1) + 1 }

    /// One line of the set as it is listed: a chant with its repeats
    /// together (the decade's ten Ave Marias), or a silence
    struct Run: Equatable, Identifiable {
        /// Where it begins among the entries
        let first: Int
        var count: Int
        let entry: Entry
        let part: Int

        var id: Int { first }
    }

    /// The set as a list, each chant once for each time it comes round
    var runs: [Run] {
        var runs: [Run] = []
        for (position, entry) in entries.enumerated() {
            let part = parts.indices.contains(position) ? parts[position] : position
            if position > 0, let last = runs.last, last.part == part, origins.indices.contains(position),
               origins[position] == origins[position - 1] {
                runs[runs.count - 1].count += 1
            } else {
                runs.append(Run(first: position, count: 1, entry: entry, part: part))
            }
        }
        return runs
    }

    /// The same set standing at another entry
    func at(_ index: Int) -> ChantQueue {
        var queue = self
        queue.index = index
        return queue
    }

    /// The line of the list sounding now
    var run: Run? { runs.last { $0.first <= index } }

    /// The occasion unrolled, its steps numbered in the order they are
    /// written, each repeat and round of a step keeping its number
    static func occasion(_ occasion: ChantOccasion, on date: Date = Date()) -> ChantQueue {
        var entries: [Entry] = []
        var origins: [Int] = []
        var parts: [Int] = []
        var part = 0
        var number = 0
        for block in occasion.blocks {
            let first = number
            for _ in 0..<max(1, block.rounds) {
                number = first
                let begun = entries.count
                for step in block.steps {
                    if let chant = step.chant.resolve(on: date) {
                        for _ in 0..<max(1, step.times) {
                            entries.append(.chant(chant))
                            origins.append(number)
                            parts.append(part)
                        }
                    }
                    number += 1
                }
                // A round whose chants this build does not have is no part
                if entries.count > begun { part += 1 }
            }
        }
        return ChantQueue(title: occasion.title, entries: entries, origins: origins, source: "occasion:\(occasion.id)", parts: parts)
    }

    static func set(_ set: ChantSet) -> ChantQueue {
        var entries: [Entry] = []
        var origins: [Int] = []
        var parts: [Int] = []
        for (position, item) in set.items.enumerated() {
            // The items that sound are the set's parts, in their order
            let part = (parts.last ?? -1) + 1
            switch item.kind {
            case .chant(let id, let times):
                guard let chant = ChantCatalog.chant(id) else { continue }
                for _ in 0..<max(1, times) {
                    entries.append(.chant(chant))
                    origins.append(position)
                    parts.append(part)
                }
            case .pause(let note, let seconds):
                // A note with no silence of its own is read, not waited on
                if seconds > 0 {
                    entries.append(.silence(note: note, seconds: seconds))
                    origins.append(position)
                    parts.append(part)
                }
            }
        }
        return ChantQueue(title: set.name, entries: entries, origins: origins, source: source(of: set), parts: parts)
    }

    static func source(of set: ChantSet) -> String { "set:\(set.id.uuidString)" }

    /// The set as the reader has just changed it, standing where this one
    /// does: on the same item, wherever it has gone. An item taken out
    /// while it sounds stays until it ends, before what followed it.
    func following(_ old: ChantSet, changedTo new: ChantSet) -> ChantQueue {
        let changed = ChantQueue.set(new)
        var queue = changed
        /// Where the item an entry of this queue came from now begins
        func place(of position: Int) -> Int? {
            guard origins.indices.contains(position), old.items.indices.contains(origins[position]) else { return nil }
            let id = old.items[origins[position]].id
            return changed.origins.firstIndex { new.items[$0].id == id }
        }
        if let first = place(of: index) {
            let origin = queue.origins[first]
            let repeats = queue.origins.filter { $0 == origin }.count
            let sung = index - (origins.firstIndex(of: origins[index]) ?? index)
            queue.index = first + min(sung, repeats - 1)
        } else if let entry {
            let next = entries.indices.dropFirst(index + 1).lazy.compactMap(place(of:)).first
            let stands = next ?? queue.entries.count
            let part = next.map { queue.parts[$0] } ?? queue.parts.last ?? 0
            queue.entries.insert(entry, at: stands)
            queue.origins.insert(-1, at: stands)
            queue.parts.insert(part, at: stands)
            queue.index = stands
        }
        return queue
    }

    static func chants(_ chants: [Chant], title: String) -> ChantQueue {
        ChantQueue(title: title, entries: chants.map(Entry.chant), origins: Array(chants.indices), source: nil)
    }
}

// MARK: - ChantLineEnd

/// What happens when the line under the hand has been sung. Only a chant
/// with timed lines has any of this; every other chant plays through.
enum ChantLineEnd: Equatable {
    /// The next line follows: the chant as it was recorded
    case goOn
    /// The same line again, until the reader moves on
    case again
    /// The singer sings a line, then rests for as long while the reader
    /// sings it back, then goes on to the next
    case takeTurns
    /// Stops at the line's end (practice: listen, read along)
    case stop
    /// Rests for the reader to sing it back, then stops (practice: sing
    /// along)
    case yourTurnThenStop
}

// MARK: - ChantTurn

/// The reader's turn to sing a line back, and when it ends — or, while
/// the Lock Screen or the headphones have paused it, how long is left
struct ChantTurn: Equatable {
    let line: Int
    var endsAt: Date?
    var remaining: TimeInterval
}

// MARK: - ChantSilence

/// A silence a set keeps: what it is for, and when it ends — or, while
/// paused, how long is left of it
struct ChantSilence: Equatable {
    let note: String
    var endsAt: Date?
    var remaining: TimeInterval
    /// How long the whole silence is, for the Lock Screen's scrubber
    var length: TimeInterval = 0

    var isPaused: Bool { endsAt == nil }

    /// The silence as the Lock Screen shows it: its whole length, not the
    /// few seconds of bundled silence looping under it
    var timeline: AudioService.NowPlayingTimeline {
        AudioService.NowPlayingTimeline(duration: max(length, remaining), remaining: remaining, endsAt: endsAt)
    }
}

// MARK: - ChantSilenceNowPlaying

/// What the Lock Screen shows while a set keeps a silence: the chant it
/// leads to, or the one just sung when the set ends on it — never a track
/// called "Silence"
struct ChantSilenceNowPlaying: Equatable {
    let title: String
    let subtitle: String
    let painting: String

    init(queue: ChantQueue?, current: Chant) {
        let next = queue?.nextChant
        let shown = next ?? current
        let set = queue?.shownTitle
            ?? String(localized: "Chant", comment: "Lock Screen: the line under a chant's title when no set is being sung")
        title = shown.latinTitle
        subtitle = next == nil
            ? set
            : String(
                localized: "\(set) · Next, after a pause",
                comment: "Lock Screen, during a silence in a sung set: the set's name, then that the chant shown comes next after the pause"
            )
        painting = ChantCatalog.painting(for: shown)
    }
}

// MARK: - ChantTurn length

extension ChantTurn {
    /// How long the reader is given to sing a line back: as long as the
    /// singer took over it, at the pace it is sounding at, and a breath
    /// more. A line the chant does not have is given four seconds.
    static func length(of line: ChantLine?, speed: Double) -> TimeInterval {
        (line?.length ?? 4) / max(speed, 0.5) + 0.6
    }
}

// MARK: - ChantClock

/// The chant's place in its recording between the player's readings: the
/// app's one playback clock (`PlaybackClock`), under the name the chant
/// player has always used
typealias ChantClock = PlaybackClock

// MARK: - ChantPlayError

/// Why a chant the reader asked for is not sounding, said wherever it
/// was asked for: the chant's page, the mini player, the practice
enum ChantPlayError: Equatable {
    /// The recording is not in the app
    case missing
    /// The recording would not load
    case failed

    var message: String {
        switch self {
        case .missing:
            return String(localized: "This chant's recording is missing.", comment: "Chant player: error when the recording is not available")
        case .failed:
            return String(localized: "The chant couldn't be played.", comment: "Chant player: error when the recording would not load")
        }
    }

    /// The same, short enough for a caption under a disc
    var caption: String {
        switch self {
        case .missing:
            return String(localized: "Recording missing", comment: "Chant player: short caption under a play button, the recording is not available")
        case .failed:
            return String(localized: "Couldn't play", comment: "Chant player: short caption under a play button, the recording would not load")
        }
    }
}
