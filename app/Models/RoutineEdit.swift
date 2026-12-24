//
//  RoutineEdit.swift
//  Lumen Viae
//
//  Changing the routine: the rows its editor lists, and what each change
//  makes of the routine. Pure rules, so the editor only draws and asks.
//
//  The editor is one list (Abraham, 24 Dec 2026, chose "B: Edit as a
//  list"): each time of day, its prayers under it, and a row to add
//  another. A prayer dragged past a time's name joins that time, so the
//  rows are kept flat and the routine is read back from their order.
//

import SwiftUI

// MARK: - RoutineEditRow

nonisolated enum RoutineEditRow: Equatable, Identifiable, Sendable {
    /// A time of day's own row: its name and its hour
    case time(RoutineTime)
    /// One prayer of a time, by its act's raw value
    case prayer(timeID: String, item: String)
    /// The row that adds a prayer to a time
    case add(timeID: String)

    var id: String {
        switch self {
        case .time(let time): return "time." + time.id
        case .prayer(let timeID, let item): return "prayer." + timeID + "." + item
        case .add(let timeID): return "add." + timeID
        }
    }

    /// Only a prayer is dragged: the times keep the order of the clock
    var isMovable: Bool {
        if case .prayer = self { return true }
        return false
    }
}

// MARK: - Changes

/// On the main actor, as the acts are (`PrayerShortcut`)
extension Routine {

    /// The editor's rows: every time in the clock's order, whatever days
    /// it keeps, each followed by its prayers and its add row. A prayer
    /// this build does not know has no row.
    var editRows: [RoutineEditRow] {
        ordered.flatMap { time -> [RoutineEditRow] in
            let prayers = PrayerShortcut.decode(time.items).map {
                RoutineEditRow.prayer(timeID: time.id, item: $0.rawValue)
            }
            return [.time(time)] + prayers + [.add(timeID: time.id)]
        }
    }

    /// The routine after rows of the editor were dragged, as a list
    /// reports it: a prayer belongs to the time whose name stands last
    /// above it, and one dropped above the first name joins the first
    /// time. A time already holding the prayer keeps one of it.
    func moving(rows offsets: IndexSet, to destination: Int) -> Routine {
        var rows = editRows
        rows.move(fromOffsets: offsets, toOffset: destination)

        var items: [String: [String]] = [:]
        var current = ordered.first?.id
        for row in rows {
            switch row {
            case .time(let time):
                current = time.id
            case .prayer(_, let item):
                guard let current else { continue }
                if !items[current, default: []].contains(item) {
                    items[current, default: []].append(item)
                }
            case .add:
                break
            }
        }

        var changed = self
        changed.times = times.map { time in
            var time = time
            // What this build cannot name has no row, and stays where it was
            let unknown = time.items.filter { PrayerShortcut(rawValue: $0) == nil }
            time.items = (items[time.id] ?? []) + unknown
            return time
        }
        return changed
    }

    /// Whether a time holds a prayer
    func holds(_ item: String, in timeID: String) -> Bool {
        times.first { $0.id == timeID }?.items.contains(item) ?? false
    }

    /// Takes a prayer out of a time
    mutating func remove(_ item: String, from timeID: String) {
        guard let index = times.firstIndex(where: { $0.id == timeID }) else { return }
        times[index].items.removeAll { $0 == item }
    }

    /// Adds a prayer to the end of a time, or takes it out if it is there
    mutating func toggle(_ item: String, in timeID: String) {
        guard let index = times.firstIndex(where: { $0.id == timeID }) else { return }
        if times[index].items.contains(item) {
            times[index].items.removeAll { $0 == item }
        } else {
            times[index].items.append(item)
        }
    }

    /// Keeps a time as changed, or adds it if it is new
    mutating func put(_ time: RoutineTime) {
        if let index = times.firstIndex(where: { $0.id == time.id }) {
            times[index] = time
        } else {
            times.append(time)
        }
    }

    /// Whether a time may be removed: never the last, since a routine of
    /// no times would be taken for one never made
    var canRemoveATime: Bool { times.count > 1 }

    mutating func removeTime(_ id: String) {
        guard canRemoveATime else { return }
        times.removeAll { $0.id == id }
    }
}

nonisolated extension RoutineTime {

    /// The most letters a time's own name holds
    static let nameLimit = 24

    /// A time the reader adds: their own, at three in the afternoon, an
    /// hour the starting routine leaves free, with nothing in it yet
    static func new(id: String = UUID().uuidString) -> RoutineTime {
        RoutineTime(id: id, kind: .own, name: nil, minutes: 15 * 60, items: [])
    }

    /// The days it keeps, as a set; every day when none were chosen
    var daySet: Set<Int> {
        days.map(Set.init) ?? Set(1...7)
    }

    /// Turns one day of the week on or off. The last day stays on: a
    /// time of no days would never come. Every day is kept as nil.
    mutating func toggle(day weekday: Int) {
        var set = daySet
        if set.contains(weekday) {
            guard set.count > 1 else { return }
            set.remove(weekday)
        } else {
            set.insert(weekday)
        }
        days = set.count == 7 ? nil : set.sorted()
    }

    /// The reader's own name for it, trimmed and kept short; nothing
    /// typed gives the kind's name back
    mutating func rename(_ text: String) {
        let trimmed = String(text.prefix(Self.nameLimit))
        name = trimmed.trimmingCharacters(in: .whitespaces).isEmpty ? nil : trimmed
    }
}
