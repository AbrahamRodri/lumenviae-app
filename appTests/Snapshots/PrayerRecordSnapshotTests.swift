//
//  PrayerRecordSnapshotTests.swift
//  appTests
//
//  The Prayer Record on the fifth day in a row, with Rosaries to count and
//  one prayed for someone, on a first visit, and on a small phone at the
//  largest text. Drawn without its NavigationStack, so Back is not shown.
//  See ScreenSnapshot.swift for how to record again.
//

import SnapshotTesting
import SwiftUI
import Testing

@testable import app

@Suite(
    "Prayer Record snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct PrayerRecordSnapshotTests {

    /// Thursday 24 December 2026, wherever the tests run
    private let today = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24))!

    private var sessions: [PrayerSession] {
        let days: [(Int, MysteryCategory)] = [
            (24, .joyful), (23, .glorious), (22, .sorrowful), (21, .joyful), (20, .glorious),
            (15, .sorrowful), (9, .glorious), (8, .sorrowful), (2, .sevenSorrows),
        ]
        return days.map { day, category in
            let noon = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12))!
            return PrayerSession(category: category, completedAt: noon, intention: day == 22 ? "Dad's surgery" : nil)
        }
    }

    @Test func fiveDays() {
        // Tall enough for the whole page, down to what was prayed for
        var phone = ScreenSnapshot.iPhone17Pro
        phone.size?.height = 1300
        ScreenSnapshot.assertScreen(PrayerRecordPage(sessions: sessions, today: today), named: "five-days", on: phone)
    }

    @Test func firstVisit() {
        ScreenSnapshot.assertScreen(PrayerRecordPage(sessions: [], today: today), named: "first-visit")
    }

    @Test func largestText() {
        ScreenSnapshot.assertScreen(
            PrayerRecordPage(sessions: sessions, today: today)
                .dynamicTypeSize(DynamicTypeSize.appMaximum),
            named: "largest-text", on: ScreenSnapshot.iPhoneSE)
    }
}
