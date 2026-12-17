//
//  QuickActions.swift
//  Lumen Viae
//
//  The Home Screen icon's held menu: the Rosary, the Angelus, the Hours
//  and the day's Mass, each opening its `OutsideDoor`. Set again each
//  time the app comes forward, so the Angelus is named as the season
//  names it (the Queen of Heaven in Eastertide).
//
//  A held icon's choice reaches a scene delegate, which a SwiftUI app has
//  only when it names one (`LumenAppDelegate`). One that launched the app
//  arrives with the scene's connection instead.
//

import UIKit

@MainActor
enum QuickActions {

    nonisolated static let doorKey = "door"

    static var items: [UIApplicationShortcutItem] {
        [
            item(.rosary, title: String(
                localized: "Pray the Rosary",
                comment: "Home Screen icon's held menu: opens the Rosary left off today, or today's mysteries"),
                 glyph: "lv-rosary"),
            item(.angelus, title: PrayerShortcut.angelusTitle, glyph: "lv-bell"),
            item(.hours, title: String(
                localized: "Hours of Prayer",
                comment: "Pray button tray and its editor: the name of a devotional act the Pray button can open"),
                 glyph: "ph-clock"),
            item(.mass, title: String(
                localized: "Today's Mass",
                comment: "Home Screen icon's held menu: opens the day's Mass in the Missal"),
                 glyph: "ch-altar"),
        ]
    }

    private static func item(_ door: OutsideDoor, title: String, glyph: String) -> UIApplicationShortcutItem {
        UIApplicationShortcutItem(
            type: "org.lumenviae.door.\(door)",
            localizedTitle: title,
            localizedSubtitle: nil,
            icon: UIApplicationShortcutIcon(templateImageName: glyph),
            userInfo: [doorKey: door.rawValue as NSString])
    }

    /// Sets the menu as it stands today
    static func refresh() {
        UIApplication.shared.shortcutItems = items
    }

    /// Opens the item's page; false for an item the app does not know
    @discardableResult
    static func handle(_ item: UIApplicationShortcutItem) -> Bool {
        guard let raw = item.userInfo?[doorKey] as? String,
              let door = OutsideDoor(rawValue: raw) else { return false }
        door.open()
        return true
    }
}

/// Names the scene delegate that hears the held icon's choices
final class LumenAppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        // A choice that launched the app
        if let item = options.shortcutItem { QuickActions.handle(item) }
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = QuickActionSceneDelegate.self
        return configuration
    }
}

final class QuickActionSceneDelegate: NSObject, UIWindowSceneDelegate {

    /// A choice made while the app was already running
    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        completionHandler(QuickActions.handle(shortcutItem))
    }
}
