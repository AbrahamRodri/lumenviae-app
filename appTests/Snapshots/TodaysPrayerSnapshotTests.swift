//
//  TodaysPrayerSnapshotTests.swift
//  appTests
//
//  Home's Mass & Hours section on the page gradient, at the design size
//  and at the app's largest text, on a fixed morning with a known feast.
//

import SwiftUI
import Testing

@testable import app

@Suite(
    "Mass & Hours on Home snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct TodaysPrayerSnapshotTests {

    init() async {
        await ScreenSnapshot.preloadPaintings()
    }

    /// Tuesday 13 October 2026, half past nine: the hour of Terce
    private let morning: Date = {
        var parts = DateComponents()
        parts.year = 2026
        parts.month = 10
        parts.day = 13
        parts.hour = 9
        parts.minute = 30
        return Calendar.current.date(from: parts)!
    }()

    /// The feast of the day as the missal serves it
    private let today = TodayInChurch(
        proper: MissalProper(
            info: MissalInfo(
                id: nil, title: "St. Edward", description: nil, date: nil, rank: 3, colors: ["w"],
                tempora: nil, tags: nil, commemorations: nil
            ),
            sections: []
        )
    )

    private var screen: some View {
        ZStack(alignment: .top) {
            AppColors.appGradient.ignoresSafeArea()

            TodaysPrayerSection(today: today, now: morning)
                .padding(.horizontal, 20)
                .padding(.top, 24)
        }
    }

    @Test func massAndHours() {
        ScreenSnapshot.assertScreen(screen, named: "home-mass-and-hours")
    }

    /// The app's largest text: nothing is cut
    @Test func largestText() {
        ScreenSnapshot.assertScreen(
            screen.dynamicTypeSize(DynamicTypeSize.appMaximum),
            named: "home-mass-and-hours-largest-text"
        )
    }
}
