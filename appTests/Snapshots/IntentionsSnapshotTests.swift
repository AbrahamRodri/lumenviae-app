//
//  IntentionsSnapshotTests.swift
//  appTests
//
//  My Intentions with three prayed for and one answered, the page with
//  none written, and the sheet a Rosary, a novena and a prayer choose
//  from, with one of the three chosen. Drawn from a list of their own,
//  never the reader's. See ScreenSnapshot.swift for how to record again.
//

import SwiftUI
import Testing

@testable import app

@Suite(
    "My Intentions snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct IntentionsSnapshotTests {

    /// 22 December 2026, noon in UTC
    private let now = Date(timeIntervalSince1970: 1_797_940_800)
    private let written: IntentionStore
    private let empty: IntentionStore

    init() async {
        await ScreenSnapshot.preloadPaintings()
        func store(_ name: String) -> IntentionStore {
            let defaults = UserDefaults(suiteName: name)!
            defaults.removePersistentDomain(forName: name)
            return IntentionStore(defaults: defaults)
        }
        empty = store("IntentionsSnapshotTests.empty")
        written = store("IntentionsSnapshotTests")
        let day: TimeInterval = 86_400
        let work = written.add("Steady work for my brother", now: now.addingTimeInterval(-60 * day))
        written.markAnswered(work!.id, now: now.addingTimeInterval(-5 * day))
        written.add("In thanksgiving for our children", now: now.addingTimeInterval(-30 * day))
        written.add("For Anna, and her baby to be born well", now: now.addingTimeInterval(-19 * day))
        written.add("Dad's surgery", now: now.addingTimeInterval(-7 * day))
    }

    // Drawn without its NavigationStack: inside one the snapshot harness
    // draws a blank screen for this page, so its Back and + are not shown
    @Test func page() {
        ScreenSnapshot.assertScreen(
            IntentionsView(store: written, now: now), named: "intentions")
    }

    @Test func pageWithAnsweredOpen() {
        ScreenSnapshot.assertScreen(
            IntentionsView(store: written, now: now, showsAnswered: true), named: "intentions-answered")
    }

    @Test func pageWithNone() {
        ScreenSnapshot.assertScreen(
            IntentionsView(store: empty, now: now), named: "intentions-empty")
    }

    @Test func choosing() {
        ScreenSnapshot.assertScreen(
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                PrayForSheet(intention: .constant("Dad's surgery"), store: written)
                    .frame(height: 560)
                    .background(AppColors.cardBackground)
            }
            .background(AppColors.background),
            named: "pray-for-sheet")
    }
}
