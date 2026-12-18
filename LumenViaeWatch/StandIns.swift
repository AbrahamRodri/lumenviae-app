//
//  StandIns.swift
//  Lumen Viae on Apple Watch
//
//  What the iPhone's own files ask for and the watch has in a smaller
//  form. The watch compiles the phone's schedule, prayer day, mysteries and
//  prayers as they are (the target's list in the project), so the two
//  cannot come to differ; these few names stand where the phone has its
//  settings, its library from the server and its paintings.
//

import Foundation
import Observation
import SwiftUI

/// The iPhone's settings the watch follows, as last told
@Observable
final class UserSettings {
    static let shared = UserSettings()

    private(set) var mysterySchedule: MysterySchedule
    private(set) var showsOpeningPrayers: Bool

    private init() {
        let defaults = UserDefaults.standard
        mysterySchedule = defaults.string(forKey: WatchChoices.scheduleKey).flatMap(MysterySchedule.init) ?? .traditional
        showsOpeningPrayers = defaults.object(forKey: WatchChoices.openingKey) as? Bool ?? true
    }

    func follow(_ choices: WatchChoices) {
        mysterySchedule = MysterySchedule(rawValue: choices.schedule) ?? .traditional
        showsOpeningPrayers = choices.saysOpening
        UserDefaults.standard.set(choices.schedule, forKey: WatchChoices.scheduleKey)
        UserDefaults.standard.set(choices.saysOpening, forKey: WatchChoices.openingKey)
    }
}

enum AppLanguage {
    static var isSpanish: Bool { Bundle.main.preferredLocalizations.first?.hasPrefix("es") ?? false }
}

// MARK: - Named by the phone's files and never used here

/// The watch shows its own language alone
enum PrayerLanguage { case english, latin, both, latinUnderEnglish }

/// The consecration's prayers are the phone's
enum BilingualConsecrationPrayers {
    static let allPrayers: [String: BilingualConsecrationPrayer] = [:]
}

/// The app's own words: the console's rewordings stay on the phone
enum LibraryContent {
    static let mysteries: [String: RosaryMysteriesDocument.Entry] = [:]
}

enum RosaryMysteriesDocument {
    struct Entry {
        var name: String?
        var description: String?
        var scriptureReference: String?
        var fruit: String?
    }
}

nonisolated enum PrayerBook {
    /// The phone's `PrayerBook.dayBeginsAtHour`; `WatchRosaryTests` holds
    /// the two together
    static let dayBeginsAtHour = 4
}

/// No painting is drawn on the wrist
struct PaintingLibrary {
    struct Placed {
        var name: String
        var focal: UnitPoint
        var caption: String
    }

    static let current = PaintingLibrary()
    func placed(_ id: String, own: Placed) -> Placed { own }
    func painting(ofMystery key: String, own: String) -> String? { own }
}

/// No recording is played on the wrist
enum RosaryAudioPack {
    enum ClipID: Hashable {
        case verse(String, Int)
        init?(segment: SpokenSegment) { return nil }
    }
}

enum ScripturalRosaryData {
    static func verses(category: String, order: Int) -> [String]? { nil }
}

/// No novena is prayed on the wrist
enum PrayerBookDocument {
    struct Part {
        var kind = ""
        var isRosary = false
        var decades: [Int]?
        var prayerID: String?
        var text: String?
        var title: String?
        var times: Int?
        var source: String?
        var id: String?
    }

    struct Day {
        var number = 0
        var parts: [Part] = []
    }
}
