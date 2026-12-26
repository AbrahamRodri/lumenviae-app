//
//  RoutineEditTests.swift
//  Lumen Viae Tests
//
//  Changing the routine: the editor's rows, a prayer dragged to another
//  place or time, the days of the week a time keeps, and what a routine
//  kept before any of this reads as.
//

import Foundation
import Testing
@testable import app

@MainActor
struct RoutineEditTests {

    // MARK: - The editor's rows

    @Test func theRowsAreEachTimeItsPrayersAndItsAddRow() {
        let rows = Routine.starter.editRows
        #expect(rows.map(\.id) == [
            "time.morning", "prayer.morning.morning_prayers", "prayer.morning.mass", "add.morning",
            "time.noon", "prayer.noon.angelus", "add.noon",
            "time.evening", "prayer.evening.todays_rosary", "add.evening",
            "time.night", "prayer.night.night_prayers", "add.night",
        ])
        #expect(rows.filter(\.isMovable).count == 5)
    }

    @Test func aPrayerDraggedWithinItsTimeChangesPlace() {
        // The Mass (row 2) lifted above Morning Prayers (row 1)
        let moved = Routine.starter.moving(rows: IndexSet(integer: 2), to: 1)
        #expect(moved.times.first { $0.id == "morning" }?.items == ["mass", "morning_prayers"])
        #expect(moved.times.first { $0.id == "noon" }?.items == ["angelus"])
    }

    @Test func aPrayerDraggedPastATimesNameJoinsThatTime() {
        // The Rosary (row 8) dropped under the Angelus (before row 6, noon's add row)
        let moved = Routine.starter.moving(rows: IndexSet(integer: 8), to: 6)
        #expect(moved.times.first { $0.id == "noon" }?.items == ["angelus", "todays_rosary"])
        #expect(moved.times.first { $0.id == "evening" }?.items == [])
    }

    @Test func aPrayerDroppedAfterATimesAddRowStillJoinsIt() {
        // The Angelus (row 5) dropped just above Night's name (row 10): Evening's
        let moved = Routine.starter.moving(rows: IndexSet(integer: 5), to: 10)
        #expect(moved.times.first { $0.id == "evening" }?.items == ["todays_rosary", "angelus"])
        #expect(moved.times.first { $0.id == "noon" }?.items == [])
    }

    @Test func aPrayerDroppedAboveTheFirstNameJoinsTheFirstTime() {
        let moved = Routine.starter.moving(rows: IndexSet(integer: 5), to: 0)
        #expect(moved.times.first { $0.id == "morning" }?.items == ["angelus", "morning_prayers", "mass"])
    }

    @Test func aTimeAlreadyHoldingThePrayerKeepsOneOfIt() {
        var routine = Routine.starter
        routine.toggle("angelus", in: "evening")
        // Noon's Angelus (row 5) dragged into Evening, which has its own
        let moved = routine.moving(rows: IndexSet(integer: 5), to: 9)
        #expect(moved.times.first { $0.id == "evening" }?.items.filter { $0 == "angelus" }.count == 1)
    }

    @Test func nothingIsLostWhenAPrayerIsDragged() {
        let before = Routine.starter.times.flatMap(\.items).sorted()
        for from in [1, 2, 5, 8, 11] {
            for to in 0...13 {
                let moved = Routine.starter.moving(rows: IndexSet(integer: from), to: to)
                #expect(moved.times.flatMap(\.items).sorted() == before)
                #expect(moved.times.map(\.id) == Routine.starter.times.map(\.id))
            }
        }
    }

    @Test func whatThisBuildCannotNameStaysWhereItWasThroughADrag() {
        var routine = Routine.starter
        routine.times[1].items.append("a_prayer_from_a_later_build")
        let moved = routine.moving(rows: IndexSet(integer: 8), to: 6)
        #expect(moved.times.first { $0.id == "noon" }?.items == ["angelus", "todays_rosary", "a_prayer_from_a_later_build"])
    }

    // MARK: - Adding and removing

    @Test func aTapAddsAPrayerAndASecondTakesItOut() {
        var routine = Routine.starter
        routine.toggle("office", in: "night")
        #expect(routine.holds("office", in: "night"))
        #expect(routine.times.first { $0.id == "night" }?.items == ["night_prayers", "office"])

        routine.toggle("office", in: "night")
        #expect(!routine.holds("office", in: "night"))

        routine.remove("night_prayers", from: "night")
        #expect(routine.times.first { $0.id == "night" }?.items == [])
    }

    @Test func aNewTimeIsTheReadersOwnAndStandsByTheClock() throws {
        var routine = Routine.starter
        routine.put(.new(id: "mine"))
        #expect(routine.ordered.map(\.id) == ["morning", "noon", "mine", "evening", "night"])

        var mine = try #require(routine.times.first { $0.id == "mine" })
        mine.minutes = 5 * 60
        routine.put(mine)
        #expect(routine.ordered.first?.id == "mine")
        #expect(routine.times.count == 5)
    }

    @Test func theLastTimeIsNeverRemoved() {
        var routine = Routine.starter
        for id in ["morning", "noon", "evening", "night"] { routine.removeTime(id) }
        #expect(routine.times.map(\.id) == ["night"])
        #expect(!routine.canRemoveATime)
    }

    // MARK: - A time's name

    @Test func aNameOfTheReadersOwnIsKeptShortAndAnEmptyOneGivesTheKindsBack() {
        var time = RoutineTime.new()
        time.rename("After the school run, before work begins")
        #expect(time.name?.count == RoutineTime.nameLimit)

        time.rename("   ")
        #expect(time.name == nil)
        time.kind = .evening
        #expect(time.title == "Evening")
    }

    // MARK: - Days of the week

    @Test func everyDayIsKeptAsNoDaysAndTheLastDayStaysOn() {
        var time = RoutineTime.new()
        #expect(time.days == nil)
        #expect(time.falls(on: 1))

        time.toggle(day: 1)
        #expect(time.days == [2, 3, 4, 5, 6, 7])
        #expect(!time.falls(on: 1))

        time.toggle(day: 1)
        #expect(time.days == nil)

        for day in 2...7 { time.toggle(day: day) }
        #expect(time.days == [1])
        time.toggle(day: 1)
        #expect(time.days == [1])
    }

    @Test func aTimeNotKeptTodayIsNotOfTheDay() throws {
        var routine = Routine.starter
        var evening = try #require(routine.times.first { $0.id == "evening" })
        evening.days = [1]
        routine.put(evening)

        // A Thursday (5): no Evening, so Night is what the evening hour opens toward
        let thursday = RoutineDay(routine: routine, minutes: 19 * 60 + 30, weekday: 5) { ["morning", "noon"].contains($0.id) }
        #expect(thursday.times.map(\.id) == ["morning", "noon", "night"])
        #expect(thursday.openID == "night")
        #expect(thursday.moment == .next)

        let sunday = RoutineDay(routine: routine, minutes: 19 * 60 + 30, weekday: 1) { ["morning", "noon"].contains($0.id) }
        #expect(sunday.openID == "evening")
        #expect(sunday.moment == .now)
    }

    @Test func aTimeWithNothingInItNeverStandsOpen() {
        var routine = Routine.starter
        routine.put(.new(id: "mine"))

        // Half past three: the empty three o'clock is passed over for Evening
        let afternoon = RoutineDay(routine: routine, minutes: 15 * 60 + 30) { ["morning", "noon"].contains($0.id) }
        #expect(afternoon.openID == "evening")
        #expect(afternoon.moment == .next)

        // And it does not keep the day from being prayed
        let done = RoutineDay(routine: routine, minutes: 22 * 60) { $0.id != "mine" }
        #expect(done.openID == nil)
        #expect(done.isPrayed)
    }

    @Test func tomorrowsDayOfTheWeekIsTheNextPrayerDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        // Thursday evening, and half past twelve that night: Friday both times
        let evening = calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 22))!
        let late = calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 0, minute: 30))!
        #expect(RoutineClock.weekdayTomorrow(after: evening, calendar: calendar) == 6)
        #expect(RoutineClock.weekdayTomorrow(after: late, calendar: calendar) == 6)
    }

    @Test func theDayOfTheWeekIsThePrayerDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        // Half past twelve on Friday morning, 25 Dec 2026: still Thursday's
        let late = calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 0, minute: 30))!
        #expect(RoutineClock.weekday(of: late, calendar: calendar) == 5)
        let morning = calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 6))!
        #expect(RoutineClock.weekday(of: morning, calendar: calendar) == 6)
    }

    // MARK: - What was kept before

    @Test func aRoutineKeptBeforeDaysCouldBeChosenReadsAsEveryDay() throws {
        let old = #"{"times":[{"id":"evening","kind":"evening","minutes":1140,"items":["todays_rosary"]}]}"#
        let routine = try JSONDecoder().decode(Routine.self, from: Data(old.utf8))
        #expect(routine.times.first?.days == nil)
        #expect(routine.times.first?.falls(on: 3) == true)

        var changed = routine
        changed.times[0].toggle(day: 3)
        let kept = try JSONDecoder().decode(Routine.self, from: JSONEncoder().encode(changed))
        #expect(kept == changed)
        #expect(kept.times.first?.falls(on: 3) == false)
    }

    @Test func theStoreKeepsAChangeAcrossLaunches() throws {
        let suite = "RoutineEditTests.store.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RoutineStore(defaults: defaults)
        store.routine.toggle("office", in: "noon")
        store.routine.put(.new(id: "mine"))

        let again = RoutineStore(defaults: defaults)
        #expect(again.routine == store.routine)
        #expect(again.routine.holds("office", in: "noon"))
    }
}
