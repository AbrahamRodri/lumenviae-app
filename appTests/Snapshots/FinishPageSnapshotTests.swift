//
//  FinishPageSnapshotTests.swift
//  appTests
//
//  The page after the Rosary's last Amen, drawn at rest from fixed words:
//  each set of mysteries' painting, an ordinary day and a milestone's, a
//  small phone, and the largest text. The motion is not drawn: the
//  snapshots hold every animation finished.
//

import SwiftUI
import Testing

@testable import app

@Suite(
    "Finish page snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct FinishPageSnapshotTests {

    init() async {
        await ScreenSnapshot.preloadPaintings()
    }

    private static let quote = RosaryQuote(
        text: "Give me an army saying the Rosary and I will conquer the world.",
        author: "Bl. Pius IX"
    )

    /// As long a line as the catalog holds
    private static let longQuote = RosaryQuotes.all.max { $0.text.count < $1.text.count }!

    private func page(
        _ category: MysteryCategory, days: Int, milestone: Bool = false, quote: RosaryQuote = quote,
        intention: String? = nil
    ) -> PrayerCompletionPage {
        PrayerCompletionPage(
            category: category,
            streak: FinishedStreak(days: days, milestone: milestone ? StreakMilestone.milestone(reachedAt: days) : nil),
            quote: quote,
            onDone: {},
            onReflect: {},
            intention: intention,
            onInvite: {}
        )
    }

    @Test(arguments: MysteryCategory.allCases)
    func everySet(_ category: MysteryCategory) {
        ScreenSnapshot.assertScreen(page(category, days: 12), named: "finish-\(category.rawValue)")
    }

    @Test func theFirstDay() {
        ScreenSnapshot.assertScreen(page(.joyful, days: 1), named: "finish-first-day")
    }

    @Test func onAMilestoneDay() {
        ScreenSnapshot.assertScreen(page(.joyful, days: 9, milestone: true), named: "finish-milestone")
    }

    @Test func withAnIntention() {
        ScreenSnapshot.assertScreen(
            page(.joyful, days: 12, intention: "For my mother, and for everyone who is caring for her this week"),
            named: "finish-intention")
    }

    @Test func onASmallPhone() {
        ScreenSnapshot.assertScreen(
            page(.sorrowful, days: 12), named: "finish-small", on: ScreenSnapshot.iPhoneSE)
    }

    /// The most the page is ever asked to hold: DONE still stands under it
    @Test func atTheLargestTextOnASmallPhone() {
        ScreenSnapshot.assertScreen(
            page(.sevenSorrows, days: 54, milestone: true, quote: Self.longQuote)
                .dynamicTypeSize(DynamicTypeSize.appMaximum),
            named: "finish-small-largest-text", on: ScreenSnapshot.iPhoneSE)
    }

    @Test func atTheLargestText() {
        ScreenSnapshot.assertScreen(
            page(.sevenSorrows, days: 54, milestone: true).dynamicTypeSize(DynamicTypeSize.appMaximum),
            named: "finish-largest-text")
    }
}
