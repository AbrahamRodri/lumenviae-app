//
//  InvitationReminder.swift
//  Lumen Viae
//
//  The one reminder an invitation offers: at the hour it names, on this
//  phone only. It says which mysteries, never the intention, since it
//  stands on the lock screen; a tap opens the same Rosary's page.
//

import Foundation
import UserNotifications

enum InvitationReminder {

    nonisolated static let category = "LUMEN_INVITATION"
    nonisolated static let linkKey = "link"

    /// Where the offer stands
    enum Standing: Equatable {
        case offered
        case set
        /// Notifications are off for the app
        case refused
    }

    /// The same Rosary at the same hour is one reminder
    static func identifier(of invitation: RosaryInvitation) -> String? {
        guard let time = invitation.time, let mysteries = invitation.category, let form = invitation.form
        else { return nil }
        return "invitation.\(Int(time.timeIntervalSince1970)).\(mysteries.rawValue).\(form.word)"
    }

    /// Whether the hour is still ahead, and so worth an offer
    static func isOffered(_ invitation: RosaryInvitation, now: Date = Date()) -> Bool {
        guard let time = invitation.time else { return false }
        return identifier(of: invitation) != nil && time.timeIntervalSince(now) > 60
    }

    static func standing(of invitation: RosaryInvitation) async -> Standing {
        guard let id = identifier(of: invitation) else { return .offered }
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        return pending.contains { $0.identifier == id } ? .set : .offered
    }

    /// Sets it, asking for notifications the first time
    static func set(_ invitation: RosaryInvitation) async -> Standing {
        guard isOffered(invitation), let request = request(for: invitation) else { return .offered }
        let center = UNUserNotificationCenter.current()
        var status = await center.notificationSettings().authorizationStatus
        if status == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
            status = await center.notificationSettings().authorizationStatus
        }
        guard status == .authorized || status == .provisional || status == .ephemeral else { return .refused }
        do {
            try await center.add(request)
            return .set
        } catch {
            return .offered
        }
    }

    static func remove(_ invitation: RosaryInvitation) {
        guard let id = identifier(of: invitation) else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    /// An interval and not a clock time, so it comes at the one hour all
    /// of them pray wherever the phone has travelled
    static func request(for invitation: RosaryInvitation, now: Date = Date()) -> UNNotificationRequest? {
        guard let id = identifier(of: invitation), let time = invitation.time, let mysteries = invitation.category,
            let link = invitation.appURL, time > now
        else { return nil }
        let content = UNMutableNotificationContent()
        content.title = String(
            localized: "Time to Pray Together", comment: "Invitation's reminder: the notification's title")
        content.body = String(
            localized: "The \(mysteries.devotionTitle), at the hour you were invited to pray them.",
            comment: "Invitation's reminder: the notification's words; the name of the mysteries")
        content.sound = SilentTesting.isOn ? nil : .default
        content.categoryIdentifier = category
        content.userInfo = [linkKey: link.absoluteString]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: time.timeIntervalSince(now), repeats: false)
        return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
    }
}
