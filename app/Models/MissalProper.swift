//
//  MissalProper.swift
//  Lumen Viae
//
//  The 1962 Missal as the Missale Meum API serves it
//  (https://www.missalemeum.com/en/api/v5):
//  - GET /proper/YYYY-MM-DD → [MissalProper], one element per celebration
//    that day (Christmas carries its three Masses)
//  - GET /ordo → the fixed parts of the Mass in the same shape
//
//  Every passage arrives as an [english, latin] pair, so the prayer
//  language preference is honored without a second request. Foundation-only
//  so decoding can happen off the main actor.
//

import Foundation

// MARK: - MissalProper

/// One celebration: its feast metadata and its texts in liturgical order.
nonisolated struct MissalProper: Codable, Identifiable, Hashable {
    let info: MissalInfo
    let sections: [MissalSection]

    /// The API's id ("sancti:08-24:2:r") — null on the Ordo, which has
    /// no date, so the title stands in.
    var id: String { info.id ?? info.title }
}

// MARK: - MissalInfo

nonisolated struct MissalInfo: Codable, Hashable {
    let id: String?
    let title: String
    let description: String?
    let date: String?

    /// 1962 class of the feast, 1–4
    let rank: Int?

    /// Vestment color letters — "r", "w", "g", "v", "b", "p"
    let colors: [String]?

    /// Where the day falls in the temporal cycle, e.g.
    /// "Feria II after XIII Sunday after Pentecost"
    let tempora: String?

    /// Hand-missal page references, e.g. "Angelus Press p. 1376"
    let tags: [String]?

    /// Feasts commemorated within this Mass, the way a printed missal
    /// notes "Commemoration of Sts. Euphemia, Lucy and Geminianus"
    let commemorations: [MissalCommemoration]?

    /// The day's name as the app shows it: a weekday or a Sunday in plain
    /// English (`LiturgicalNames`), a feast as it is
    var plainTitle: String { LiturgicalNames.plain(title) }

    /// The day's rank in plain words — "Great Feast", "Feast", "Lesser
    /// Feast", "Weekday" — never the 1962 "I class"; see `DayRank`
    var rankLabel: String? {
        DayRank.plainLabel(rank: rank, title: title, season: tempora)
    }
}

// MARK: - MissalCommemoration

nonisolated struct MissalCommemoration: Codable, Hashable {
    let title: String

    var plainTitle: String { LiturgicalNames.plain(title) }
}

// MARK: - MissalCalendarDay

/// One day of the 1962 calendar: GET /calendar/{year} → [MissalCalendarDay].
/// The API's `id` for a calendar entry is the date itself, "2026-01-01".
nonisolated struct MissalCalendarDay: Codable, Hashable, Identifiable {
    let id: String
    let title: String
    let rank: Int?
    let colors: [String]?
    let commemorations: [MissalCommemoration]?

    var plainTitle: String { LiturgicalNames.plain(title) }

    var rankLabel: String? {
        DayRank.plainLabel(rank: rank, title: title)
    }
}

// MARK: - DayRank

/// The day's rank in the words both books use. The 1962 calendar ranks
/// a day I to IV class; the Missal served it as "I class" and the Office
/// as "First class", which said nothing to a newcomer and did not agree
/// with each other. Home and the Chapel read the same words through
/// `MissalProper.rankLabel`, and the Office through `OfficeRank`.
nonisolated enum DayRank {

    /// "Great Feast" · "Feast" · "Lesser Feast" · "Weekday". A day whose
    /// title is a feria is a weekday whatever its class — "Lenten
    /// Weekday" or "Advent Weekday" in those seasons. `season` is any
    /// further text that may name the season (the Missal's tempora).
    static func plainLabel(rank: Int?, title: String?, season: String? = nil) -> String? {
        let words = "\(title ?? "") \(season ?? "")".lowercased()
        if isWeekday(title) {
            return weekday(in: words)
        }
        // A Sunday of the season is a Sunday, whatever its class: the
        // first Sunday of Advent once read "Great Feast". A feast that
        // takes a Sunday keeps its own rank (Easter, Pentecost, Trinity
        // Sunday; Christ the King and the Holy Family name no Sunday).
        if isSeasonSunday(title) {
            return String(localized: "rank.sunday", defaultValue: "Sunday", comment: "The day's rank in plain words, on the Mass and the Hours of Prayer and Home's Today's Prayer row: a Sunday of the season (Advent, Lent, after Pentecost…), in place of a feast's rank")
        }
        guard let rank, (1...4).contains(rank) else { return nil }
        switch rank {
        case 1: return String(localized: "Great Feast", comment: "The day's rank in plain words, on the Mass and the Hours of Prayer and Home's Today's Prayer row: a first-class feast")
        case 2: return String(localized: "Feast", comment: "The day's rank in plain words, on the Mass and the Hours of Prayer and Home's Today's Prayer row: a second-class feast")
        case 3: return String(localized: "Lesser Feast", comment: "The day's rank in plain words, on the Mass and the Hours of Prayer and Home's Today's Prayer row: a third-class feast")
        default: return weekday(in: words)
        }
    }

    /// A feria by its title: "Feria …", or a weekday named for its week
    /// ("Monday of Holy Week", "Tuesday after Ash Wednesday"), an Ember
    /// day, or Ash Wednesday itself — ranked I to III class in Lent and
    /// Holy Week, but weekdays, never feasts. The days of an octave and
    /// of the Triduum are named by weekday too, and are not weekdays.
    static func isWeekday(_ title: String?) -> Bool {
        let t = (title ?? "").lowercased()
        // The breviary's Latin too: the Triduum's "Feria Quinta in Cena
        // Domini" and "Feria Sexta in Parasceve" (a week's "post Octavam
        // Pentecostes" is still a weekday, so no Latin "octava" here)
        let notWeekdays = ["octave", "supper", "good friday", "holy saturday", "vigil",
                           "cena domini", "parasceve"]
        if notWeekdays.contains(where: { t.contains($0) }) { return false }
        return t.contains("feria")
            || t.contains("ember ")
            || t.hasPrefix("ash wednesday")
            || t.range(of: "^(monday|tuesday|wednesday|thursday|friday|saturday)\\b",
                       options: .regularExpression) != nil
    }

    /// A day of Pentecost's octave, which the Missal names as a weekday
    /// ("Monday after Pentecost", "Ember Friday of Pentecost") and only its
    /// first class tells from the weekdays of the weeks after
    static func isInPentecostOctave(_ title: String?, rank: Int?) -> Bool {
        rank == 1 && isWeekday(title) && (title ?? "").lowercased().contains("pentecost")
    }

    /// A Sunday by its title, in the Missal's English or the breviary's
    /// Latin ("Dominica V Post Epiphaniam")
    static func isSunday(_ title: String?) -> Bool {
        let t = (title ?? "").lowercased()
        return t.contains("sunday") || t.hasPrefix("dominica")
    }

    /// A Sunday of the season by its title: a Sunday that is not a feast
    /// of its own. Easter, Pentecost and Trinity Sunday are feasts named
    /// for their Sunday, in the Missal's English and the breviary's Latin
    /// ("Dominica Resurrectionis", "Dominica Pentecostes", "Sanctissimæ
    /// Trinitatis"); a Sunday after Pentecost ("post Pentecosten") is not.
    static func isSeasonSunday(_ title: String?) -> Bool {
        guard isSunday(title) else { return false }
        let t = SearchText.fold(title ?? "")
        let feasts = ["easter sunday", "pentecost sunday", "trinity", "trinitat",
                      "dominica resurrectionis", "dominica pentecostes"]
        return !feasts.contains { t.contains($0) }
    }

    private static func weekday(in words: String) -> String {
        if words.contains("advent") {
            return String(localized: "Advent Weekday", comment: "The day's rank in plain words, on the Mass and the Hours of Prayer and Home's Today's Prayer row: a weekday in Advent with no feast")
        }
        if words.contains("holy week") || words.contains("ash wednesday") { return lentenWeekday }
        // "Lent" as a word, so a Valentine or a silent night is not Lenten;
        // the Latin tempora say "Quadragesimæ" and "Passionis"
        if words.range(of: "\\blent\\b", options: .regularExpression) != nil
            || words.contains("quadrages") || words.contains("passion") {
            return lentenWeekday
        }
        return String(localized: "Weekday", comment: "The day's rank in plain words, on the Mass and the Hours of Prayer and Home's Today's Prayer row: an ordinary weekday with no feast")
    }

    private static var lentenWeekday: String {
        String(localized: "Lenten Weekday", comment: "The day's rank in plain words, on the Mass and the Hours of Prayer and Home's Today's Prayer row: a weekday in Lent or Holy Week")
    }
}

// MARK: - MissalSection

/// One proper of the Mass — Introit, Collect, Gospel — or one fixed part
/// of the Ordo.
nonisolated struct MissalSection: Codable, Hashable {

    /// Latin name — "Introitus", "Oratio", "Evangelium"
    let id: String?

    /// English name — "Introit", "Collect", "Gospel"
    let label: String?

    /// Passages in order; each is an [english, latin] pair. A rare
    /// single-element passage carries the same text for both.
    let body: [[String]]
}

extension MissalSection {

    /// Mends the slips as a section is read, from the network or from
    /// the copy kept on the phone alike (a phone that kept the Order of
    /// Mass before this still holds the misprint).
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id)
        label = try c.decodeIfPresent(String.self, forKey: .label)
        body = try c.decode([[String]].self, forKey: .body).map { $0.map(MissalErrata.mended) }
    }
}

// MARK: - MissalErrata

/// Slips in Missale Meum's own text, mended as it is read. Each is the
/// exact words and nothing wider, so a text Missale Meum mends itself
/// passes through untouched. The website mends the same one
/// (`LumenViae.Office.Missal`, `@errata`): keep the two lists alike.
nonisolated enum MissalErrata {

    /// A misprint in Psalm 42, in the prayers at the foot of the altar
    static let slips: [(slip: String, mended: String)] = [
        ("the enemy afflictech me", "the enemy afflicteth me")
    ]

    static func mended(_ text: String) -> String {
        slips.reduce(text) { $0.replacingOccurrences(of: $1.slip, with: $1.mended) }
    }
}
