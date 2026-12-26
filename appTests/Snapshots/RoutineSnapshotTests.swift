//
//  RoutineSnapshotTests.swift
//  appTests
//
//  The Routine tab and the pill above the tab bar, at a fixed evening
//  hour on a fixed day, on stores of the test's own (nothing prayed, no
//  Rosary left off, no consecration), so nothing the simulator has
//  prayed shows through.
//

import SwiftData
import SwiftUI
import Testing

@testable import app

@Suite(
    "Routine snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct RoutineSnapshotTests {

    init() async {
        await ScreenSnapshot.preloadPaintings()
    }

    /// Christmas Eve 2026, half past seven: the evening open, nothing prayed
    private let evening: Date = Calendar.current.date(
        from: DateComponents(year: 2026, month: 12, day: 24, hour: 19, minute: 30)
    )!

    private struct Stores {
        let routine: RoutineStore
        let book: PrayerBookStore
        let resume: PrayerResumeService
    }

    private func stores(_ name: String) throws -> Stores {
        let suite = "RoutineSnapshotTests.\(name)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        return Stores(
            routine: RoutineStore(defaults: defaults),
            book: PrayerBookStore(defaults: defaults),
            resume: PrayerResumeService(defaults: defaults)
        )
    }

    private func container() throws -> ModelContainer {
        try ModelContainer(
            for: PrayerSession.self, ConsecrationProgress.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test func routineAtEvening() throws {
        let stores = try stores("page")
        ScreenSnapshot.assertScreen(
            RoutineView(now: evening, store: stores.routine, book: stores.book, resume: stores.resume, mysteries: .joyful)
                .modelContainer(try container()),
            named: "routine-evening"
        )
    }

    /// The editor as EDIT opens it, on the routine everyone begins with
    @Test func routineEditor() throws {
        let stores = try stores("editor")
        ScreenSnapshot.assertScreen(
            RoutineEditSheet(store: stores.routine),
            named: "routine-editor"
        )
    }

    /// A time of day's own sheet: its name, hour and days
    @Test func routineTime() throws {
        let stores = try stores("time")
        ScreenSnapshot.assertScreen(
            RoutineTimeSheet(timeID: "evening", store: stores.routine),
            named: "routine-time"
        )
    }

    @Test func pillAtEvening() throws {
        let stores = try stores("pill")
        let screen = ZStack(alignment: .bottom) {
            AppColors.appGradient.ignoresSafeArea()

            RoutinePill(now: evening, store: stores.routine, book: stores.book, resume: stores.resume, mysteries: .joyful) { _ in }
                .padding(.horizontal, FootCard.sideInset)
                .padding(.bottom, 40)
        }
        .modelContainer(try container())

        ScreenSnapshot.assertScreen(screen, named: "routine-pill-evening")
    }
}
