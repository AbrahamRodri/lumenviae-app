//
//  ReminderPainting.swift
//  Lumen Viae
//
//  The daily reminder as more than a line of text: the painting of the
//  day's mysteries beside it, and when it is held, two acts. Pray Now
//  opens the Rosary left off today, else today's mysteries; In an Hour
//  sends the same reminder again an hour later, without opening the app.
//  A plain tap opens the app where it was, as it always has.
//

import Foundation
import UserNotifications

@MainActor
enum DailyReminderExtras {

    nonisolated static let category = "LUMEN_DAILY_REMINDER"
    nonisolated static let prayNow = "LUMEN_DAILY_REMINDER_PRAY"
    nonisolated static let inAnHour = "LUMEN_DAILY_REMINDER_LATER"
    /// The one reminder sent again an hour on; a second In an Hour replaces it
    static let laterIdentifier = "lumenviae.dailyReminder.later"

    /// Where the Rosary is opened from Pray Now, as a widget opens it
    static let prayURL = URL(string: "lumenviae://rosary/continue")!

    /// The two acts, registered once at launch. Only the reminder has a
    /// category with acts, so the set holds it alone.
    static func registerActions() {
        let pray = UNNotificationAction(
            identifier: prayNow,
            title: String(localized: "Pray Now", comment: "Daily reminder, held: opens the Rosary"),
            options: [.foreground])
        let later = UNNotificationAction(
            identifier: inAnHour,
            title: String(localized: "In an Hour", comment: "Daily reminder, held: reminds again an hour from now"),
            options: [])
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: category, actions: [pray, later], intentIdentifiers: [], options: [])
        ])
    }

    /// The next day that falls on `weekday` (1 is Sunday), today included
    static func nextDate(onWeekday weekday: Int, from now: Date = Date(), calendar: Calendar = .current) -> Date {
        if calendar.component(.weekday, from: now) == weekday { return now }
        return calendar.nextDate(
            after: now, matching: DateComponents(weekday: weekday), matchingPolicy: .nextTime) ?? now
    }

    /// The painting of the mysteries prayed on `date`, as an attachment.
    /// The small copy is made once per painting and kept in Caches; each
    /// request gets its own copy, since the system moves the file it is given.
    static func painting(for date: Date) -> UNNotificationAttachment? {
        let name = ScheduleService.category(for: date).cardImageName
        let fileManager = FileManager.default
        guard let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        let folder = caches.appendingPathComponent("reminder-paintings", isDirectory: true)
        let kept = folder.appendingPathComponent("\(name).jpg")
        if !fileManager.fileExists(atPath: kept.path) {
            guard let data = PaintingThumbnail.jpeg(named: name, longestSide: 720) else { return nil }
            try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
            guard (try? data.write(to: kept, options: .atomic)) != nil else { return nil }
        }
        let copy = fileManager.temporaryDirectory.appendingPathComponent("reminder-\(UUID().uuidString).jpg")
        guard (try? fileManager.copyItem(at: kept, to: copy)) != nil else { return nil }
        return try? UNNotificationAttachment(identifier: "painting", url: copy, options: nil)
    }

    /// Sends `content` again an hour from now, with today's painting
    static func remindAgain(_ content: UNNotificationContent) {
        let again = UNMutableNotificationContent()
        again.title = content.title
        again.body = content.body
        again.sound = content.sound
        again.categoryIdentifier = category
        if let painting = painting(for: Date()) { again.attachments = [painting] }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: laterIdentifier, content: again, trigger: trigger))
    }
}
