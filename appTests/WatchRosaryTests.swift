//
//  WatchRosaryTests.swift
//  Lumen Viae Tests
//
//  The Rosary on the wrist, in the code the watch and the iPhone share:
//  its beads, the touches, the place kept, and the finished Rosary counted
//  once on the phone.
//

import Foundation
import SwiftData
import Testing

@testable import app

@MainActor
struct WatchRosaryTests {

    private let noon = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 12))!

    private func defaults() -> UserDefaults {
        UserDefaults(suiteName: "WatchRosaryTests.\(UUID().uuidString)")!
    }

    /// The container is the caller's to hold: its context does not
    private func history() throws -> (PrayerHistoryService, ModelContainer) {
        let container = try ModelContainer(
            for: PrayerSession.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return (PrayerHistoryService(modelContext: container.mainContext), container)
    }

    // MARK: Beads

    @Test func theRosaryHasItsBeadsInOrder() {
        let steps = WatchRosary(category: .joyful, saysOpening: true).steps
        // Sign of the Cross, Creed, Our Father, three Hail Marys, Glory Be;
        // five decades of twelve; Hail Holy Queen, closing prayer, Sign
        #expect(steps.count == 7 + 5 * 12 + 3)
        #expect(steps.first?.prayerIDs == ["sign_of_cross"])
        #expect(steps.last?.prayerIDs == ["sign_of_cross"])
        let decade = steps.filter { $0.phase == .decade && $0.mystery == 2 }
        #expect(decade.map(\.bead) == Array(0...11))
        #expect(decade[0].prayerIDs == ["our_father"])
        #expect(decade[1...10].allSatisfy { $0.prayerIDs == ["hail_mary"] })
        #expect(decade[11].prayerIDs == ["glory_be", "fatima_prayer"])
    }

    @Test func withoutTheOpeningItIsTheDecadesAlone() {
        let steps = WatchRosary(category: .glorious, saysOpening: false).steps
        #expect(steps.count == 60)
        #expect(steps.allSatisfy { $0.phase == .decade })
    }

    @Test func theSorrowsAreSevenOfSeven() {
        let steps = WatchRosary(category: .sevenSorrows, saysOpening: false).steps
        #expect(steps.count == 7 * 9)
        #expect(steps.last?.prayerIDs == ["glory_be"])
    }

    @Test func everyPrayerHasItsWords() {
        for category in MysteryCategory.allCases {
            #expect(MysteryData.mysteries(for: category).count == WatchRosary.strand(for: category).decades)
            for step in WatchRosary(category: category, saysOpening: true).steps {
                #expect(!step.prayerIDs.isEmpty && !step.title.isEmpty)
                for id in step.prayerIDs {
                    #expect(RosaryPrayers.all.first { $0.id == id }?.content.english.isEmpty == false, "\(id)")
                }
            }
        }
    }

    @Test func onlyADecadesEndIsFirm() {
        let rosary = WatchRosary(category: .sorrowful, saysOpening: true)
        let firm = rosary.steps.filter { WatchRosary.touch(at: $0, of: rosary.strand) == .decadeEnd }
        #expect(firm.map(\.mystery) == [0, 1, 2, 3, 4])
        #expect(firm.allSatisfy { $0.bead == 11 })
    }

    // MARK: The place

    @Test func thePlaceIsKeptForThePrayerDay() {
        let place = WatchPlace(defaults: defaults())
        var rosary = WatchRosary(category: .joyful, saysOpening: true, now: noon)
        rosary.move(to: 23, of: rosary.steps.count, now: noon.addingTimeInterval(60))
        place.keep(rosary)
        #expect(place.rosary(now: noon.addingTimeInterval(3600)) == rosary)
        // Half past midnight is still the evening it was begun in
        #expect(place.rosary(now: noon.addingTimeInterval(12.5 * 3600))?.step == 23)
        #expect(place.rosary(now: noon.addingTimeInterval(20 * 3600)) == nil)
        place.keep(nil)
        #expect(place.rosary(now: noon) == nil)
    }

    @Test func theHandStaysOnTheString() {
        var rosary = WatchRosary(category: .joyful, saysOpening: false, now: noon)
        rosary.move(to: 900, of: 60, now: noon)
        #expect(rosary.step == 59)
        rosary.move(to: -4, of: 60, now: noon)
        #expect(rosary.step == 0)
    }

    @Test func aWristLeftAloneIsNotPrayer() {
        var rosary = WatchRosary(category: .joyful, saysOpening: false, now: noon)
        rosary.move(to: 1, of: 60, now: noon.addingTimeInterval(20))
        rosary.move(to: 2, of: 60, now: noon.addingTimeInterval(20 + 7200))
        let note = rosary.finished(now: noon.addingTimeInterval(7230))
        #expect(note.seconds == 20 + 180 + 10)
        #expect(note.id == rosary.id)
    }

    // MARK: To the phone

    @Test func theNoteCrossesWhole() throws {
        let note = FinishedOnWatch(id: UUID(), category: "glorious", finishedAt: noon, seconds: 1200)
        #expect(FinishedOnWatch(note.message) == note)
        // As the system takes it: plain values alone
        #expect(PropertyListSerialization.propertyList(note.message, isValidFor: .binary))
        #expect(FinishedOnWatch(["kind": "something later"]) == nil)
        let choices = WatchChoices(schedule: "modern", saysOpening: false)
        #expect(WatchChoices(choices.message) == choices)
    }

    @Test func aFinishedRosaryIsCountedOnce() throws {
        let (history, container) = try history()
        let inbox = WatchInbox(defaults: defaults())
        let note = FinishedOnWatch(id: UUID(), category: "sorrowful", finishedAt: noon, seconds: 900)
        inbox.take(note)
        inbox.take(note)
        #expect(inbox.waiting == [note])
        #expect(inbox.count(in: history) == [note])
        #expect(inbox.waiting.isEmpty)
        // Delivered again another day
        inbox.take(note)
        #expect(inbox.count(in: history).isEmpty)
        #expect(inbox.waiting.isEmpty)

        let sessions = try container.mainContext.fetch(FetchDescriptor<PrayerSession>())
        #expect(sessions.map(\.id) == [note.id])
        #expect(sessions.first?.completedAt == noon)
        #expect(sessions.first?.durationSeconds == 900)
        #expect(history.sessions(on: noon).count == 1)
    }

    @Test func aRosaryFinishedYesterdayCountsForYesterday() throws {
        let (history, container) = try history()
        defer { withExtendedLifetime(container) {} }
        let inbox = WatchInbox(defaults: defaults())
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: PrayerDay.now)!
        inbox.take(FinishedOnWatch(id: UUID(), category: "joyful", finishedAt: yesterday, seconds: 900))
        inbox.take(FinishedOnWatch(id: UUID(), category: "joyful", finishedAt: PrayerDay.now, seconds: 900))
        #expect(inbox.count(in: history).count == 2)
        #expect(history.currentStreak() == 2)
    }

    /// The watch has this number of its own (`LumenViaeWatch/StandIns.swift`):
    /// change it there too
    @Test func theWatchTurnsItsDayAtTheSameHour() {
        #expect(PrayerBook.dayBeginsAtHour == 4)
    }
}
