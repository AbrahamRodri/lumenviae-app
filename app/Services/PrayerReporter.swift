//
//  PrayerReporter.swift
//  Lumen Viae
//
//  Sends a `PrayerReport` and forgets it. Nothing waits on it and nothing
//  is told how it went: a report that could not be sent is dropped, never
//  tried again or kept for later, because the server counts by the day
//  and the place it hears from, and a late one would be counted wrong.
//
//  While the app hosts the unit tests it sends nothing at all. A debug,
//  simulator or TestFlight build's reports say they are tests
//  (`AppBuild.isTest`, marked in `APIService`), and are not counted.
//

import Foundation

final class PrayerReporter {

    static let shared = PrayerReporter { report in
        guard !LibraryContent.hostsTests else { return }
        Task {
            switch report {
            case .rosary(let request): _ = try? await APIService.shared.recordCompletion(request)
            case .devotion(let event): try? await APIService.shared.countDevotion(event)
            }
        }
    }

    private let send: (PrayerReport) -> Void

    /// The tests pass a `send` that keeps what it is given
    init(send: @escaping (PrayerReport) -> Void) {
        self.send = send
    }

    func finished(_ rosary: CompletionRequest) {
        send(.rosary(rosary))
    }

    func count(_ event: DevotionEvent) {
        send(.devotion(event))
    }
}
