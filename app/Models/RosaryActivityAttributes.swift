//
//  RosaryActivityAttributes.swift
//  Lumen Viae
//
//  The Rosary on the Lock Screen and in the Dynamic Island while it is
//  said aloud (a Live Activity): the Rosary's name, the mystery or the
//  part of the pendant, the prayer under the voice, and play and pause.
//  Shared with the widget extension, like `WidgetSnapshot`, through the
//  project's exception set: every word in it is written by the app, in
//  the app's language, so the extension says nothing of its own.
//

import ActivityKit
import AppIntents
import Foundation

nonisolated struct RosaryActivityAttributes: ActivityAttributes {

    nonisolated struct ContentState: Codable, Hashable, Sendable {
        /// The mystery's name, or "Opening Prayers" and "Closing Prayers"
        var title: String
        /// The prayer under the voice: "Hail Mary · 4 of 10", "Meditation"
        var line: String
        /// The count alone, for the Dynamic Island's narrow side: "4 of 10",
        /// or empty off the decades
        var count: String
        /// Whether the voice is praying, for the button's glyph
        var isPlaying: Bool
        /// The painting's file in the App Group's `activity` folder, or nil
        /// on the pendant, where the mark stands instead
        var painting: String?
    }

    /// The Rosary's own name: the set, or "The Audio Rosary"
    var rosary: String

    /// The folder in the App Group where the app leaves the painting
    /// thumbnails the activity shows
    static let paintingsFolder = "activity"
}

/// Play and pause from the Lock Screen and the Dynamic Island. A Live
/// Activity's intent runs in the app's own process, which hears the
/// notification and asks the Rosary to play or pause; compiled into the
/// widget extension too, where it does nothing but describe the button.
nonisolated struct ToggleRosaryIntent: LiveActivityIntent {

    static let title: LocalizedStringResource = "Pause or Continue the Rosary"
    static let isDiscoverable = false

    init() {}

    func perform() async throws -> some IntentResult {
        await MainActor.run {
            NotificationCenter.default.post(name: ToggleRosaryIntent.requested, object: nil)
        }
        return .result()
    }

    /// Posted in the app when the activity's button is pressed
    static let requested = Notification.Name("lumenviae.rosaryActivity.toggle")
}
