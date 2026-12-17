//
//  PrayerIntents.swift
//  Lumen Viae
//
//  The doors into the app from outside it: Siri, the Shortcuts app,
//  Spotlight and the Action button (App Intents and App Shortcuts), and
//  the Home Screen icon's held menu (`QuickActions`). Every one opens a
//  `lumenviae://` link through `AppLinkInbox`, the way a widget does, so
//  each lands where that link lands (`AppRouter.open`) and none can open
//  over a prayer under way.
//

import AppIntents
import Foundation

/// The pages the app can be opened on from outside, by their links
nonisolated enum OutsideDoor: String, CaseIterable, Sendable {
    /// The Rosary left off today, else today's mysteries' page
    case rosary = "rosary/continue"
    case angelus = "prayer/angelus"
    case hours = "office/now"
    case mass = "missal/today"

    /// `AppRouter.linkScheme`, written out: the router is the main actor's
    var url: URL? { URL(string: "lumenviae://\(rawValue)") }

    /// Hands the link to the app, which opens it once Home is drawn
    @MainActor
    func open() {
        guard let url else { return }
        AppLinkInbox.shared.receive(url)
    }
}

nonisolated struct PrayRosaryIntent: AppIntent {
    static let title: LocalizedStringResource = LocalizedStringResource(
        "Pray the Rosary",
        comment: "Siri and Shortcuts: the name of the act that opens the Rosary")
    static let description = IntentDescription(LocalizedStringResource(
        "Takes up the Rosary left off today, or opens today's mysteries.",
        comment: "Shortcuts app: what Pray the Rosary does"))
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        OutsideDoor.rosary.open()
        return .result()
    }
}

nonisolated struct PrayAngelusIntent: AppIntent {
    static let title: LocalizedStringResource = LocalizedStringResource(
        "Pray the Angelus",
        comment: "Siri and Shortcuts: the name of the act that opens the Angelus")
    static let description = IntentDescription(LocalizedStringResource(
        "Opens the Angelus, or in Eastertide the Queen of Heaven, to pray along.",
        comment: "Shortcuts app: what Pray the Angelus does"))
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        OutsideDoor.angelus.open()
        return .result()
    }
}

nonisolated struct OpenHoursIntent: AppIntent {
    static let title: LocalizedStringResource = LocalizedStringResource(
        "Open Hours of Prayer",
        comment: "Siri and Shortcuts: the name of the act that opens the Divine Office at the hour now")
    static let description = IntentDescription(LocalizedStringResource(
        "Opens the Divine Office at the hour now.",
        comment: "Shortcuts app: what Open Hours of Prayer does"))
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        OutsideDoor.hours.open()
        return .result()
    }
}

nonisolated struct OpenMassIntent: AppIntent {
    static let title: LocalizedStringResource = LocalizedStringResource(
        "Open Today's Mass",
        comment: "Siri and Shortcuts: the name of the act that opens the day's Mass in the Missal")
    static let description = IntentDescription(LocalizedStringResource(
        "Opens the day's traditional Latin Mass.",
        comment: "Shortcuts app: what Open Today's Mass does"))
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        OutsideDoor.mass.open()
        return .result()
    }
}

/// What Siri hears and Spotlight shows without any setting up. Every
/// phrase carries the app's name, as App Shortcuts require.
nonisolated struct LumenViaeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PrayRosaryIntent(),
            phrases: [
                "Pray the Rosary with \(.applicationName)",
                "Pray the Rosary in \(.applicationName)",
                "Continue my Rosary in \(.applicationName)",
                "Pray today's Rosary with \(.applicationName)",
            ],
            shortTitle: LocalizedStringResource("Pray the Rosary", comment: "Spotlight and Shortcuts: the Rosary's tile"),
            systemImageName: "circle.dotted")
        AppShortcut(
            intent: PrayAngelusIntent(),
            phrases: [
                "Pray the Angelus with \(.applicationName)",
                "Pray the Angelus in \(.applicationName)",
            ],
            shortTitle: LocalizedStringResource("The Angelus", comment: "Spotlight and Shortcuts: the Angelus's tile"),
            systemImageName: "bell")
        AppShortcut(
            intent: OpenHoursIntent(),
            phrases: [
                "Open Hours of Prayer in \(.applicationName)",
                "Pray the Hours with \(.applicationName)",
            ],
            shortTitle: LocalizedStringResource("Hours of Prayer", comment: "Spotlight and Shortcuts: the Divine Office's tile"),
            systemImageName: "clock")
        AppShortcut(
            intent: OpenMassIntent(),
            phrases: [
                "Open today's Mass in \(.applicationName)",
                "Show today's Mass in \(.applicationName)",
            ],
            shortTitle: LocalizedStringResource("Today's Mass", comment: "Spotlight and Shortcuts: the day's Mass's tile"),
            systemImageName: "book")
    }

    static let shortcutTileColor: ShortcutTileColor = .navy
}
