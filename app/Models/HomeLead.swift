//
//  HomeLead.swift
//  Lumen Viae
//
//  The next step the introduction left for Home to keep: a learner's
//  first decade and then the whole Rosary, or the devotion someone said
//  they would begin with. Home leads with it for a week, or until its
//  card is put away.
//
//  Abraham, 16 Dec 2026, on the introduction's roads: "Let's expand on
//  that to make it feel like more custom ... if we need to add features,
//  let's think about it"; 17 Dec: "actually roads and all the features".
//
//  Kept pure so the tests can hold the rules.
//

import Foundation

// MARK: - HomeDevotion

/// A devotion the introduction's answers said to begin with. The raw
/// value is what is stored and never changes.
enum HomeDevotion: String, CaseIterable, Hashable {
    case consecration
    case sevenSorrows = "seven_sorrows"
    case novena

    /// The devotion's own name, as its door names it everywhere else
    var title: String {
        switch self {
        case .consecration:
            return String(localized: "The 33-Day Consecration", comment: "Introduction and Home: the 33-day preparation for consecration to Jesus through Mary, as a short title")
        case .sevenSorrows:
            return MysteryCategory.sevenSorrows.devotionTitleWithArticle
        case .novena:
            return String(localized: "A Novena", comment: "Introduction: a choice card's name, nine days of prayer")
        }
    }

    /// The door's own glyph
    var icon: String {
        switch self {
        case .consecration: return "ch-consecration"
        case .sevenSorrows: return "lv-pierced-heart"
        case .novena:       return "lv-prayer-book"
        }
    }
}

// MARK: - HomeLead

enum HomeLead: Equatable {
    /// A single decade, for a learner who chose to begin with one.
    /// `first` until one has been prayed.
    case decade(first: Bool)
    /// The whole Rosary on the beginner's path
    case rosary(first: Bool)
    /// The devotion chosen in the introduction
    case devotion(HomeDevotion)

    /// How long Home keeps the step
    static let days = 7

    /// What Home leads with, or nil: nothing was left to keep, the week
    /// has passed, or the card was put away.
    ///
    /// A learner's steps come before a devotion's. One who chose a decade
    /// is offered it until one is prayed, and the whole Rosary after; the
    /// whole Rosary prayed ends a learner's steps.
    static func current(
        startedAt: Date?,
        dismissed: Bool,
        isLearner: Bool,
        beginsWithDecade: Bool,
        decadesPrayed: Int,
        rosaryPrayed: Bool,
        devotion: HomeDevotion?,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> HomeLead? {
        guard let startedAt, !dismissed,
              let end = calendar.date(byAdding: .day, value: days, to: startedAt),
              now < end else { return nil }

        if isLearner, !rosaryPrayed {
            if beginsWithDecade, decadesPrayed == 0 { return .decade(first: true) }
            return .rosary(first: !beginsWithDecade)
        }
        return devotion.map(HomeLead.devotion)
    }

    /// The same, from the settings
    static func current(_ settings: UserSettings, now: Date = Date()) -> HomeLead? {
        current(
            startedAt: settings.firstStepsStartedAt,
            dismissed: settings.firstStepsDismissed,
            isLearner: settings.hasIntention(.learning),
            beginsWithDecade: settings.learnerBeginsWithDecade,
            decadesPrayed: settings.learnerDecadesPrayed,
            rosaryPrayed: settings.learnerRosaryPrayed,
            devotion: settings.homeDevotionRaw.flatMap(HomeDevotion.init(rawValue:)),
            now: now
        )
    }

    /// The card's title
    var title: String {
        switch self {
        case .decade(let first):
            return first
                ? String(localized: "Your First Decade", comment: "Introduction's last slide and Home's next-step card, for a learner: one decade of the Rosary, their first")
                : String(localized: "One Decade", comment: "Introduction and Home's next-step card: one decade of the Rosary")
        case .rosary(let first):
            return first
                ? String(localized: "Your First Rosary", comment: "Introduction's last slide and Home's next-step card, for a learner: the whole Rosary, their first")
                : String(localized: "The Whole Rosary", comment: "Introduction and Home's next-step card: the whole Rosary, after a single decade")
        case .devotion(let devotion):
            return devotion.title
        }
    }

    var icon: String {
        switch self {
        case .decade, .rosary: return "lv-rosary"
        case .devotion(let devotion): return devotion.icon
        }
    }
}
