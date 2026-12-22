//
//  MissalOrderData.swift
//  Lumen Viae
//
//  The shape of the Mass, as data: what the body does during each part,
//  which parts are the day's own (the propers) against the fixed frame
//  around them (the Ordinary), and where every part of the Ordinary
//  stands among the propers — Asperges through the Last Gospel, after
//  the order of the 1962 Missale Romanum (cf. the Ipsissima Verba
//  Extraordinary Form order-of-Mass reference). Missale Meum serves the
//  propers in liturgical order but says nothing about posture, tier, or
//  the Ordinary's places, so all of that lives here, keyed by the
//  section names the API uses.
//
//  The variable parts are computed per day as best the data allows:
//  the Gloria falls away with penitential vestments, the Credo belongs
//  to Sundays and the greater feasts, the Asperges to the sung Sunday
//  Mass, the incensing to High Mass, and the Leonine prayers to Low.
//
//  Sections the tables don't know — Candlemas's blessing of candles,
//  the Holy Week rites — read as propers with no posture cue, so an
//  unusual day degrades to a plain page, never a broken one.
//

import Foundation

// MARK: - MissalPosture

/// What the congregation does through a section, broadly.
enum MissalPosture: String {
    case stand = "Stand"
    case sit = "Sit"
    case kneel = "Kneel"

    /// The posture as the reader's cue says it: STAND, SIT, KNEEL
    var label: String {
        switch self {
        case .stand: return String(localized: "Stand", comment: "The Mass: posture cue beside a part of the Mass, what the congregation does (stand)")
        case .sit: return String(localized: "Sit", comment: "The Mass: posture cue beside a part of the Mass, what the congregation does (sit)")
        case .kneel: return String(localized: "Kneel", comment: "The Mass: posture cue beside a part of the Mass, what the congregation does (kneel)")
        }
    }
}

// MARK: - MissalReaderSection

/// One section of the day's Mass as the reader shows it: the text
/// joined to the bundled knowledge of its place — names in both
/// tongues, posture, and whether it is proper to the day.
struct MissalReaderSection: Identifiable {
    let id: String
    let latinName: String
    let englishName: String
    let isProper: Bool
    let posture: MissalPosture?
    let section: MissalSection

    /// The chant of the library that sings it (`ChantDoors`)
    var chantID: String?

    /// The name the page, the rail and the list of parts call it by
    var name: String { englishName.isEmpty ? latinName : englishName }

    /// The Latin for the list of parts. A commemoration's ("Commemoratio
    /// Oratio") only says "also remembered" again, and is left out.
    var indexLatin: String? {
        latinName.isEmpty || latinName.hasPrefix("Commemoratio") ? nil : latinName
    }
}

extension Array where Element == MissalReaderSection {

    /// What the people do at each section, only where it changes from the
    /// section before: STAND over eight parts in a row said it seven times
    /// too many
    var postureChanges: [MissalPosture?] {
        var current: MissalPosture?
        return map { section in
            guard let posture = section.posture, posture != current else { return nil }
            current = posture
            return posture
        }
    }
}

// MARK: - MissalOrderData

enum MissalOrderData {

    // MARK: - Proper Roles

    private struct Role {
        let posture: MissalPosture?
        let isProper: Bool
    }

    /// Posture and tier for the section ids the propers use, keyed
    /// lowercased. The Preface travels with the propers — the day
    /// decides which one — but belongs to the Ordinary's tier.
    private static let roles: [String: Role] = [
        "introitus":                    Role(posture: .stand, isProper: true),
        "oratio":                       Role(posture: .stand, isProper: true),
        "commemoratio oratio":          Role(posture: .stand, isProper: true),
        "lectio":                       Role(posture: .sit, isProper: true),
        "epistola":                     Role(posture: .sit, isProper: true),
        "graduale":                     Role(posture: .sit, isProper: true),
        "tractus":                      Role(posture: .sit, isProper: true),
        "sequentia":                    Role(posture: .sit, isProper: true),
        "evangelium":                   Role(posture: .stand, isProper: true),
        "offertorium":                  Role(posture: .sit, isProper: true),
        "secreta":                      Role(posture: .sit, isProper: true),
        "commemoratio secreta":         Role(posture: .sit, isProper: true),
        "prefatio":                     Role(posture: .stand, isProper: false),
        "communio":                     Role(posture: .kneel, isProper: true),
        "postcommunio":                 Role(posture: .stand, isProper: true),
        "commemoratio postcommunio":    Role(posture: .stand, isProper: true)
    ]

    // MARK: - Plain Names

    /// The day's own sections named plainly, keyed like `roles`. The
    /// Mass's technical names ("Introit", "Secret", "Postcommunion")
    /// stand beneath as the Latin secondary line, so a reader can still
    /// find the same part in a hand missal.
    private static let plainNames: [String: String] = [
        "introitus": String(localized: "Entrance Chant", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "oratio": String(localized: "Opening Prayer", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "commemoratio oratio": String(localized: "Opening Prayer, also remembered", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "lectio": String(localized: "First Reading", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "epistola": String(localized: "First Reading", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "graduale": String(localized: "Chant Between the Readings", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "tractus": String(localized: "Chant Between the Readings", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "sequentia": String(localized: "Feast Poem", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "evangelium": String(localized: "Gospel", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "offertorium": String(localized: "Offertory Chant", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "secreta": String(localized: "Prayer over the Gifts", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "commemoratio secreta": String(localized: "Prayer over the Gifts, also remembered", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "prefatio": String(localized: "Preface", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "communio": String(localized: "Communion Chant", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "postcommunio": String(localized: "Prayer after Communion", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        "commemoratio postcommunio": String(localized: "Prayer after Communion, also remembered", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it")
    ]

    /// A section's plain English name, or nil when the map does not
    /// know it. Also matched on a prefix, since the API names a second
    /// lesson or a seasonal variant "Lectio 2", "Graduale (Allelúja)".
    static func plainName(for section: MissalSection) -> String? {
        let key = sectionKey(section)
        if let name = plainNames[key] ?? ordinaryNames[key] { return name }
        let head = key.split(whereSeparator: { !$0.isLetter && $0 != " " }).first
            .map { String($0).trimmingCharacters(in: .whitespaces) } ?? key
        return plainNames[head] ?? ordinaryNames[head]
    }

    /// The fixed parts' plain names, keyed by the Ordo's own labels, so
    /// the Order of Mass page names them as the day's page does
    private static let ordinaryNames: [String: String] = {
        let parts: [OrdinaryPart] = [asperges] + beforeIntroit + [kyrie, gloria, credo]
            + afterOffertory + [canon] + afterCanon + closing
        var names = Dictionary(parts.map { ($0.ordoLabel, $0.englishName) },
                               uniquingKeysWith: { first, _ in first })
        names["offertory"] = String(localized: "Offertory Chant", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it")
        names["preface"] = String(localized: "Preface", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it")
        names["sanctus"] = String(localized: "Holy, Holy, Holy", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it")
        names["pater noster"] = String(localized: "Our Father", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it")
        return names
    }()

    // MARK: - Ordinary Parts

    /// One fixed part of the Mass, drawn from the Ordo by its label.
    private struct OrdinaryPart {
        /// `MissalSection.label` in the Ordo, lowercased
        let ordoLabel: String
        let latinName: String
        let englishName: String
        let posture: MissalPosture

        /// Nil: the part belongs to every Mass. True: High Mass only.
        /// False: Low Mass only.
        var highMassOnly: Bool? = nil
    }

    private static let asperges = OrdinaryPart(
        ordoLabel: "asperges",
        latinName: "Asperges",
        englishName: String(localized: "Sprinkling with Holy Water", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        posture: .stand,
        highMassOnly: true
    )

    /// Before the day's Introit
    private static let beforeIntroit: [OrdinaryPart] = [
        OrdinaryPart(
            ordoLabel: "prayers at the foot of the altar",
            latinName: "At the Foot of the Altar",
            englishName: String(localized: "At the Foot of the Altar", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .kneel
        )
    ]

    /// After the day's Introit — the Gloria only when the day says it
    private static let kyrie = OrdinaryPart(
        ordoLabel: "kyrie",
        latinName: "Kyrie",
        englishName: String(localized: "Lord, Have Mercy", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        posture: .stand
    )

    private static let gloria = OrdinaryPart(
        ordoLabel: "gloria",
        latinName: "Gloria",
        englishName: String(localized: "Glory to God", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        posture: .stand
    )

    /// After the day's Gospel, when the day says it
    private static let credo = OrdinaryPart(
        ordoLabel: "credo",
        latinName: "Credo",
        englishName: String(localized: "The Creed", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        posture: .stand
    )

    /// After the day's Offertory verse, through the Secret
    private static let afterOffertory: [OrdinaryPart] = [
        OrdinaryPart(
            ordoLabel: "offertory prayers",
            latinName: "Offertory Prayers",
            englishName: String(localized: "Offertory Prayers", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .sit
        ),
        OrdinaryPart(
            ordoLabel: "incensing",
            latinName: "Incensing",
            englishName: String(localized: "Incensing", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .sit,
            highMassOnly: true
        ),
        OrdinaryPart(
            ordoLabel: "lavabo",
            latinName: "Lavabo",
            englishName: String(localized: "Washing of the Hands", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .sit
        ),
        OrdinaryPart(
            ordoLabel: "prayer to the most holy trinity",
            latinName: "Súscipe, Sancta Trínitas",
            englishName: String(localized: "Prayer to the Holy Trinity", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .sit
        ),
        OrdinaryPart(
            ordoLabel: "orate fratres",
            latinName: "Oráte, Fratres",
            englishName: String(localized: "Pray, Brethren", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .sit
        )
    ]

    /// The Canon itself; the Our Father follows it, then everything to
    /// the ablutions — all before the day's Communion verse.
    private static let canon = OrdinaryPart(
        ordoLabel: "canon",
        latinName: "Canon Missæ",
        englishName: String(localized: "Eucharistic Prayer", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
        posture: .kneel
    )

    private static let afterCanon: [OrdinaryPart] = [
        OrdinaryPart(
            ordoLabel: "fraction – breaking of the sacred host",
            latinName: "Fractio",
            englishName: String(localized: "Breaking of the Host", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .kneel
        ),
        OrdinaryPart(
            ordoLabel: "agnus dei",
            latinName: "Agnus Dei",
            englishName: String(localized: "Lamb of God", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .kneel
        ),
        OrdinaryPart(
            ordoLabel: "prayers for holy communion",
            latinName: "Prayers for Holy Communion",
            englishName: String(localized: "Prayers for Holy Communion", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .kneel
        ),
        OrdinaryPart(
            ordoLabel: "communion of the priest",
            latinName: "Communion of the Priest",
            englishName: String(localized: "Communion of the Priest", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .kneel
        ),
        OrdinaryPart(
            ordoLabel: "communion of the people",
            latinName: "Communion of the People",
            englishName: String(localized: "Communion of the People", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .kneel
        ),
        OrdinaryPart(
            ordoLabel: "ablutions",
            latinName: "Ablutiones",
            englishName: String(localized: "Cleansing of the Vessels", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .sit
        )
    ]

    /// After the day's Postcommunion, closing the Mass
    private static let closing: [OrdinaryPart] = [
        OrdinaryPart(
            ordoLabel: "conclusion",
            latinName: "Ite, Missa Est",
            englishName: String(localized: "The Mass Is Ended", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .stand
        ),
        OrdinaryPart(
            ordoLabel: "the last gospel",
            latinName: "Ultimum Evangélium",
            englishName: String(localized: "Closing Gospel", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .stand
        ),
        OrdinaryPart(
            ordoLabel: "prayers ordered by the pope leo xiii",
            latinName: "Preces Leoninæ",
            englishName: String(localized: "Prayers after Mass", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
            posture: .kneel,
            highMassOnly: false
        )
    ]

    // MARK: - Commemorations

    /// What a day also remembers, so its second prayers can say which day
    /// they belong to: "Opening Prayer, of the weekday"
    enum Commemorated { case weekday, sunday, feast }

    static func commemorated(_ info: MissalInfo?) -> Commemorated {
        guard let remembered = info?.commemorations, remembered.count == 1,
              let title = remembered.first?.title else { return .feast }
        if DayRank.isWeekday(title) { return .weekday }
        return DayRank.isSunday(title) ? .sunday : .feast
    }

    private static func commemorationName(for section: MissalSection, _ kind: Commemorated) -> String? {
        let prefix = "commemoratio "
        let key = sectionKey(section)
        guard key.hasPrefix(prefix),
              let part = plainNames[String(key.dropFirst(prefix.count))] else { return nil }
        switch kind {
        case .weekday:
            return String(localized: "\(part), of the weekday", comment: "The Mass: a second prayer said for the weekday a feast falls on; the prayer's name, like Opening Prayer, of the weekday")
        case .sunday:
            return String(localized: "\(part), of the Sunday", comment: "The Mass: a second prayer said for the Sunday a feast falls on; the prayer's name, like Opening Prayer, of the Sunday")
        case .feast:
            return nil
        }
    }

    // MARK: - Day Rules

    /// The Gloria falls away with the penitential colours — violet,
    /// black, and the rose that stands in for violet twice a year.
    static func saysGloria(_ info: MissalInfo?) -> Bool {
        guard let first = info?.colors?.first else { return true }
        return !["v", "b", "p"].contains(first)
    }

    /// The Credo belongs to Sundays and the greater feasts: every feast of
    /// the first class, and those of the second that are of Our Lord, Our
    /// Lady, an Apostle or an Evangelist, or fall in Christmas's octave.
    /// The second class's other three saints have none, nor do the dead,
    /// a vigil, a weekday or Holy Thursday.
    static func saysCredo(_ info: MissalInfo?, date: Date) -> Bool {
        if info?.colors?.first == "b" { return false }
        if Calendar.current.component(.weekday, from: date) == 1 { return true }
        guard let info, let rank = info.rank, rank <= 2 else { return false }
        if DayRank.isInPentecostOctave(info.title, rank: rank) { return true }
        let title = info.title.lowercased()
        return !DayRank.isWeekday(title) && !withoutCredo.contains { title.hasPrefix($0) }
    }

    private static let withoutCredo = [
        "vigil", "holy thursday", "holy saturday", "st. anne", "st. joachim", "st. lawrence",
    ]

    /// The Asperges opens the principal sung Mass of a Sunday.
    static func saysAsperges(date: Date, highMass: Bool) -> Bool {
        highMass && Calendar.current.component(.weekday, from: date) == 1
    }

    // MARK: - Building the Page

    /// The reader's section list for one Mass: the day's propers in the
    /// order the API serves them and — when the full Mass is asked for
    /// and the Ordo is on hand — the whole Ordinary let into its
    /// places, its variable parts decided by the day and by whether the
    /// Mass is sung. Propers-only keeps the day's own texts alone.
    static func readerSections(
        propers: [MissalSection],
        ordo: [MissalSection],
        scope: MissalScope,
        info: MissalInfo?,
        date: Date,
        highMass: Bool
    ) -> [MissalReaderSection] {
        var builder = Builder(ordo: ordo, scope: scope, highMass: highMass, commemorated: commemorated(info))

        let keys = propers.map { sectionKey($0) }
        let carried = Set(keys)

        // The Ordinary is laid out on the Mass's own fixed order and
        // merged with the propers, rather than hung off proper sections
        // the day may not carry: a Mass the API serves with no Prefatio
        // still reaches its Sanctus, and one with no Communio still gets
        // its Canon.
        var pending: [(station: Int, emit: (inout Builder) -> Void)] = []
        func schedule(_ station: Int, _ emit: @escaping (inout Builder) -> Void) {
            pending.append((station, emit))
        }

        if saysAsperges(date: date, highMass: highMass) {
            schedule(Station.asperges) { $0.add(asperges) }
        }
        schedule(Station.foreMass) { $0.add(beforeIntroit) }
        schedule(Station.kyrie) { $0.add(kyrie) }
        if saysGloria(info) { schedule(Station.gloria) { $0.add(gloria) } }
        if saysCredo(info, date: date) { schedule(Station.credo) { $0.add(credo) } }
        // The Offertory dialogue opens the day's Offertory verse where
        // there is one — see the prefix below — and stands on its own
        // where there isn't.
        if !carried.contains("offertorium") {
            schedule(Station.offertoryDialogue) { $0.addOffertoryDialogue() }
        }
        schedule(Station.offertoryPrayers) { $0.add(afterOffertory) }
        schedule(Station.sursumCorda) { $0.addSursumCorda() }
        // The day's own Preface yields the Ordo's; a day that brought
        // none reads the Common Preface in its place.
        if !carried.contains("prefatio") {
            schedule(Station.preface) { $0.addCommonPreface() }
        }
        schedule(Station.sanctus) { $0.addSanctus() }
        schedule(Station.canon) { $0.add(canon) }
        schedule(Station.paterNoster) { $0.addPaterNoster() }
        schedule(Station.fraction) { $0.add(afterCanon) }
        schedule(Station.closing) { $0.add(closing) }

        pending.sort { $0.station < $1.station }

        var next = 0
        // A section the tables don't know keeps the station of the one
        // before it, so an unusual rite stays where the API put it
        // instead of dragging the Ordinary out of order around it.
        var station = 0

        for (index, section) in propers.enumerated() {
            let key = keys[index]
            station = stations[key] ?? station

            while next < pending.count, pending[next].station < station {
                pending[next].emit(&builder)
                next += 1
            }

            builder.addProper(
                section,
                index: index,
                role: roles[key],
                prefixedBy: key == "offertorium" ? builder.ordoBody("offertory") : []
            )
        }

        while next < pending.count {
            pending[next].emit(&builder)
            next += 1
        }

        return builder.sections
    }

    /// The API's own name for a section, lowercased — the key both the
    /// role table and the station table are read with.
    private static func sectionKey(_ section: MissalSection) -> String {
        (trimmed(section.id) ?? trimmed(section.label) ?? "").lowercased()
    }

    // MARK: - Stations

    /// Where each part stands in the fixed order of the Mass. The
    /// propers and the Ordinary share one scale, so the page is built
    /// by merging two ordered streams — which is what lets a missing
    /// proper cost only itself.
    private enum Station {
        static let asperges = 10
        static let foreMass = 20
        static let introit = 30
        static let kyrie = 40
        static let gloria = 50
        static let collect = 60
        static let epistle = 70
        static let gradual = 80
        static let gospel = 90
        static let credo = 100
        static let offertoryDialogue = 105
        static let offertory = 110
        static let offertoryPrayers = 120
        static let secret = 130
        static let sursumCorda = 140
        static let preface = 150
        static let sanctus = 160
        static let canon = 170
        static let paterNoster = 180
        static let fraction = 190
        static let communion = 200
        static let postcommunion = 210
        static let closing = 220
    }

    /// The station of each proper section id the API serves.
    private static let stations: [String: Int] = [
        "introitus":                    Station.introit,
        "oratio":                       Station.collect,
        "commemoratio oratio":          Station.collect,
        "lectio":                       Station.epistle,
        "epistola":                     Station.epistle,
        "graduale":                     Station.gradual,
        "tractus":                      Station.gradual,
        "sequentia":                    Station.gradual,
        "evangelium":                   Station.gospel,
        "offertorium":                  Station.offertory,
        "secreta":                      Station.secret,
        "commemoratio secreta":         Station.secret,
        "prefatio":                     Station.preface,
        "communio":                     Station.communion,
        "postcommunio":                 Station.postcommunion,
        "commemoratio postcommunio":    Station.postcommunion
    ]

    // MARK: - Builder

    /// Accumulates the page, resolving Ordo parts and keeping the
    /// once-only and scope rules in one place.
    private struct Builder {
        let ordo: [MissalSection]
        let scope: MissalScope
        let highMass: Bool
        let commemorated: Commemorated

        var sections: [MissalReaderSection] = []

        private var includesOrdinary: Bool { scope == .full && !ordo.isEmpty }

        // MARK: Propers

        mutating func addProper(
            _ section: MissalSection,
            index: Int,
            role: Role?,
            prefixedBy prefix: [[String]] = []
        ) {
            // Every section the day served belongs on the day's page,
            // whatever tier it reads at. `isProper` decides what VoiceOver
            // calls the day's own and nothing else: the Preface is set at the
            // Ordinary's tier but is the day's own text, and treating
            // the flag as a visibility test dropped it from every
            // propers-only page — and from every page loaded before the
            // Ordo arrived.
            let isProper = role?.isProper ?? true

            let latin = MissalOrderData.trimmed(section.id)
            // The plain name first, from the bundled map; the API's own
            // English ("Introit", "Secret") only for a section the map
            // does not know, which an unusual day may bring
            let english = MissalOrderData.commemorationName(for: section, commemorated)
                ?? MissalOrderData.plainName(for: section)
                ?? MissalOrderData.trimmed(section.label)

            var body = section.body
            if includesOrdinary, !prefix.isEmpty {
                body = prefix + body
            }

            sections.append(MissalReaderSection(
                id: "proper-\(index)",
                latinName: latin ?? english ?? "",
                englishName: english ?? latin ?? "",
                isProper: isProper,
                posture: role?.posture,
                section: MissalSection(id: section.id, label: section.label, body: body)
            ))
        }

        // MARK: Ordinary Parts

        mutating func add(_ parts: [OrdinaryPart]) {
            for part in parts { add(part) }
        }

        mutating func add(_ part: OrdinaryPart) {
            guard includesOrdinary else { return }
            if let highOnly = part.highMassOnly, highOnly != highMass { return }

            let body = ordoBody(part.ordoLabel)
            guard !body.isEmpty else { return }

            append(part, body: body)
        }

        /// The prayer passages of one Ordo section — the single-sided
        /// rubric commentary and the "– Introit in today Mass –"
        /// placeholders left out.
        func ordoBody(_ label: String) -> [[String]] {
            guard includesOrdinary,
                  let section = ordo.first(where: {
                      MissalOrderData.trimmed($0.label)?.lowercased() == label
                  }) else { return [] }

            return section.body.filter { passage in
                guard passage.count > 1 else { return false }
                let first = passage[0].trimmingCharacters(in: .whitespacesAndNewlines)
                return !(first.hasPrefix("–") && first.hasSuffix("–"))
            }
        }

        /// The Ordinary's ℣ ℟ dialogue as a section of its own — used
        /// only where the day serves no Offertory verse for it to open.
        mutating func addOffertoryDialogue() {
            let body = ordoBody("offertory")
            guard !body.isEmpty else { return }

            append(
                OrdinaryPart(
                    ordoLabel: "offertory",
                    latinName: "Offertorium",
                    englishName: String(localized: "Offertory Chant", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
                    posture: .sit
                ),
                body: body
            )
        }

        /// The Ordo's own Preface — the Common one — standing where the
        /// day's would, on a day that brought none. Everything between
        /// the dialogue and the Sanctus, both of which are set apart.
        mutating func addCommonPreface() {
            let body = ordoBody("preface")
            guard body.count >= 3 else { return }

            append(
                OrdinaryPart(
                    ordoLabel: "common preface",
                    latinName: "Præfatio Communis",
                    englishName: String(localized: "Common Preface", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
                    posture: .stand
                ),
                body: Array(body.dropFirst().dropLast())
            )
        }

        /// The Ordo's Preface section holds the ℣ ℟ dialogue, the
        /// Common Preface, and the Sanctus. The dialogue stands before
        /// the day's own Preface, the Sanctus after it, and the Common
        /// Preface text yields to the day's — the whole section is used
        /// only when the day brought none.
        mutating func addSursumCorda() {
            let body = ordoBody("preface")
            guard let dialogue = body.first else { return }

            append(
                OrdinaryPart(
                    ordoLabel: "preface",
                    latinName: "Sursum Corda",
                    englishName: String(localized: "Lift Up Your Hearts", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
                    posture: .stand
                ),
                body: [dialogue]
            )
        }

        mutating func addSanctus() {
            let body = ordoBody("preface")
            guard body.count >= 2, let sanctus = body.last else { return }

            append(
                OrdinaryPart(
                    ordoLabel: "sanctus",
                    latinName: "Sanctus",
                    englishName: String(localized: "Holy, Holy, Holy", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
                    posture: .kneel
                ),
                body: [sanctus]
            )
        }

        /// The Our Father with its introduction — "Admonished by Thy
        /// saving precepts…" — which the Ordo keeps as its own little
        /// section labelled "Communion".
        mutating func addPaterNoster() {
            let body = ordoBody("communion") + ordoBody("pater noster")
            guard !body.isEmpty else { return }

            append(
                OrdinaryPart(
                    ordoLabel: "pater noster",
                    latinName: "Pater Noster",
                    englishName: String(localized: "Our Father", comment: "The Mass: a part of the Mass named plainly in English, as a heading in the reader and its index; the Latin name stands beside it"),
                    posture: .kneel
                ),
                body: body
            )
        }

        private mutating func append(_ part: OrdinaryPart, body: [[String]]) {
            sections.append(MissalReaderSection(
                id: "ordo-\(part.ordoLabel)-\(sections.count)",
                latinName: part.latinName,
                englishName: part.englishName,
                isProper: false,
                posture: part.posture,
                section: MissalSection(id: nil, label: part.ordoLabel, body: body)
            ))
        }
    }

    private static func trimmed(_ string: String?) -> String? {
        guard let value = string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty else { return nil }
        return value
    }
}
