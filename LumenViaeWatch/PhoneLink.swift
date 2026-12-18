//
//  PhoneLink.swift
//  Lumen Viae on Apple Watch
//
//  The watch's end of `WatchLink`: sends a finished Rosary, which the
//  system keeps and delivers when the iPhone is near, and takes the
//  iPhone's weekly schedule.
//

import Foundation
import WatchConnectivity

final class PhoneLink: NSObject {

    static let shared = PhoneLink()

    /// Finished before the session was up: kept until it is
    private static let unsentKey = "watch.unsent"

    private var unsent: [[String: Any]] {
        get { UserDefaults.standard.array(forKey: Self.unsentKey) as? [[String: Any]] ?? [] }
        set { UserDefaults.standard.set(newValue.isEmpty ? nil : newValue, forKey: Self.unsentKey) }
    }

    func start() {
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ rosary: FinishedOnWatch) {
        unsent.append(rosary.message)
        sendWaiting()
    }

    private func sendWaiting() {
        guard WCSession.default.activationState == .activated else { return }
        for message in unsent { WCSession.default.transferUserInfo(message) }
        unsent = []
    }

    private func follow(_ choices: WatchChoices) {
        UserSettings.shared.follow(choices)
    }
}

extension PhoneLink: WCSessionDelegate {

    nonisolated func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?
    ) {
        let choices = WatchChoices(session.receivedApplicationContext)
        Task { @MainActor in
            if let choices { self.follow(choices) }
            self.sendWaiting()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let choices = WatchChoices(applicationContext) else { return }
        Task { @MainActor in self.follow(choices) }
    }
}
