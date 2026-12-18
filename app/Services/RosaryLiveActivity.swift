//
//  RosaryLiveActivity.swift
//  Lumen Viae
//
//  The Lock Screen Rosary: a Live Activity that follows the Rosary said
//  aloud. `SpokenRosaryPlayer` tells it each step it reaches and when it
//  ends; it starts the activity at the first, changes it only when what it
//  shows has changed (a mystery, a bead), and ends it when the Rosary is
//  finished or left. One left up by an app that was killed is ended at the
//  next launch.
//

import ActivityKit
import Foundation
import UIKit

// MARK: - What it shows

extension RosaryActivityAttributes.ContentState {

    /// What the activity shows while `segment` is said. A verse and its
    /// Hail Mary are one bead and give one state; so do a mystery's
    /// announcement, its meditation and its Our Father.
    static func make(segment: SpokenSegment, mysteryName: String?, painting: String?, hailMarys: Int) -> Self {
        let category = MysteryCategory(rawValue: String(segment.mysteryKey.prefix { !$0.isNumber }.dropLast()))
        let set = category?.displayName ?? ""
        guard segment.phase == .decade else {
            return Self(
                title: SpokenPendant(
                    phase: segment.phase, prayerID: "", title: "", place: segment.place,
                    isChaplet: category == .sevenSorrows
                ).heading,
                place: category?.devotionTitle ?? "",
                painting: painting ?? "",
                mysteryIndex: nil, bead: nil, beadLine: "")
        }
        let line = WidgetSnapshot.placeLine(mysteryIndex: segment.mystery, chaplet: category == .sevenSorrows)
        let onHailMary = segment.bead >= 1 && segment.bead <= hailMarys
        return Self(
            title: mysteryName ?? "",
            place: set.isEmpty ? line : "\(set) · \(line)",
            painting: painting ?? "",
            mysteryIndex: segment.mystery,
            bead: segment.bead,
            beadLine: onHailMary
                ? String(
                    localized: "\(segment.bead) of \(hailMarys)",
                    comment: "Lock Screen Rosary: which Hail Mary of the decade, beside the drawn beads, like 4 of 10")
                : "")
    }
}

// MARK: - The system's side

/// What `RosaryLiveActivity` asks of ActivityKit, so the tests can stand in
/// for it
@MainActor
protocol RosaryActivityPresenter: AnyObject {
    /// Puts the activity up; false when it may not be (turned off in
    /// Settings, the app not in front)
    func start(_ attributes: RosaryActivityAttributes, state: RosaryActivityAttributes.ContentState) -> Bool
    func update(_ state: RosaryActivityAttributes.ContentState)
    /// Takes every Rosary activity down, this launch's or an earlier one's
    func endAll()
    /// Makes the small copies of the paintings the activity will draw
    func prepare(paintings: Set<String>) async
}

/// ActivityKit itself
@MainActor
final class SystemRosaryActivityPresenter: RosaryActivityPresenter {

    private var activity: Activity<RosaryActivityAttributes>?

    /// The last call made to the activity, so each waits for the one before
    /// and an older bead never lands over a newer
    private var last: Task<Void, Never>?

    /// A Rosary paused or cut off this long is no longer being prayed, and
    /// the activity then asks to continue. Longer than any meditation.
    private static let staleAfter: TimeInterval = 45 * 60

    private func content(
        _ state: RosaryActivityAttributes.ContentState
    ) -> ActivityContent<RosaryActivityAttributes.ContentState> {
        ActivityContent(state: state, staleDate: Date().addingTimeInterval(Self.staleAfter))
    }

    func start(_ attributes: RosaryActivityAttributes, state: RosaryActivityAttributes.ContentState) -> Bool {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
        activity = try? Activity.request(attributes: attributes, content: content(state))
        return activity != nil
    }

    func update(_ state: RosaryActivityAttributes.ContentState) {
        guard let activity else { return }
        let content = content(state)
        last = Task { [last] in
            await last?.value
            await activity.update(content)
        }
    }

    func endAll() {
        activity = nil
        // Those up now, and not one begun while these are ending
        let standing = Activity<RosaryActivityAttributes>.activities
        last = Task { [last] in
            await last?.value
            for activity in standing { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }

    func prepare(paintings: Set<String>) async {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: WidgetSnapshot.appGroupID) else { return }
        let folder = container.appendingPathComponent(RosaryActivityAttributes.paintingsFolder)
        await Task.detached(priority: .userInitiated) {
            WidgetSnapshotStore.copyPaintings(
                paintings, into: folder, longestSide: RosaryActivityAttributes.paintingPixels)
        }.value
    }

    /// The app is being closed from the app switcher: the activity goes
    /// with it, before the process does
    static func endBeforeTermination() {
        let standing = Activity<RosaryActivityAttributes>.activities
        guard !standing.isEmpty else { return }
        let ended = DispatchSemaphore(value: 0)
        Task.detached {
            for activity in standing { await activity.end(nil, dismissalPolicy: .immediate) }
            ended.signal()
        }
        _ = ended.wait(timeout: .now() + 1)
    }
}

// MARK: - RosaryLiveActivity

@MainActor
final class RosaryLiveActivity {

    static let shared = RosaryLiveActivity(
        presenter: LibraryContent.hostsTests ? nil : SystemRosaryActivityPresenter())

    /// Nil while the app hosts the unit tests, whose Rosaries put nothing up
    private let presenter: RosaryActivityPresenter?

    /// How long a Rosary that stopped is waited on before its activity
    /// goes: a change of voice stops it and starts it again at once
    private let grace: Duration

    private enum Standing {
        case none
        /// Asked for, its paintings being copied
        case starting
        case up
    }

    private var standing = Standing.none

    /// What it shows, or will once it is up
    private(set) var shown: RosaryActivityAttributes.ContentState?
    private var ending: Task<Void, Never>?

    init(presenter: RosaryActivityPresenter?, grace: Duration = .seconds(1.5)) {
        self.presenter = presenter
        self.grace = grace
    }

    /// The Rosary said aloud stands at `state`. `paintings` are all it will
    /// hang, copied before the first is shown.
    func follow(
        _ state: RosaryActivityAttributes.ContentState,
        attributes: @autoclosure () -> RosaryActivityAttributes,
        paintings: @autoclosure () -> Set<String>
    ) {
        guard let presenter else { return }
        ending?.cancel()
        ending = nil
        guard state != shown else { return }
        shown = state
        switch standing {
        case .starting:
            break
        case .up:
            presenter.update(state)
        case .none:
            standing = .starting
            let attributes = attributes()
            let paintings = paintings()
            Task {
                await presenter.prepare(paintings: paintings)
                // Left while the paintings were being copied
                guard standing == .starting, let shown else { return }
                // Refused once (turned off, or the app behind another), it
                // is asked for again at the next bead
                standing = presenter.start(attributes, state: shown) ? .up : .none
                if standing == .none { self.shown = nil }
            }
        }
    }

    /// The last Amen has been said
    func finish() {
        ending?.cancel()
        ending = nil
        close()
    }

    /// The Rosary has been left, or stopped to start again in another voice
    func stop() {
        guard standing != .none, ending == nil else { return }
        ending = Task { [grace] in
            try? await Task.sleep(for: grace)
            guard !Task.isCancelled else { return }
            ending = nil
            close()
        }
    }

    /// Ends what an earlier launch left up, and has this one take its own
    /// down when the app is closed from the app switcher
    func beginLaunch() {
        guard let presenter else { return }
        presenter.endAll()
        NotificationCenter.default.addObserver(
            forName: UIApplication.willTerminateNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { SystemRosaryActivityPresenter.endBeforeTermination() }
        }
    }

    private func close() {
        guard standing != .none else { return }
        standing = .none
        shown = nil
        presenter?.endAll()
    }
}
