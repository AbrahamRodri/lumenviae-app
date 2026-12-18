//
//  WatchLink.swift
//  Lumen Viae
//
//  The iPhone's end of the watch app (`docs/ai/watch.md`): counts the
//  Rosaries finished on the wrist, and tells the watch which weekly
//  schedule to follow.
//
//  A finished Rosary comes by `transferUserInfo`, which waits for the
//  phone and may wake the app to hand it over. It is handed over once, so
//  it is written down before anything else, and crossed off only when the
//  prayer record has it.
//

import Foundation
import SwiftData
import WatchConnectivity

// MARK: - WatchInbox

/// The Rosaries that have come and are not yet counted
final class WatchInbox {

    private let defaults: UserDefaults
    private static let key = "watch.finished"

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var waiting: [FinishedOnWatch] {
        (defaults.array(forKey: Self.key) as? [[String: Any]] ?? []).compactMap(FinishedOnWatch.init)
    }

    func take(_ rosary: FinishedOnWatch) {
        guard !waiting.contains(where: { $0.id == rosary.id }) else { return }
        defaults.set((waiting + [rosary]).map(\.message), forKey: Self.key)
    }

    /// Counts what waits, by way of the service every finished Rosary goes
    /// through. One already counted, by its id, is only crossed off; one
    /// that could not be saved goes on waiting. Returns those newly
    /// counted.
    func count(in history: PrayerHistoryService) -> [FinishedOnWatch] {
        var counted: [FinishedOnWatch] = []
        var left: [FinishedOnWatch] = []
        for rosary in waiting {
            guard let category = MysteryCategory(rawValue: rosary.category) else { continue }
            switch history.recordSession(
                id: rosary.id, category: category, completedAt: rosary.finishedAt, durationSeconds: rosary.seconds)
            {
            case .recorded: counted.append(rosary)
            case .alreadyThere: break
            case .notSaved: left.append(rosary)
            }
        }
        defaults.set(left.isEmpty ? nil : left.map(\.message), forKey: Self.key)
        return counted
    }
}

// MARK: - WatchLink

final class WatchLink: NSObject {

    static let shared = WatchLink()

    private let inbox = WatchInbox()

    /// At launch, before anything is drawn: iOS may have opened the app
    /// only to hand over a Rosary
    func start() {
        guard !LibraryContent.hostsTests, WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Tells the watch what the settings are now. The same again is not
    /// sent.
    func tellChoices() {
        guard !LibraryContent.hostsTests, WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isWatchAppInstalled else { return }
        let settings = UserSettings.shared
        let choices = WatchChoices(
            schedule: settings.mysterySchedule.rawValue, saysOpening: settings.showsOpeningPrayers)
        guard WatchChoices(session.applicationContext) != choices else { return }
        try? session.updateApplicationContext(choices.message)
    }

    /// Counts what has come. Left waiting while the store is the empty one
    /// held in memory: a Rosary counted there would be lost with it.
    func countWaiting() {
        let container = appApp.modelContainer
        guard !inbox.waiting.isEmpty,
            container.configurations.first?.isStoredInMemoryOnly == false
        else { return }
        let counted = inbox.count(in: PrayerHistoryService(modelContext: container.mainContext))
        guard !counted.isEmpty else { return }
        for rosary in counted {
            // The same anonymous note a Rosary finished here sends: the
            // prayers alone, and which mysteries
            PrayerReporter.shared.finished(CompletionRequest(
                form: .noMeditation, category: MysteryCategory(rawValue: rosary.category), prayedAloud: false))
        }
        WidgetSnapshotStore.shared.refresh(modelContext: container.mainContext)
    }

    private func received(_ rosary: FinishedOnWatch) {
        inbox.take(rosary)
        countWaiting()
    }
}

extension WatchLink: WCSessionDelegate {

    nonisolated func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?
    ) {
        Task { @MainActor in
            self.tellChoices()
            self.countWaiting()
        }
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in self.tellChoices() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    /// Another watch is worn now
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }

    /// Held until it is written down: once this returns it is not sent again
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let rosary = FinishedOnWatch(userInfo) else { return }
        DispatchQueue.main.sync {
            MainActor.assumeIsolated { self.received(rosary) }
        }
    }
}
