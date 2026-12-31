//
//  RoutineReminderTests.swift
//  Lumen Viae Tests
//
//  The routine's reminders and the Routine tab's dot: which times ask
//  the phone for a notification, what it says, and when a time waits.
//

import Foundation
import Testing
import UserNotifications

@testable import app

@MainActor
struct RoutineReminderTests {

    private func reminding(_ ids: Set<String>, in routine: Routine = .starter) -> Routine {
        var routine = routine
        routine.times = routine.times.map { time in
            var time = time
            if ids.contains(time.id) { time.remind = true }
            return time
        }
        return routine
    }

    // MARK: - Which times remind

    @Test func noTimeRemindsUntilTheReaderTurnsItOn() {
        #expect(Routine.starter.times.allSatisfy { !$0.sendsReminder })
        #expect(Routine.starter.reminderSlots().isEmpty)
    }

    @Test func aRoutineKeptBeforeRemindersReadsAsOff() throws {
        let old = #"{"times":[{"id":"evening","kind":"evening","minutes":1140,"items":["todays_rosary"]}]}"#
        let routine = try JSONDecoder().decode(Routine.self, from: Data(old.utf8))
        #expect(routine.times.first?.sendsReminder == false)
        #expect(routine.reminderSlots().isEmpty)
    }

    @Test func aTimeKeptEveryDayIsOneRequestAtItsHour() {
        let slots = reminding(["evening"]).reminderSlots()
        #expect(slots == [RoutineReminderSlot(timeID: "evening", weekday: nil, minutes: 19 * 60)])
        #expect(slots.first?.identifier == "lumenviae.routine.evening.0")
    }

    @Test func aTimeKeptOnSomeDaysIsOneRequestForEach() {
        var routine = reminding(["evening"])
        routine.times[2].days = [6, 2, 4]
        let slots = routine.reminderSlots()
        #expect(slots.map(\.weekday) == [2, 4, 6])
        #expect(slots.map(\.identifier) == ["lumenviae.routine.evening.2", "lumenviae.routine.evening.4", "lumenviae.routine.evening.6"])
    }

    @Test func theTimesComeInTheClocksOrder() {
        #expect(reminding(["night", "morning"]).reminderSlots().map(\.timeID) == ["morning", "night"])
    }

    @Test func aTimeWithNoPrayerNeverReminds() {
        var routine = reminding(["noon"])
        routine.times[1].items = []
        #expect(routine.reminderSlots().isEmpty)
    }

    @Test func pastTheLimitALaterTimeGoesWithoutWhole() {
        var routine = reminding(["morning", "noon", "evening"])
        routine.times[0].days = [1, 2, 3]
        routine.times[1].days = [2, 3, 4]
        // Three for the morning; noon's three would pass four
        let slots = routine.reminderSlots(limit: 4)
        #expect(slots.map(\.timeID) == ["morning", "morning", "morning"])
    }

    // MARK: - What a reminder says

    @Test func aReminderNamesItsTimeOverItsPrayers() throws {
        let morning = try #require(Routine.starter.times.first { $0.id == "morning" })
        let words = RoutineReminder.words(for: morning)
        #expect(words.title == morning.title)
        #expect(words.body.contains(PrayerShortcut.morningPrayers.actName))
        #expect(words.body.contains(PrayerShortcut.mass.actName))
    }

    @Test func aRequestCarriesItsTimeItsHourAndNoSoundWhileTesting() throws {
        var routine = reminding(["night"])
        routine.times[3].days = [1]
        let request = try #require(RoutineReminder.requests(for: routine, silent: true).first)
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)

        #expect(request.identifier == "lumenviae.routine.night.1")
        #expect(request.content.categoryIdentifier == RoutineReminder.category)
        #expect(request.content.userInfo[RoutineReminder.timeKey] as? String == "night")
        #expect(request.content.sound == nil)
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.weekday == 1)
        #expect(trigger.dateComponents.hour == 21)
        #expect(trigger.dateComponents.minute == 30)
    }

    // MARK: - The store

    @Test func theSwitchOverAllIsOnFromTheFirstAndKept() throws {
        let suite = "RoutineReminderTests.switch.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RoutineStore(defaults: defaults)
        #expect(store.remindersEnabled)
        store.remindersEnabled = false
        #expect(!RoutineStore(defaults: defaults).remindersEnabled)
    }

    @Test func aTimesReminderIsKeptAcrossLaunches() throws {
        let suite = "RoutineReminderTests.kept.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RoutineStore(defaults: defaults)
        var evening = try #require(store.routine.times.first { $0.id == "evening" })
        evening.remind = true
        store.routine.put(evening)

        #expect(RoutineStore(defaults: defaults).routine.reminderSlots().map(\.timeID) == ["evening"])
    }

    // MARK: - When a time waits

    private func stores(_ name: String) throws -> (PrayerBookStore, PrayerResumeService, () -> Void) {
        let suite = "RoutineReminderTests.\(name).\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        return (PrayerBookStore(defaults: defaults), PrayerResumeService(defaults: defaults), {
            defaults.removePersistentDomain(forName: suite)
        })
    }

    private func christmasEve(hour: Int, minute: Int = 0) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: hour, minute: minute))!
    }

    @Test func aTimeWhoseHourHasComeWaitsUntilItIsPrayed() throws {
        let (book, resume, clean) = try stores("waits")
        defer { clean() }
        let now = christmasEve(hour: 12, minute: 15)
        let facts = RoutineFacts(now: now, book: book, resume: resume)

        #expect(facts.isWaiting(in: .starter))
        book.markOffered(try #require(PrayerShortcut.angelus.prayerOrderID), on: now)
        // Noon prayed: evening is only next, and nothing waits
        #expect(!facts.isWaiting(in: .starter))
    }

    @Test func beforeTheFirstHourNothingWaits() throws {
        let (book, resume, clean) = try stores("early")
        defer { clean() }
        #expect(!RoutineFacts(now: christmasEve(hour: 5), book: book, resume: resume).isWaiting(in: .starter))
    }

    @Test func aTimeOfPrayersTheAppCannotSeeNeverWaits() throws {
        let (book, resume, clean) = try stores("unseen")
        defer { clean() }
        let routine = Routine(times: [
            RoutineTime(id: "morning", kind: .morning, name: nil, minutes: 6 * 60, items: ["mass", "office"])
        ])
        #expect(!RoutineFacts(now: christmasEve(hour: 8), book: book, resume: resume).isWaiting(in: routine))
    }
}
