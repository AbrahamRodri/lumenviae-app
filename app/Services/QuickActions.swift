//
//  QuickActions.swift
//  Lumen Viae
//
//  The menu under the app's icon when it is pressed and held: today's
//  Rosary, the Rosary left off when there is one, Prayers and Chant. Each
//  opens one of the app's links. SwiftUI has no way to hear one, so the
//  scene's delegate does.
//

import CarPlay
import UIKit

enum QuickActions {

    struct Action: Equatable {
        let title: String
        var detail: String? = nil
        let icon: String
        let link: URL
    }

    /// The Rosary left off today that `rosary/continue` would take up
    static var leftOff: InProgressPrayer? {
        guard let session = PrayerResumeService.shared.inProgress,
              session.isContinued(by: session.act) else { return nil }
        return session
    }

    static func actions(leftOff: InProgressPrayer?) -> [Action] {
        var actions = [
            Action(
                title: String(localized: "Pray Today's Rosary", comment: "Pray button tray and its editor: the name of a devotional act the Pray button can open"),
                icon: "lv-rosary", link: AppLink.prayTodaysRosary)
        ]
        if let leftOff {
            let mysteries = MysteryCategory(fromAPIString: leftOff.category).map { MysteryData.mysteries(for: $0) } ?? []
            actions.append(Action(
                title: String(localized: "Continue the Rosary"),
                detail: mysteries.indices.contains(leftOff.mysteryIndex) ? mysteries[leftOff.mysteryIndex].name : nil,
                icon: "ph-play-fill", link: AppLink.continueRosary))
        }
        return actions + [
            Action(title: String(localized: "Prayers"), icon: "lv-prayer-book", link: AppLink.prayers),
            Action(title: String(localized: "Chant"), icon: "ph-music-note", link: AppLink.chants),
        ]
    }

    /// Sets the menu: at launch, and as the app is left, so it names the
    /// Rosary left off
    static func refresh() {
        UIApplication.shared.shortcutItems = actions(leftOff: leftOff).map { action in
            UIApplicationShortcutItem(
                type: action.link.absoluteString, localizedTitle: action.title, localizedSubtitle: action.detail,
                icon: UIApplicationShortcutIcon(templateImageName: action.icon))
        }
    }

    static func open(_ item: UIApplicationShortcutItem) {
        guard let link = URL(string: item.type) else { return }
        AppLinkInbox.shared.receive(link)
    }
}

// MARK: - Hearing them

/// Gives each scene the delegate that hears a quick action
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication, configurationForConnecting session: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        // One that launched the app comes here and not to the scene
        if let item = options.shortcutItem { QuickActions.open(item) }
        // The car's screen (`CarPlaySceneDelegate`), which iOS asks for only
        // of an app Apple has granted CarPlay
        if session.role == .carTemplateApplication {
            let configuration = UISceneConfiguration(name: "CarPlay", sessionRole: session.role)
            configuration.sceneClass = CPTemplateApplicationScene.self
            configuration.delegateClass = CarPlaySceneDelegate.self
            return configuration
        }
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = QuickActionSceneDelegate.self
        return configuration
    }
}

final class QuickActionSceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(
        _ windowScene: UIWindowScene, performActionFor item: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        QuickActions.open(item)
        completionHandler(true)
    }
}
