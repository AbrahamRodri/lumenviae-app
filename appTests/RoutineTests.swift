//
//  RoutineTests.swift
//  Lumen Viae Tests
//
//  The routine's rules: which time of day stands open at an hour, what
//  the clock makes of it, and the day once every time is prayed.
//

import Foundation
import Testing
@testable import app

@MainActor
struct RoutineTests {

    private func day(at hour: Int, minute: Int = 0, prayed: Set<String> = []) -> RoutineDay {
        RoutineDay(routine: .starter, minutes: hour * 60 + minute) { prayed.contains($0.id) }
    }

    @Test func theStarterRoutineKeepsTheDaysOwnPrayersAtTheirHours() {
        #expect(Routine.starter.ordered.map(\.id) == ["morning", "noon", "evening", "night"])
        #expect(Routine.starter.times.allSatisfy { !PrayerShortcut.decode($0.items).isEmpty })
    }

    @Test func theTimeWhoseHourHasComeStandsOpen() {
        let evening = day(at: 19, minute: 2, prayed: ["morning", "noon"])
        #expect(evening.openID == "evening")
        #expect(evening.moment == .now)
    }

    @Test func beforeTheFirstTimeTheFirstIsNext() {
        let early = day(at: 5)
        #expect(early.openID == "morning")
        #expect(early.moment == .next)
    }

    @Test func aTimePrayedGivesWayToTheNextOneAhead() {
        let afternoon = day(at: 15, minute: 15, prayed: ["morning", "noon"])
        #expect(afternoon.openID == "evening")
        #expect(afternoon.moment == .next)
    }

    @Test func aTimeGoneByUnprayedIsNotBroughtBack() {
        // Noon was prayed, the morning was not: evening is next, and
        // nothing is said of the morning
        let afternoon = day(at: 15, prayed: ["noon"])
        #expect(afternoon.openID == "evening")
        #expect(!afternoon.prayed.contains("morning"))
    }

    @Test func theDayPrayedHasNoTimeOpen() {
        let night = day(at: 22, prayed: ["morning", "noon", "evening", "night"])
        #expect(night.openID == nil)
        #expect(night.isPrayed)
    }

    @Test func theLastTimeUnprayedStaysOpenIntoTheNight() {
        let late = day(at: 23, minute: 30, prayed: ["morning", "noon", "evening"])
        #expect(late.openID == "night")
        #expect(late.moment == .now)
    }

    @Test func timesAreReadInTheClocksOrder() {
        var routine = Routine.starter
        routine.times.reverse()
        #expect(routine.ordered.map(\.id) == ["morning", "noon", "evening", "night"])
    }

    @Test func theClockCountsMinutesFromMidnight() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 19, minute: 2))!
        #expect(RoutineClock.minutes(of: date, calendar: calendar) == 19 * 60 + 2)
    }

    @Test func aRoutineIsKeptAndReadBack() throws {
        let name = "routine-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        let store = RoutineStore(defaults: defaults)
        #expect(store.routine == .starter)
        store.routine.times[0].minutes = 7 * 60

        #expect(RoutineStore(defaults: defaults).routine.times[0].minutes == 7 * 60)
    }
}
