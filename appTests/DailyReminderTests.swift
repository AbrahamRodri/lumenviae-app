//
//  DailyReminderTests.swift
//  Lumen Viae Tests
//
//  The daily reminder's painting: the mysteries of the day it rings on,
//  the prayer day's before four in the morning; and the part of the
//  painting its small picture shows.
//

import Foundation
import Testing
import UIKit
import UserNotifications

@testable import app

@MainActor
struct DailyReminderTests {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        return calendar
    }

    private func date(_ month: Int, _ day: Int, hour: Int = 12, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func mysteries(
        weekday: Int, hour: Int = 20, after now: Date, schedule: MysterySchedule = .traditional
    ) -> MysteryCategory? {
        DailyReminder.mysteries(
            weekday: weekday, hour: hour, minute: 0, after: now, calendar: calendar, schedule: schedule)
    }

    @Test func eachWeekdayCarriesItsOwnMysteries() {
        // From Thursday 17 December 2026, in Advent
        let now = date(12, 17)
        let week = (1...7).map { mysteries(weekday: $0, after: now) }
        #expect(week == [.joyful, .joyful, .sorrowful, .glorious, .joyful, .sorrowful, .glorious])
    }

    @Test func aReminderBeforeFourIsTheDayBefores() {
        // Wednesday at one in the morning closes Tuesday
        #expect(mysteries(weekday: 4, hour: 1, after: date(12, 17)) == .sorrowful)
        #expect(mysteries(weekday: 4, hour: 4, after: date(12, 17)) == .glorious)
    }

    @Test func sundayFollowsTheSeasonItRingsIn() {
        #expect(mysteries(weekday: 1, after: date(12, 17)) == .joyful, "Advent")
        #expect(mysteries(weekday: 1, after: date(2, 25)) == .sorrowful, "Lent")
        #expect(mysteries(weekday: 1, after: date(7, 1)) == .glorious)
    }

    @Test func itFollowsTheScheduleChosen() {
        #expect(mysteries(weekday: 5, after: date(12, 16), schedule: .modern) == .luminous)
    }

    @Test func theSmallPictureIsASquareAboutTheFaces() {
        let tall = DailyReminder.thumbnail(of: CGSize(width: 600, height: 900))
        #expect(tall == CGRect(x: 0, y: 0, width: 1, height: 600.0 / 900))
        let wide = DailyReminder.thumbnail(of: CGSize(width: 900, height: 600))
        #expect(abs(wide.minX - 1.0 / 6) < 0.001 && wide.height == 1)
    }

    @Test func everyDaysPaintingCanBeAttached() async {
        let names = MysteryCategory.allCases.map(\.cardImageName)
        let attached = await DailyReminder.attachments(for: names + [nil, "no_such_painting"])
        #expect(attached.map(\.count) == Array(repeating: 1, count: names.count) + [0, 0])
        #expect(Set(attached.flatMap { $0 }.map(\.url)).count == names.count, "A file each")
    }

    private let reminder = UNNotificationRequest(
        identifier: "test", content: UNMutableNotificationContent(), trigger: nil)

    @Test func aReminderGoesWithItsPaintingAndLeavesNoFile() async {
        let painting = await DailyReminder.attachments(for: [MysteryCategory.joyful.cardImageName])[0]
        var sent: [Int] = []
        await DailyReminder.send(reminder, with: painting) { sent.append($0.content.attachments.count) }
        #expect(sent == [1])
        #expect(!FileManager.default.fileExists(atPath: painting[0].url.path))
    }

    @Test func aPaintingRefusedNeverCostsTheReminder() async {
        let painting = await DailyReminder.attachments(for: [MysteryCategory.joyful.cardImageName])[0]
        var sent: [Int] = []
        await DailyReminder.send(reminder, with: painting) { request in
            guard request.content.attachments.isEmpty else { throw CocoaError(.fileReadUnknown) }
            sent.append(0)
        }
        #expect(sent == [0])
    }
}
