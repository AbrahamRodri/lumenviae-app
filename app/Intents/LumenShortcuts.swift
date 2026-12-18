//
//  LumenShortcuts.swift
//  Lumen Viae
//
//  The phrases Siri knows from the moment the app is installed. Their
//  Spanish is in AppShortcuts.xcstrings, where each set of phrases is kept
//  under its first.
//

import AppIntents

struct LumenShortcuts: AppShortcutsProvider {

    static let shortcutTileColor: ShortcutTileColor = .navy

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PrayTodaysRosaryIntent(),
            phrases: [
                "Pray today's Rosary in \(.applicationName)",
                "Pray the Rosary in \(.applicationName)",
                "Pray the Rosary with \(.applicationName)",
                "Start the Rosary in \(.applicationName)",
            ],
            shortTitle: "Pray Today's Rosary",
            systemImageName: "sun.max")
        AppShortcut(
            intent: PrayMysteriesIntent(),
            phrases: [
                "Pray the \(\.$mysteries) in \(.applicationName)",
                "Pray the \(\.$mysteries) with \(.applicationName)",
                "Pray the mysteries in \(.applicationName)",
            ],
            shortTitle: "Pray the Mysteries",
            systemImageName: "circle.hexagongrid")
        AppShortcut(
            intent: OpenPrayerIntent(),
            phrases: [
                "Open \(\.$prayer) in \(.applicationName)",
                "Pray \(\.$prayer) in \(.applicationName)",
                "Open a prayer in \(.applicationName)",
            ],
            shortTitle: "Open a Prayer",
            systemImageName: "book")
        AppShortcut(
            intent: OpenChantIntent(),
            phrases: [
                "Open the chant \(\.$chant) in \(.applicationName)",
                "Open a chant in \(.applicationName)",
            ],
            shortTitle: "Open a Chant",
            systemImageName: "music.note")
    }
}
