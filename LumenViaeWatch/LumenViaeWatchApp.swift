//
//  LumenViaeWatchApp.swift
//  Lumen Viae on Apple Watch
//
//  Today's mysteries on the wrist, prayed bead by bead with the phone
//  near or away (`docs/ai/watch.md`).
//

import SwiftUI

@main
struct LumenViaeWatchApp: App {

    @State private var prayer = WatchPrayer()

    init() { PhoneLink.shared.start() }

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $prayer.path) {
                TodayPage(prayer: prayer)
                    .navigationDestination(for: WatchPrayer.Page.self) { _ in
                        PrayPages(prayer: prayer)
                    }
            }
        }
    }
}
