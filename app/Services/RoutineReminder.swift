//
//  RoutineReminder.swift
//  Lumen Viae
//
//  The routine's reminders: a notification at a time of day's hour, for
//  each time the reader turned its reminder on (Abraham, 30 Dec 2026, on
//  what should take the place of the card above the tab bar: "We could
//  just simply keep a good notification system", then "A and B:
//  reminders and a dot"). Tapped, it opens the Routine tab on that time.
//
//  Each is a repeating request, so it comes whether or not the app was
//  opened since, and whether or not the time was already prayed: a
//  repeating request cannot be told to skip one day. It names the time
//  and the prayers kept in it, and nothing else: no line of ours, no
//  count, no day missed.
//
//  Apart from the daily reminder (`UserSettings`, `DailyReminder`) and
//  the Angelus bell (`PrayerBookStore`), which stay as they were.
//

import Foundation
import UserNotifications

enum RoutineReminder {

    nonisolated static let category = "LUMEN_ROUTINE"
    /// The time's id, in a request's `userInfo`
    nonisolated static let timeKey = "routineTime"

    /// A request's words: the time's name over its prayers' names
    static func words(for time: RoutineTime) -> (title: String, body: String) {
        let names = PrayerShortcut.decode(time.items).map(\.actName)
        return (time.title, ListFormatter.localizedString(byJoining: names))
    }

    /// The requests the routine asks for, ready to hand to the phone
    static func requests(for routine: Routine, silent: Bool = SilentTesting.isOn) -> [UNNotificationRequest] {
        routine.reminderSlots().compactMap { slot in
            guard let time = routine.times.first(where: { $0.id == slot.timeID }) else { return nil }
            let words = words(for: time)

            let content = UNMutableNotificationContent()
            content.title = words.title
            content.body = words.body
            content.sound = silent ? nil : .default
            content.categoryIdentifier = category
            content.userInfo[timeKey] = time.id

            var when = DateComponents()
            when.weekday = slot.weekday
            when.hour = slot.minutes / 60
            when.minute = slot.minutes % 60

            return UNNotificationRequest(
                identifier: slot.identifier,
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
            )
        }
    }

    /// Makes the phone's requests the routine's: those no longer asked
    /// for go, the rest are replaced under their own names. Never
    /// prompts; where the phone has not allowed notifications nothing is
    /// laid, and what stood is taken down.
    static func lay(_ routine: Routine, enabled: Bool) async {
        let center = UNUserNotificationCenter.current()
        let status = await center.notificationSettings().authorizationStatus
        let allowed = status == .authorized || status == .provisional
        let wanted = enabled && allowed ? requests(for: routine) : []
        let names = Set(wanted.map(\.identifier))
        let standing = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(Routine.reminderPrefix) && !names.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: standing)

        for request in wanted {
            try? await center.add(request)
        }
    }

    /// Whether the phone refuses notifications outright
    static func isRefused() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// Asks the phone once, when a time's reminder is first turned on.
    /// Whether notifications are allowed afterwards.
    static func ask() async -> Bool {
        let center = UNUserNotificationCenter.current()
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        default:
            return false
        }
    }
}
