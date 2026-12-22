//
//  CarMenu.swift
//  Lumen Viae
//
//  What the car's screen lists, as plain values the scene draws and the
//  tests read. Short on purpose: a driver looks once and taps once, and a
//  car may show as few as twelve rows of a list.
//

import Foundation

/// The three forms of the Rosary, as the mysteries' page offers them
enum CarRosaryForm: CaseIterable {
    case meditations
    case scriptural
    case audio

    var title: String {
        switch self {
        case .meditations:
            return String(localized: "With Meditations", comment: "Car screen: the Rosary with a meditation read on each mystery")
        case .scriptural: return ScripturalRosaryViewModel.displayName(for: .scriptural)
        case .audio: return ScripturalRosaryViewModel.displayName(for: .plain)
        }
    }

    var detail: String {
        switch self {
        case .meditations:
            return String(localized: "A short reading on the mystery")
        case .scriptural:
            return String(localized: "A Bible verse for every Hail Mary")
        case .audio:
            return String(localized: "Every prayer said aloud, nothing read between")
        }
    }

    /// The Rosary itself, ready to be said
    func prayer(for category: MysteryCategory) async -> any CarPrayer {
        switch self {
        case .meditations:
            let set = await MeditationCacheService.shared.randomSet(for: category, heard: true)
            return PrayerSessionViewModel(meditationSet: set)
        case .scriptural: return ScripturalRosaryViewModel(category: category, form: .scriptural)
        case .audio: return ScripturalRosaryViewModel(category: category, form: .plain)
        }
    }
}

enum CarMenu {

    // MARK: - The Rosary

    /// The other sets of mysteries, under today's
    static func otherMysteries(today: MysteryCategory = ScheduleService.categoryForToday()) -> [MysteryCategory] {
        MysteryCategory.allCategories.filter { $0 != today }
    }

    /// Whether a Rosary is under way or was left off today. Not one whose
    /// last Amen is said: its page on the phone has yet to count it, and
    /// taken up here it would be counted twice.
    static var canContinue: Bool {
        if SpokenRosaryPlayer.underWay?.isFinished == true { return false }
        return isUnderWay || QuickActions.leftOff != nil
    }

    /// A Rosary is being said, is paused, or is on its way
    static var isUnderWay: Bool {
        switch SpokenRosaryPlayer.underWay?.phase {
        case .running, .preparing: return true
        case .idle, .finished, .failed, nil: return false
        }
    }

    /// Where the Rosary left off today stands, "Third Joyful Mystery"
    static var continueDetail: String? { QuickActions.leftOff?.placeLabel }

    /// The Rosary `session` left off, taken up where it stopped; nil when
    /// its meditations cannot be had
    static func prayer(continuing session: InProgressPrayer) async -> (any CarPrayer)? {
        if let form = session.spokenForm {
            guard let category = MysteryCategory(fromAPIString: session.category) else { return nil }
            return ScripturalRosaryViewModel(
                category: category, form: form, startAtIndex: session.mysteryIndex,
                startAtBead: session.beadIndex ?? 0, priorSeconds: session.accumulatedSeconds)
        }
        guard let set = try? await MeditationSetResolver.resolve(
            id: session.meditationSetId, categoryHint: session.category) else { return nil }
        return PrayerSessionViewModel(
            meditationSet: set, startAtIndex: session.mysteryIndex, startAtBead: session.beadIndex ?? 0,
            priorSeconds: session.accumulatedSeconds)
    }

    // MARK: - Chant

    /// A row of the Chant tab: a chant or a set sung at a tap, or a list
    struct ChantRow {
        let title: String
        var detail: String? = nil
        let opens: Opens

        enum Opens {
            case sings(ChantQueue)
            case list([ChantRow])
        }
    }

    static func chants(shelf: ChantShelfStore = .shared, on date: Date = Date()) -> [ChantRow] {
        var rows: [ChantRow] = []
        if let tonight = ChantCatalog.antiphonOfTheSeason(on: date) {
            let title = String(localized: "Tonight’s song to Mary")
            rows.append(ChantRow(title: title, detail: tonight.latinTitle, opens: .sings(.chants([tonight], title: title))))
        }
        let lists = [
            (String(localized: "Favourites"), shelf.favoriteChants),
            (String(localized: "Played lately"), shelf.recent.compactMap { ChantCatalog.chant($0.chantID) }),
        ]
        for (title, chants) in lists where !chants.isEmpty {
            rows.append(ChantRow(title: title, opens: .list(self.rows(chants, title: title))))
        }
        rows.append(ChantRow(
            title: String(localized: "Sets of chants"),
            opens: .list(ChantLibraryData.occasions.map {
                ChantRow(title: $0.title, detail: $0.note, opens: .sings(.occasion($0, on: date)))
            })))
        rows.append(ChantRow(
            title: String(localized: "All chants"),
            opens: .list(ChantCatalog.groups.map { group in
                ChantRow(
                    title: group.title,
                    opens: .list(self.rows(ChantCatalog.chants(in: group), title: group.title)))
            })))
        return rows
    }

    /// A list of chants, each sung with those after it, so the next one
    /// needs no hand
    private static func rows(_ chants: [Chant], title: String) -> [ChantRow] {
        chants.indices.map { index in
            var queue = ChantQueue.chants(chants, title: title)
            queue.index = index
            return ChantRow(title: chants[index].latinTitle, detail: chants[index].secondTitle, opens: .sings(queue))
        }
    }
}
