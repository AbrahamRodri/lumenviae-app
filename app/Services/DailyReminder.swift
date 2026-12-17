//
//  DailyReminder.swift
//  Lumen Viae
//
//  What the daily prayer reminder carries besides its words: the painting
//  of the day's mysteries, and two answers, Pray Now and Remind Me in an
//  Hour. `UserSettings` schedules the week and `PrayerNotificationRouter`
//  hears the answers.
//

import Foundation
import UIKit
import UserNotifications

enum DailyReminder {

    nonisolated static let category = "LUMEN_REMINDER"
    nonisolated static let prayNowAction = "LUMEN_PRAY_NOW"
    nonisolated static let laterAction = "LUMEN_REMIND_LATER"

    /// The reminder asked for again in an hour; one at a time
    nonisolated static let laterIdentifier = "lumenviae.dailyReminder.later"
    nonisolated static let laterDelay: TimeInterval = 60 * 60

    /// Where Pray Now goes: today's Rosary, straight to prayer
    nonisolated static let prayNowLink = URL(string: "lumenviae://rosary/pray")!

    /// The painting's name in the notification's `userInfo`, so the
    /// reminder an hour on can carry it again
    nonisolated static let paintingKey = "painting"

    // MARK: - The answers

    /// Tells the system the reminder's two answers. Called at launch; the
    /// app's other notifications have none.
    static func registerActions() {
        let prayNow = UNNotificationAction(
            identifier: prayNowAction,
            title: String(localized: "Pray Now", comment: "Daily prayer reminder notification: the button under it that opens today's Rosary"),
            options: [.foreground])
        let later = UNNotificationAction(
            identifier: laterAction,
            title: String(localized: "Remind Me in an Hour", comment: "Daily prayer reminder notification: the button under it that sends the reminder again an hour later"))
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: category, actions: [prayNow, later], intentIdentifiers: [])
        ])
    }

    /// Sends the same reminder again in an hour
    nonisolated static func remindLater(_ given: UNNotificationContent) async {
        guard let content = given.mutableCopy() as? UNMutableNotificationContent else { return }
        // The attachment's file belongs to the notification answered, so
        // the new one brings its own
        content.attachments = []
        let painting = await attachments(for: [given.userInfo[paintingKey] as? String])[0]
        let request = UNNotificationRequest(
            identifier: laterIdentifier,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: laterDelay, repeats: false))
        await send(request, with: painting) { try await UNUserNotificationCenter.current().add($0) }
    }

    /// Hands the system a reminder with its painting; without it if the
    /// painting is refused, since the reminder matters more
    nonisolated static func send(
        _ request: UNNotificationRequest, with painting: [UNNotificationAttachment],
        add: (UNNotificationRequest) async throws -> Void
    ) async {
        defer { discard(painting) }
        if !painting.isEmpty, let content = request.content.mutableCopy() as? UNMutableNotificationContent {
            content.attachments = painting
            let painted = UNNotificationRequest(
                identifier: request.identifier, content: content, trigger: request.trigger)
            if (try? await add(painted)) != nil { return }
        }
        try? await add(request)
    }

    /// Removes the files made for the system, which keeps copies of its own
    nonisolated static func discard(_ painting: [UNNotificationAttachment]) {
        for attachment in painting { try? FileManager.default.removeItem(at: attachment.url) }
    }

    /// A Rosary has been prayed, or reminders were turned off: the one
    /// asked for in an hour is not sent
    nonisolated static func cancelLater() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [laterIdentifier])
    }

    // MARK: - The painting

    /// The mysteries prayed when the weekday's reminder next rings. Before
    /// four in the morning that is still the day before (`PrayerDay`).
    static func mysteries(
        weekday: Int, hour: Int, minute: Int, after now: Date = ScheduleService.today,
        calendar: Calendar = .current,
        schedule: MysterySchedule = UserSettings.shared.mysterySchedule
    ) -> MysteryCategory? {
        let rings = DateComponents(hour: hour, minute: minute, weekday: weekday)
        guard let next = calendar.nextDate(after: now, matching: rings, matchingPolicy: .nextTime) else { return nil }
        return ScheduleService.category(
            for: PrayerDay.day(of: next, calendar: calendar), calendar: calendar, schedule: schedule)
    }

    /// A painting to attach for each name, in order; none where there is no
    /// such painting. Each is a file of its own: the system takes the file
    /// it is given.
    @concurrent
    nonisolated static func attachments(for names: [String?]) async -> [[UNNotificationAttachment]] {
        let files = FileManager.default
        guard let caches = files.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return names.map { _ in [] }
        }
        let folder = caches.appendingPathComponent("reminder-paintings")
        WidgetSnapshotStore.copyPaintings(Set(names.compactMap(\.self)), into: folder)
        return names.map { name in
            guard let name else { return [] }
            let kept = folder.appendingPathComponent("\(name).jpg")
            let given = files.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).jpg")
            guard (try? files.copyItem(at: kept, to: given)) != nil else { return [] }
            let options = UIImage(contentsOfFile: kept.path).map {
                [UNNotificationAttachmentOptionsThumbnailClippingRectKey:
                    thumbnail(of: $0.size).dictionaryRepresentation]
            }
            return (try? UNNotificationAttachment(identifier: name, url: given, options: options)).map { [$0] } ?? []
        }
    }

    /// The square of a painting its small picture shows, in fractions of
    /// its sides: as wide as it can be, about a point a quarter down, where
    /// the faces are
    nonisolated static func thumbnail(of size: CGSize) -> CGRect {
        guard size.width > 0, size.height > 0 else { return CGRect(x: 0, y: 0, width: 1, height: 1) }
        let side = min(size.width, size.height)
        let width = side / size.width
        let height = side / size.height
        return CGRect(
            x: (1 - width) / 2, y: min(max(0.25 - height / 2, 0), 1 - height),
            width: width, height: height)
    }
}
