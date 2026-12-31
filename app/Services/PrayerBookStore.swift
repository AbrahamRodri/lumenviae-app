//
//  PrayerBookStore.swift
//  Lumen Viae
//
//  What the reader has made of the Prayer Book, kept on the device: the
//  prayers kept with a ribbon, the prayers they know by heart, which of
//  the orders of prayer have been offered today, whether the book prays
//  aloud, and whether the Angelus bell rings.
//
//  Nothing here counts against anyone. A ribbon is a place, a prayer
//  known by heart is the reader's own mark, and an order offered today is
//  forgotten tomorrow morning — never carried forward as a streak.
//

import Foundation
import UserNotifications

@Observable
final class PrayerBookStore {

    static let shared = PrayerBookStore()

    private let defaults: UserDefaults

    private enum Key {
        static let ribbons = "prayerBook.ribbons"
        static let byHeart = "prayerBook.byHeart"
        static let offered = "prayerBook.offered"
        static let offeredAt = "prayerBook.offeredAt"
        static let aloud = "prayerBook.aloud"
        static let angelusBell = "prayerBook.angelusBell"
        static let recent = "prayerBook.recent"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        ribbons = defaults.stringArray(forKey: Key.ribbons) ?? []
        byHeart = Set(defaults.stringArray(forKey: Key.byHeart) ?? [])
        offered = (defaults.dictionary(forKey: Key.offered) as? [String: String]) ?? [:]
        offeredAt = (defaults.dictionary(forKey: Key.offeredAt) as? [String: Date]) ?? [:]
        praysAloud = defaults.object(forKey: Key.aloud) as? Bool ?? true
        hasChosenAloud = defaults.object(forKey: Key.aloud) != nil
        angelusBell = defaults.bool(forKey: Key.angelusBell)
        recent = (defaults.stringArray(forKey: Key.recent) ?? []).compactMap { RecentPrayer(stored: $0) }
    }

    // MARK: - Ribbons

    /// The prayers kept with a ribbon, the one kept last first
    private(set) var ribbons: [String] {
        didSet { defaults.set(ribbons, forKey: Key.ribbons) }
    }

    func isKept(_ prayerID: String) -> Bool {
        ribbons.contains(prayerID)
    }

    func toggleRibbon(_ prayerID: String) {
        if let index = ribbons.firstIndex(of: prayerID) {
            ribbons.remove(at: index)
        } else {
            ribbons.insert(prayerID, at: 0)
        }
    }

    /// The ribbons as another of the reader's iPhones left them
    func replaceRibbons(with prayerIDs: [String]) {
        if Set(prayerIDs) != Set(ribbons) { ribbons = prayerIDs }
    }

    /// The kept prayers the book still carries, in the order kept
    var keptPrayers: [BookPrayer] {
        // Through the pray-along's lookup, so a prayer of the reader's own
        // saved with its menu stands here too
        ribbons.compactMap { PrayAlongLaunch.resolve($0) }
    }

    // MARK: - By Heart

    /// The prayers the reader has said are theirs by heart. Only ever a
    /// mark they make; the book never asks how many are left.
    private(set) var byHeart: Set<String> {
        didSet { defaults.set(Array(byHeart).sorted(), forKey: Key.byHeart) }
    }

    func isByHeart(_ prayerID: String) -> Bool {
        byHeart.contains(prayerID)
    }

    func setByHeart(_ prayerID: String, _ known: Bool) {
        if known { byHeart.insert(prayerID) } else { byHeart.remove(prayerID) }
    }

    func replaceByHeart(with prayerIDs: Set<String>) {
        if prayerIDs != byHeart { byHeart = prayerIDs }
    }

    // MARK: - Offered Today

    /// Order id → the day it was last prayed through to its Amen
    private var offered: [String: String] {
        didSet { defaults.set(offered, forKey: Key.offered) }
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// The prayer day (`PrayerDay`), not the calendar's: it turns at four
    /// in the morning, so Night Prayers said at half past twelve are
    /// offered for the night they close, and the next evening's page still
    /// asks for that evening's — the same day a Rosary said beside them
    /// counts for. Stored as its date, as it always was.
    private static func stamp(_ date: Date) -> String {
        dayFormatter.timeZone = .current
        return dayFormatter.string(from: PrayerDay.day(of: date))
    }

    /// Order id → the moment it was last prayed through to its Amen.
    /// Kept beside the day, never in its place: the rule of prayer counts
    /// an order once a prayer day (`wasOffered`), while the Prayers page
    /// keeps the Angelus's two bells apart, and a noon Angelus is not the
    /// evening's (`PrayerBook.isOfferedNow`).
    private var offeredAt: [String: Date] {
        didSet { defaults.set(offeredAt, forKey: Key.offeredAt) }
    }

    /// An order prayed through to its Amen. The rule of prayer asks
    /// about the day's three by this.
    func markOffered(_ orderID: String, on date: Date = PrayerDay.now) {
        offered[orderID] = Self.stamp(date)
        offeredAt[orderID] = date
    }

    /// When an order was last prayed through to its Amen, or nil if this
    /// install never kept the moment (an order offered before it did)
    func lastOffered(_ orderID: String) -> Date? {
        offeredAt[orderID]
    }

    func wasOffered(_ orderID: String, on date: Date = PrayerDay.now) -> Bool {
        offered[orderID] == Self.stamp(date)
    }

    // MARK: - Prayed Recently

    /// What was opened to pray: an order of prayer, or one prayer alone
    enum RecentPrayer: Hashable {
        case order(String)
        case prayer(String)

        init?(stored: String) {
            let parts = stored.split(separator: ":", maxSplits: 1).map(String.init)
            guard parts.count == 2, !parts[1].isEmpty else { return nil }
            switch parts[0] {
            case "order": self = .order(parts[1])
            case "prayer": self = .prayer(parts[1])
            default: return nil
            }
        }

        var stored: String {
            switch self {
            case .order(let id): "order:\(id)"
            case .prayer(let id): "prayer:\(id)"
            }
        }
    }

    /// What was prayed lately, the latest first, each once. Explore's
    /// Prayers shelf gives these the places of its least needed defaults.
    /// Kept on the device only, and never counted.
    private(set) var recent: [RecentPrayer] {
        didSet { defaults.set(recent.map(\.stored), forKey: Key.recent) }
    }

    static let recentLimit = 8

    /// The day's three hours, alone or as their one prayer: Home names
    /// the hour's own, so they are never kept here, and so never take a
    /// place on Explore's shelf without being shown
    static let unkeptRecents: Set<RecentPrayer> = [
        .order(PrayerBook.morningOrderID), .order(PrayerBook.angelusOrderID), .order(PrayerBook.nightOrderID),
        .prayer("angelus"), .prayer("regina_caeli"),
    ]

    /// The pray-along screen opened on an order or a prayer
    func notePrayed(launch: PrayAlongLaunch) {
        // The reader's playlists keep a page of their own, not a place
        // among the book's recent prayers
        guard !launch.isPlaylist else { return }
        if let orderID = launch.orderID {
            notePrayed(.order(orderID))
        } else if launch.prayerIDs.count == 1, let id = launch.prayerIDs.first {
            notePrayed(.prayer(id))
        }
    }

    func notePrayed(_ prayed: RecentPrayer) {
        guard !Self.unkeptRecents.contains(prayed) else { return }
        var list = recent
        list.removeAll { $0 == prayed }
        list.insert(prayed, at: 0)
        if list.count > Self.recentLimit {
            list.removeLast(list.count - Self.recentLimit)
        }
        recent = list
    }

    // MARK: - Praying Aloud

    /// Whether the pray-along screen speaks the prayers, once the reader
    /// has chosen; the last choice stands. Read it with `hasChosenAloud`:
    /// a reader who never chose prays in silence.
    var praysAloud: Bool {
        didSet {
            defaults.set(praysAloud, forKey: Key.aloud)
            hasChosenAloud = true
        }
    }

    /// Whether the reader has ever said how the book should pray. Until
    /// they have, the book is silent: these are prayers said in the pew,
    /// before the tabernacle and beside someone asleep, and a voice
    /// nobody asked for is no way to begin them. Audio is a tap on the
    /// pray-along page's Silent | Audio switch, or in Settings.
    private(set) var hasChosenAloud: Bool

    /// The reader's choice, from the pray-along page's switch or Settings
    func chooseAloud(_ aloud: Bool) {
        praysAloud = aloud
    }

    // MARK: - The Angelus Bell

    /// Whether the Angelus rings at six, noon and six
    private(set) var angelusBell: Bool

    /// Asked for once, when the bell is first turned on
    private(set) var angelusBellDenied = false

    /// Set when the Angelus bell's notification is tapped; ContentView
    /// opens the Angelus and clears it
    var angelusRequested = false

    /// The pray-along screens open, each by its own id: one, or none. The
    /// bell's notification opens the Angelus only when none is — it once
    /// pushed a second pray-along beneath one being prayed, or beneath its
    /// first-time choice of Silent or Audio, unseen until closed.
    /// A set rather than a count, so an appearance reported twice cannot
    /// leave the book believing a prayer open after it has closed
    private(set) var openPrayAlongs: Set<UUID> = []

    var isPrayingAlong: Bool { !openPrayAlongs.isEmpty }

    func prayAlongOpened(_ id: UUID) { openPrayAlongs.insert(id) }

    func prayAlongClosed(_ id: UUID) { openPrayAlongs.remove(id) }

    static let angelusHours = [6, 12, 18]
    static let angelusCategory = "LUMEN_ANGELUS"

    /// Turns the bell on or off. Turning it on asks leave to notify if
    /// none has been given; refused, the bell stays silent and says so.
    @MainActor
    func setAngelusBell(_ on: Bool) async {
        let center = UNUserNotificationCenter.current()
        angelusRequests += 1
        let request = angelusRequests
        guard on else {
            angelusBell = false
            defaults.set(false, forKey: Key.angelusBell)
            center.removePendingNotificationRequests(withIdentifiers: Self.angelusIdentifiers)
            return
        }

        let settings = await center.notificationSettings()
        var allowed = settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional
        if settings.authorizationStatus == .notDetermined {
            allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        }
        // A later choice made while the system was asked (the bell turned
        // off again) stands: this one never turns it back on
        guard request == angelusRequests else { return }

        angelusBellDenied = !allowed
        angelusBell = allowed
        defaults.set(allowed, forKey: Key.angelusBell)
        if allowed { scheduleAngelus() }
    }

    /// Lets go of a refusal once the reader has allowed notifications in
    /// the iPhone's Settings, so the page stops asking for it
    func refreshAngelusRefusal() async {
        guard angelusBellDenied else { return }
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        if status == .authorized || status == .provisional { angelusBellDenied = false }
    }

    /// Re-lays the three bells — at launch, so a changed wording or a
    /// restored backup never leaves them stale
    func refreshAngelusBell() {
        guard angelusBell else { return }
        scheduleAngelus()
    }

    /// Counts the bell's on and off choices, so the answer to an earlier
    /// one never overrides a later
    @ObservationIgnored private var angelusRequests = 0

    private static var angelusIdentifiers: [String] {
        angelusHours.map { "angelus.\($0)" }
    }

    private func scheduleAngelus() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: Self.angelusIdentifiers)

        for hour in Self.angelusHours {
            let content = UNMutableNotificationContent()
            content.title = String(
                localized: "The Angelus",
                comment: "Angelus bell notification: its title, the name of the prayer"
            )
            // One whole sentence per bell, so a translation can word each
            content.body = hour == 12
                ? String(
                    localized: "The noon bell: time for the Angelus, a short prayer to Mary. Tap to pray it.",
                    comment: "Angelus bell notification at noon: its text"
                )
                : hour < 12
                    ? String(
                        localized: "The morning bell: time for the Angelus, a short prayer to Mary. Tap to pray it.",
                        comment: "Angelus bell notification at 6 AM: its text"
                    )
                    : String(
                        localized: "The evening bell: time for the Angelus, a short prayer to Mary. Tap to pray it.",
                        comment: "Angelus bell notification at 6 PM: its text"
                    )
            // The Angelus keeps the full peal; it is no longer one of the
            // reminder picker's sounds, so the file stays in the bundle for this.
            content.sound = SilentTesting.isOn ? nil : UNNotificationSound(named: UNNotificationSoundName("church_bell.caf"))
            content.categoryIdentifier = Self.angelusCategory
            content.threadIdentifier = "angelus"

            var when = DateComponents()
            when.hour = hour
            when.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
            center.add(UNNotificationRequest(identifier: "angelus.\(hour)", content: content, trigger: trigger))
        }
    }
}

// MARK: - Opening the Angelus from its bell

/// Hears a tap on the Angelus bell's notification and leaves word for
/// ContentView to open the Angelus; hears a novena's and the daily
/// reminder's answers too. Every other notification is presented and
/// answered exactly as it was before there was a delegate — not shown
/// while the app is open, and opening the app where it was.
final class PrayerNotificationRouter: NSObject, UNUserNotificationCenterDelegate {

    static let shared = PrayerNotificationRouter()

    nonisolated private static let angelusCategory = "LUMEN_ANGELUS"

    /// Answered on the main thread, completion handler and all: UIKit takes
    /// the app's snapshot in that call and stops the app on any other. The
    /// method's `async` form calls it from a background thread, so every
    /// tap on a notification closed the app.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let content = response.notification.request.content
        let action = response.actionIdentifier
        Task { @MainActor in
            if content.categoryIdentifier == DailyReminder.category, action == DailyReminder.laterAction {
                // Asked for with the app closed: iOS gives it until the
                // handler is called
                await DailyReminder.remindLater(content)
            } else {
                Self.open(content, action: action)
            }
            completionHandler()
        }
    }

    @MainActor
    private static func open(_ content: UNNotificationContent, action: String) {
        switch content.categoryIdentifier {
        case NovenaStore.category:
            guard let id = content.userInfo[NovenaStore.novenaKey] as? String else { return }
            let day = content.userInfo[NovenaStore.dayKey] as? Int ?? 0
            NovenaStore.shared.requested = NovenaRequest(novenaID: id, day: day)
        // An invitation's reminder opens its Rosary's page, as its link does
        case InvitationReminder.category:
            guard let link = content.userInfo[InvitationReminder.linkKey] as? String, let url = URL(string: link)
            else { return }
            AppLinkInbox.shared.receive(url)
        case angelusCategory:
            PrayerBookStore.shared.angelusRequested = true
        // A time of the routine: the Routine tab, on that time
        case RoutineReminder.category:
            guard let id = content.userInfo[RoutineReminder.timeKey] as? String else { return }
            RoutineStore.shared.requested = id
        // A plain tap on the daily reminder opens the app where it was
        case DailyReminder.category where action == DailyReminder.prayNowAction:
            AppLinkInbox.shared.receive(DailyReminder.prayNowLink)
        default:
            return
        }
    }

    /// The bell rings over an open app too, with its banner
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        switch notification.request.content.categoryIdentifier {
        case Self.angelusCategory: [.banner, .sound]
        // In sight and silent: the Rosary may already be under way
        case InvitationReminder.category: [.banner]
        default: []
        }
    }
}
