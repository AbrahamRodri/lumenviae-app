//
//  CarRosary.swift
//  Lumen Viae
//
//  A Rosary begun from the car's screen. The player, the script and the
//  models are the phone's own; what a page of the phone does around them,
//  this does with no page: it keeps the place at every bead, so Home can
//  take the Rosary up again, and counts the Rosary once its last Amen is
//  said, as the phone's pages do.
//
//  One Rosary is said at a time. Another begun on the phone puts this one
//  down (`SpokenRosaryHost.spokenRosaryGivesWay`), and so does a chant or a
//  book that takes the player.
//

import Foundation
import Observation
import SwiftData
import UIKit

// MARK: - CarPrayer

/// A Rosary the car can pray: a meditation set's, the Scriptural Rosary or
/// the Audio Rosary
protocol CarPrayer: AnyObject {
    var mysterySet: MysteryCategory { get }
    /// How the Prayer Record names it
    var recordName: String { get }
    /// Whether the shared player is its own
    var holdsPlayer: Bool { get }
    /// The last Amen has been said
    var isSpokenFinished: Bool { get }
    var spokenFailure: SpokenRosaryPlayer.Failure? { get }
    var beadPosition: BeadPosition { get }
    var sessionDuration: Int { get }
    var onGivesWay: (() -> Void)? { get set }

    /// Says it from where it stands, aloud even for one who begins in
    /// silence on the phone: there are no words here to follow. Returns
    /// once it has begun or failed.
    func beginAloud() async
    func putDown(handingBack: Bool)
    func keepPlace(startedAt: Date, intention: String?)
    /// Tells the server it was prayed. Before `putDown`, which forgets that
    /// it was said aloud.
    func report()
}

extension ScripturalRosaryViewModel: CarPrayer {
    var mysterySet: MysteryCategory { category }
    var recordName: String { devotionName }
    var holdsPlayer: Bool { spoken?.holdsPlayer ?? false }

    func beginAloud() async {
        await setPrayAloud(true)
        spoken?.setMuted(false)
    }

    func putDown(handingBack: Bool) { stopSpeaking(handingBack: handingBack) }
    func report() { PrayerReporter.shared.finished(completion) }

    func keepPlace(startedAt: Date, intention: String?) {
        PrayerResumeService.shared.save(
            kind: resumeKind, setId: 0, setName: displayName, category: category.rawValue,
            mysteryIndex: currentMysteryIndex, beadIndex: currentBeadIndex, startedAt: startedAt,
            accumulatedSeconds: sessionDuration, intention: intention)
    }
}

extension PrayerSessionViewModel: CarPrayer {
    var mysterySet: MysteryCategory { meditationSet.mysteryCategory ?? .joyful }
    var recordName: String { meditationSet.name }
    var holdsPlayer: Bool { spoken?.holdsPlayer ?? false }

    func beginAloud() async {
        await setPrayAloud(true)
        spoken?.setMuted(false)
    }

    func putDown(handingBack: Bool) { stopAudio(handingBack: handingBack) }

    func report() {
        reportCompletion()
        UserSettings.shared.learnerRosaryPrayed = true
    }

    func keepPlace(startedAt: Date, intention: String?) {
        PrayerResumeService.shared.save(
            setId: meditationSet.id, setName: meditationSet.name, category: meditationSet.category,
            mysteryIndex: currentMysteryIndex, beadIndex: currentBeadIndex, startedAt: startedAt,
            accumulatedSeconds: sessionDuration, intention: intention)
    }
}

// MARK: - CarRosary

final class CarRosary {

    static let shared = CarRosary { category, name, seconds, intention in
        let context = appApp.modelContainer.mainContext
        PrayerHistoryService(modelContext: context).recordSession(
            category: category, durationSeconds: seconds, meditationType: name, intention: intention)
        WidgetSnapshotStore.shared.refresh(modelContext: context)
        DailyReminder.cancelLater()
    }

    /// The Rosary the car is praying. Held here: the player keeps only a
    /// weak hold of what it prays for.
    private(set) var prayer: (any CarPrayer)?

    /// The last Amen was said and the Rosary counted
    var onFinished: (() -> Void)?

    private var startedAt = Date()
    private var intention: String?
    private var lastPlace: BeadPosition?
    /// The voice has had the player, so losing it means another took it
    private var hadPlayer = false
    private var finishing: Task<Void, Never>?
    /// Keeps the app running through that breath: nothing is sounding in it
    private var breath: UIBackgroundTaskIdentifier = .invalid

    private let record: (MysteryCategory, String, Int, String?) -> Void

    /// The tests pass a `record` that keeps what it is given
    init(record: @escaping (MysteryCategory, String, Int, String?) -> Void) {
        self.record = record
    }

    // MARK: - Beginning and ending

    /// Prays `prayer`, in place of any the car was praying.
    ///
    /// - Returns: why it could not be said, or nil
    func begin(
        _ prayer: any CarPrayer, startedAt: Date = Date(), intention: String? = nil
    ) async -> SpokenRosaryPlayer.Failure? {
        putDown(handingBack: false)
        self.prayer = prayer
        self.startedAt = startedAt
        self.intention = intention
        prayer.onGivesWay = { [weak self, weak prayer] in
            guard let self, let prayer, self.prayer === prayer else { return }
            // The session is the other Rosary's now
            self.putDown(handingBack: false)
        }
        await prayer.beginAloud()
        guard self.prayer === prayer else { return nil }
        if let failure = prayer.spokenFailure {
            putDown()
            return failure
        }
        follow()
        return nil
    }

    /// Stops it where it stands, its place kept. One whose last Amen has
    /// been said is counted, though the breath after it was cut short.
    func putDown(handingBack: Bool = true) {
        endBreath()
        hadPlayer = false
        lastPlace = nil
        guard let prayer else { return }
        self.prayer = nil
        prayer.onGivesWay = nil
        let isSaid = prayer.isSpokenFinished
        if isSaid {
            prayer.report()
            record(prayer.mysterySet, prayer.recordName, prayer.sessionDuration, intention)
        }
        prayer.putDown(handingBack: handingBack)
        if isSaid { PrayerResumeService.shared.clear() }
    }

    // MARK: - Following it

    /// Watches the Rosary with no view to do it, and watches again after
    /// every change
    private func follow() {
        guard let prayer else { return }
        withObservationTracking {
            _ = prayer.beadPosition
            _ = prayer.isSpokenFinished
            _ = prayer.holdsPlayer
        } onChange: { [weak self, weak prayer] in
            Task { @MainActor in
                guard let self, let prayer, self.prayer === prayer else { return }
                self.follow()
            }
        }
        moved(prayer)
    }

    private func moved(_ prayer: any CarPrayer) {
        if prayer.holdsPlayer {
            hadPlayer = true
        } else if hadPlayer {
            // Something else of the app's is sounding: the session is its
            putDown(handingBack: false)
            return
        }

        let place = prayer.beadPosition
        if place != lastPlace {
            lastPlace = place
            // As on the phone, nothing is kept before the first bead
            if place.mystery > 0 || place.bead > 0 {
                prayer.keepPlace(startedAt: startedAt, intention: intention)
            }
        }

        if prayer.isSpokenFinished {
            finishSoon(prayer)
        } else {
            endBreath()
        }
    }

    /// A breath after the last Amen, as the phone's pages wait, so a step
    /// back in it is still a step back
    private func finishSoon(_ prayer: any CarPrayer) {
        guard finishing == nil else { return }
        breath = UIApplication.shared.beginBackgroundTask(withName: "Rosary finished") { [weak self] in
            // No time left to wait: counted now
            self?.putDown()
        }
        finishing = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled, let self, self.prayer === prayer else { return }
            self.putDown()
            self.onFinished?()
        }
    }

    private func endBreath() {
        finishing?.cancel()
        finishing = nil
        guard breath != .invalid else { return }
        UIApplication.shared.endBackgroundTask(breath)
        breath = .invalid
    }
}
