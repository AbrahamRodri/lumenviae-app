//
//  MysteryCategory.swift
//  Lumen Viae
//
//  The Rosary mystery categories, with display properties (colors, icons, days).
//  Raw values match the API strings. Luminous mysteries (added 2002) are not
//  part of the traditional daily rotation — only of the modern one, a
//  setting — but are available in the app either way.
//

import SwiftUI

enum MysteryCategory: String, Codable, CaseIterable, Hashable {

    // MARK: - Cases

    case joyful
    case sorrowful
    case glorious
    case luminous
    case sevenSorrows = "seven_sorrows"

    // MARK: - Category Groups

    /// All mystery categories including Luminous (for "View All" screen).
    /// The home grid's are the schedule's (`ScheduleService.weekCategories`).
    static let allCategories: [MysteryCategory] = [.joyful, .sorrowful, .glorious, .luminous, .sevenSorrows]

    // MARK: - Display Properties

    /// Human-readable name (e.g., "Joyful")
    var displayName: String {
        switch self {
        case .joyful: return String(localized: "Joyful", comment: "Short name of a set of mysteries, on cards and rows (Joyful, Sorrowful, Glorious, Luminous, Seven Sorrows)")
        case .sorrowful: return String(localized: "Sorrowful", comment: "Short name of a set of mysteries, on cards and rows (Joyful, Sorrowful, Glorious, Luminous, Seven Sorrows)")
        case .glorious: return String(localized: "Glorious", comment: "Short name of a set of mysteries, on cards and rows (Joyful, Sorrowful, Glorious, Luminous, Seven Sorrows)")
        case .luminous: return String(localized: "Luminous", comment: "Short name of a set of mysteries, on cards and rows (Joyful, Sorrowful, Glorious, Luminous, Seven Sorrows)")
        case .sevenSorrows: return String(localized: "Seven Sorrows", comment: "Short name of a set of mysteries, on cards and rows (Joyful, Sorrowful, Glorious, Luminous, Seven Sorrows)")
        }
    }

    /// The devotion's full title as a user reads it: "Joyful Mysteries",
    /// "Seven Sorrows of Mary". One place for the noun, so the picker
    /// header, the detail's context line and the prayer screen agree.
    var devotionTitle: String {
        switch self {
        case .joyful: return String(localized: "Joyful Mysteries", comment: "Full name of a set of mysteries, without an article; used alone as a title and inside sentences")
        case .sorrowful: return String(localized: "Sorrowful Mysteries", comment: "Full name of a set of mysteries, without an article; used alone as a title and inside sentences")
        case .glorious: return String(localized: "Glorious Mysteries", comment: "Full name of a set of mysteries, without an article; used alone as a title and inside sentences")
        case .luminous: return String(localized: "Luminous Mysteries", comment: "Full name of a set of mysteries, without an article; used alone as a title and inside sentences")
        case .sevenSorrows: return String(localized: "Seven Sorrows of Mary", comment: "Full name of a set of mysteries, without an article; used alone as a title and inside sentences")
        }
    }

    /// The devotion's name with its article, one sentence per set, so a
    /// translation gives each its own article
    var devotionTitleWithArticle: String {
        switch self {
        case .joyful: return String(localized: "The Joyful Mysteries", comment: "A set of mysteries' full name with its article: Home's featured card, and the title of the page after a finished Rosary")
        case .sorrowful: return String(localized: "The Sorrowful Mysteries", comment: "A set of mysteries' full name with its article: Home's featured card, and the title of the page after a finished Rosary")
        case .glorious: return String(localized: "The Glorious Mysteries", comment: "A set of mysteries' full name with its article: Home's featured card, and the title of the page after a finished Rosary")
        case .luminous: return String(localized: "The Luminous Mysteries", comment: "A set of mysteries' full name with its article: Home's featured card, and the title of the page after a finished Rosary")
        case .sevenSorrows: return String(localized: "The Seven Sorrows of Mary", comment: "A set of mysteries' full name with its article: Home's featured card, and the title of the page after a finished Rosary")
        }
    }

    /// The label for one decade by position: "The First Joyful Mystery",
    /// or, for the chaplet, "The First Sorrow of Mary". Callers uppercase
    /// or trim the article as their surface needs.
    ///
    /// One sentence per set, so a translation can place the ordinal and
    /// the set's adjective in its own order; the ordinal is
    /// `Constants.ordinalWord`.
    func mysteryLabel(ordinal number: Int) -> String {
        let ordinal = Constants.ordinalWord(number)
        switch self {
        case .joyful:
            return String(
                localized: "The \(ordinal) Joyful Mystery",
                comment: "Title of one decade of the Rosary by its place; the ordinal is a word like First, Second … Fifth"
            )
        case .sorrowful:
            return String(
                localized: "The \(ordinal) Sorrowful Mystery",
                comment: "Title of one decade of the Rosary by its place; the ordinal is a word like First, Second … Fifth"
            )
        case .glorious:
            return String(
                localized: "The \(ordinal) Glorious Mystery",
                comment: "Title of one decade of the Rosary by its place; the ordinal is a word like First, Second … Fifth"
            )
        case .luminous:
            return String(
                localized: "The \(ordinal) Luminous Mystery",
                comment: "Title of one decade of the Rosary by its place; the ordinal is a word like First, Second … Fifth"
            )
        case .sevenSorrows:
            return String(
                localized: "The \(ordinal) Sorrow of Mary",
                comment: "Title of one sorrow of the Seven Sorrows chaplet by its place; the ordinal is a word like First … Seventh"
            )
        }
    }

    /// The line under the opening prayers naming the decade they lead
    /// to: "Then the First Glorious Mystery". Whole, with its article, so
    /// a translation can set both in its own order.
    func leadInLabel(ordinal number: Int) -> String {
        let ordinal = Constants.ordinalWord(number)
        switch self {
        case .joyful:
            return String(localized: "Then the \(ordinal) Joyful Mystery", comment: "Prayer screen, the opening prayers: the decade they lead to, as a whole line; the ordinal is a word like First")
        case .sorrowful:
            return String(localized: "Then the \(ordinal) Sorrowful Mystery", comment: "Prayer screen, the opening prayers: the decade they lead to, as a whole line; the ordinal is a word like First")
        case .glorious:
            return String(localized: "Then the \(ordinal) Glorious Mystery", comment: "Prayer screen, the opening prayers: the decade they lead to, as a whole line; the ordinal is a word like First")
        case .luminous:
            return String(localized: "Then the \(ordinal) Luminous Mystery", comment: "Prayer screen, the opening prayers: the decade they lead to, as a whole line; the ordinal is a word like First")
        case .sevenSorrows:
            return String(localized: "Then the \(ordinal) Sorrow of Mary", comment: "Prayer screen, the opening prayers: the decade they lead to, as a whole line; the ordinal is a word like First")
        }
    }

    /// The same place as running text, without the article, for a
    /// sentence that supplies its own ("Continue at the Third Joyful
    /// Mystery"): "Third Joyful Mystery", "Third Sorrow of Mary".
    func mysteryPlaceLabel(ordinal number: Int) -> String {
        let ordinal = Constants.ordinalWord(number)
        switch self {
        case .joyful:
            return String(
                localized: "\(ordinal) Joyful Mystery",
                comment: "Where an unfinished Rosary stopped, set inside a sentence after an article (Continue at the …); the ordinal is a word like Third"
            )
        case .sorrowful:
            return String(
                localized: "\(ordinal) Sorrowful Mystery",
                comment: "Where an unfinished Rosary stopped, set inside a sentence after an article (Continue at the …); the ordinal is a word like Third"
            )
        case .glorious:
            return String(
                localized: "\(ordinal) Glorious Mystery",
                comment: "Where an unfinished Rosary stopped, set inside a sentence after an article (Continue at the …); the ordinal is a word like Third"
            )
        case .luminous:
            return String(
                localized: "\(ordinal) Luminous Mystery",
                comment: "Where an unfinished Rosary stopped, set inside a sentence after an article (Continue at the …); the ordinal is a word like Third"
            )
        case .sevenSorrows:
            return String(
                localized: "\(ordinal) Sorrow of Mary",
                comment: "Where an unfinished chaplet stopped, set inside a sentence after an article (Continue at the …); the ordinal is a word like Third"
            )
        }
    }

    /// What the mysteries are about, in everyday words — the line under
    /// the name on every card, so it is the explanation a newcomer reads
    var subtitle: String {
        switch self {
        case .joyful:      return String(localized: "Jesus’ birth and childhood", comment: "One line under a set of mysteries' name on cards and banners, saying in everyday words what the set is about")
        case .sorrowful:   return String(localized: "Jesus’ suffering and death", comment: "One line under a set of mysteries' name on cards and banners, saying in everyday words what the set is about")
        case .glorious:    return String(localized: "Jesus risen, and Mary in glory", comment: "One line under a set of mysteries' name on cards and banners, saying in everyday words what the set is about")
        case .luminous:    return String(localized: "Jesus’ public life", comment: "One line under a set of mysteries' name on cards and banners, saying in everyday words what the set is about")
        case .sevenSorrows: return String(localized: "Mary in her grief", comment: "One line under a set of mysteries' name on cards and banners, saying in everyday words what the set is about")
        }
    }

    /// Icon for this category — the ONLY icon mapping for mystery
    /// categories; every surface (pickers, journal, chips) reads this.
    /// Star of Bethlehem for the Incarnation, crown of thorns for the
    /// Passion, the Resurrection banner for the Glorious, the dove over
    /// the Jordan for the Mysteries of Light, and Mary's heart pierced by
    /// Simeon's sword for her sorrows.
    var iconName: String {
        switch self {
        case .joyful:      return "lv-star"
        case .sorrowful:   return "lv-crown-of-thorns"
        case .glorious:    return "lv-banner"
        case .luminous:    return "lv-jordan"
        case .sevenSorrows: return "lv-pierced-heart"
        }
    }

    /// Representative image asset name for this category (used on home screen cards)
    var cardImageName: String { card.name }

    /// Where the subject sits in the card painting, normalized to the
    /// canvas: the server's framing, else the app's (`ownCardFocalPoint`)
    var cardFocalPoint: UnitPoint { card.focal }

    /// Where the subject sits for Home's arch, which narrows to a point:
    /// the card's framing, except the Resurrection, whose risen Christ is
    /// so high on the canvas that the card's crop left his head in the
    /// point of the arch. Framed from the top, he stands whole under it.
    /// A painting the console hangs in its place keeps its own framing.
    var heroFocalPoint: UnitPoint {
        if self == .glorious, card.name == ownCardImageName {
            return UnitPoint(x: 0.5, y: 0)
        }
        return card.focal
    }

    /// The painting at the head of the mysteries' page, which stands tall
    /// and dissolves at its foot: the card's, except the Joyful, whose
    /// Nativity is dark where the name and the tabs stand. A painting the
    /// console hangs in the card's place heads the page too.
    var pagePainting: (name: String, focal: UnitPoint) {
        if self == .joyful, card.name == ownCardImageName {
            return ("joyful_nativity", UnitPoint(x: 0.5, y: 0.72))
        }
        return (card.name, heroFocalPoint)
    }

    private var card: PaintingLibrary.Placed {
        PaintingLibrary.current.placed(
            "category:\(rawValue)", own: .init(name: ownCardImageName, focal: ownCardFocalPoint, caption: ""))
    }

    private var ownCardImageName: String {
        switch self {
        case .joyful:      return "joyful_annunciation"
        case .sorrowful:   return "sorrowful_agony"
        case .glorious:    return "glorious_resurrection"
        case .luminous:    return "luminous_baptism"
        case .sevenSorrows: return "seven_sorrows_pieta"
        }
    }

    /// Where the subject sits in each card painting, normalized to the
    /// canvas — the point a crop should keep at any size. See `FocalFill`.
    ///
    /// The centred paintings are centred. The Resurrection and the Pietà
    /// are both tall canvases carrying their subject high — the risen
    /// Christ a fifth of the way down, the Pietà's halos and faces a
    /// little under a third — so a centred crop leaves a card of drapery
    /// and onlookers. Naming the point, rather than an edge plus a nudge
    /// in points, is what lets the same painting crop right on a 160pt
    /// card, a 260pt frontispiece and a 40pt thumbnail, and it is the rule
    /// API artwork arrives with, so bundled fallbacks obey the same one.
    private var ownCardFocalPoint: UnitPoint {
        switch self {
        case .glorious:     return UnitPoint(x: 0.5, y: 0.22)
        case .sevenSorrows: return UnitPoint(x: 0.5, y: 0.30)
        case .joyful, .sorrowful, .luminous: return .center
        }
    }

    /// Asset catalog image name for a specific mystery in this category,
    /// following the `mystery_<category>_<order>` convention.
    func imageName(for order: Int) -> String {
        "mystery_\(rawValue)_\(order)"
    }

    /// The days this mystery is prayed on the user's schedule, said in
    /// words by `ScheduleService` so the words and the rule cannot part.
    /// Sunday follows the season. The Luminous, outside the traditional
    /// rotation, and the chaplet, outside both, say when they are kept.
    var daysPrayed: String {
        if let days = ScheduleService.daysPrayed(self) { return days }
        switch self {
        case .sevenSorrows:
            return String(
                localized: "Fridays and September 15",
                comment: "When the Seven Sorrows chaplet is prayed, under its title on the mysteries' page"
            )
        default:
            return String(
                localized: "Any day you choose",
                comment: "When a set of mysteries outside the weekly schedule is prayed, under its title on the mysteries' page"
            )
        }
    }

    // MARK: - Initialization

    /// Creates a category from an API string, normalizing case variations.
    init?(fromAPIString string: String) {
        self.init(rawValue: string.lowercased())
    }
}
