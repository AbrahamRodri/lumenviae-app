//
//  ChantDoors.swift
//  Lumen Viae
//
//  Which chant of the library sings a part of the Mass or of an hour, so
//  the list of parts can hold a door to it (Abraham, 22 Dec 2026, "put it
//  in the menu"; the note is `ReaderIndexSheet`'s).
//
//  A hymn, a sequence or an antiphon has a door only where the chant's own
//  opening words stand in the part's Latin. Nothing is guessed from the
//  calendar, so a day with a hymn the library does not sing has no door.
//  The parts of the Mass whose words never change take their melody from
//  the day (`MassSetting`): the library sings two Masses, for feasts and
//  for the Sundays through the year, and none for Advent, Lent, a weekday
//  or the dead, which have no doors rather than another day's melody.
//

import Foundation

// MARK: - MassSetting

/// A sung setting of the Mass's unchanging parts that the library holds
enum MassSetting: String, Hashable {
    /// Mass VIII, for feasts and any Sunday
    case angels
    /// Mass XI, for the Sundays through the year
    case orbisFactor

    var kyrie: String { self == .angels ? "kyrie_de_angelis" : "kyrie_orbis_factor" }
    var gloria: String { self == .angels ? "gloria_de_angelis" : "gloria_orbis_factor" }
    var sanctus: String { self == .angels ? "sanctus_de_angelis" : "sanctus_orbis_factor" }
    var agnus: String { self == .angels ? "agnus_de_angelis" : "agnus_orbis_factor" }

    /// The setting a day is sung in, or nil where the library has none
    /// for it: violet, rose and black days, and weekdays
    static func of(_ info: MissalInfo?, date: Date) -> MassSetting? {
        guard let info else { return nil }
        let colors = info.colors ?? []
        guard !colors.contains(where: { ["v", "b", "p"].contains($0) }),
              !DayRank.isWeekday(info.title) else { return nil }

        if Calendar.current.component(.weekday, from: date) == 1 {
            return colors.first == "g" ? .orbisFactor : .angels
        }
        guard let rank = info.rank, rank <= 3 else { return nil }
        return .angels
    }
}

// MARK: - ChantDoors

enum ChantDoors {

    // MARK: - The Hours

    /// The hymns an hour can hold. The library's Stabat Mater is the
    /// Mass's sequence, another melody than the hour's hymn, and is not
    /// among them.
    static let hymns = [
        "en_clara_vox", "creator_alme", "jesu_redemptor", "jesu_dulcis_memoria", "lucis_creator",
        "o_gloriosa", "quem_terra", "ave_maris_stella_feasts", "audi_benigne", "vexilla_regis",
        "ad_regias", "aurora_caelum", "jesu_nostra_redemptio", "veni_creator", "pange_lingua",
        "te_joseph", "ut_queant_laxis", "salvete_christi_vulnera", "te_saeculorum",
    ]

    /// The songs to Mary that close the night prayer, in their simple melody
    static let songsToMary = [
        "alma_redemptoris_simple", "ave_regina_simple", "regina_caeli_simple", "salve_regina_simple",
    ]

    /// The antiphons of the Magnificat from 17 to 23 December
    private static let greatAntiphons = ChantCatalog.all.map(\.id)
        .filter { $0.hasPrefix("o_") && $0.hasSuffix("_magnificat") }

    /// The chant of one part of an hour
    static func chant(for section: OfficeReaderSection) -> String? {
        guard section.hasName else { return nil }
        if section.englishName == "Magnificat" {
            return sung(among: greatAntiphons, in: section.latin) ?? known("magnificat")
        }
        if section.latinName.hasPrefix("Antiphona finalis") {
            return sung(among: songsToMary, in: section.latin)
        }
        guard section.latinName.contains("Hymnus") else { return nil }
        return sung(among: hymns, in: section.latin)
    }

    // MARK: - The Mass

    /// The chants a day's own texts can hold: the sequences, Holy
    /// Thursday's two, and the offertory Ave Maria of Advent
    static let propers = [
        "victimae_paschali", "veni_sancte_spiritus", "lauda_sion", "stabat_mater", "dies_irae",
        "ubi_caritas", "pange_lingua", "ave_maria_antiphon",
    ]

    /// The chant of one part of the day's Mass
    static func chant(for section: MissalReaderSection, setting: MassSetting?, date: Date) -> String? {
        // The Ordinary's parts carry the Ordo's label and no Latin id
        guard section.section.id == nil else {
            return sung(among: propers, in: latinLines(of: section.section))
        }
        switch section.section.label {
        case "asperges": return known(PrayerBook.isEastertide(date) ? "vidi_aquam" : "asperges_me")
        case "kyrie": return known(setting?.kyrie)
        case "gloria": return known(setting?.gloria)
        case "credo": return known("credo_iii")
        case "sanctus": return known(setting?.sanctus)
        case "agnus dei": return known(setting?.agnus)
        default: return nil
        }
    }

    /// What "Sing this Mass" opens: the day's sung parts in the order of
    /// the Mass, or nil on a day the library has no Mass for
    static func sungMass(of proper: MissalProper, date: Date) -> ChantBrowseScope? {
        guard let setting = MassSetting.of(proper.info, date: date) else { return nil }
        let sequence = proper.sections
            .filter { $0.id?.lowercased() == "sequentia" }
            .compactMap { sung(among: propers, in: latinLines(of: $0)) }
            .first
        let parts: [String?] = [
            setting.kyrie,
            MissalOrderData.saysGloria(proper.info) ? setting.gloria : nil,
            sequence,
            MissalOrderData.saysCredo(proper.info, date: date) ? "credo_iii" : nil,
            setting.sanctus,
            setting.agnus,
        ]
        return .sungMass(setting, chantIDs: parts.compactMap(known))
    }

    // MARK: - Matching

    /// The chant whose opening words begin at one of the lines
    static func sung(among ids: [String], in lines: [String]) -> String? {
        let words = lines.map(letters)
        for start in words.indices {
            let text = words[start..<min(start + 4, words.count)].joined()
            if let id = ids.first(where: { id in openings[id].map(text.hasPrefix) ?? false }) {
                return id
            }
        }
        return nil
    }

    /// How many letters of a chant must stand in the text. The Ave Maria
    /// of 8 December has another melody and stops at "mulieribus", so
    /// Advent's is known by the words after it.
    private static func openingLength(of id: String) -> Int {
        id == "ave_maria_antiphon" ? 64 : 28
    }

    /// Each chant's opening words, folded once
    private static let openings: [String: String] = {
        var openings: [String: String] = [:]
        for id in hymns + songsToMary + greatAntiphons + propers {
            guard let chant = ChantCatalog.chant(id) else { continue }
            let words = chant.lines.map { letters($0.latin) }.joined()
            if !words.isEmpty { openings[id] = String(words.prefix(openingLength(of: id))) }
        }
        return openings
    }()

    /// A line as its letters alone, the marks and citations about them
    /// left out and "j" read as "i", as the two books differ on it
    static func letters(_ line: String) -> String {
        let said = line
            .replacingOccurrences(of: #"\*[^*\s][^*]*\*"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"^\s*(Ant\.|[℣℟VvRr]\.)\s*"#, with: "", options: .regularExpression)
        return String(SearchText.fold(said).filter { $0.isLetter && $0.isASCII })
            .replacingOccurrences(of: "j", with: "i")
    }

    private static func latinLines(of section: MissalSection) -> [String] {
        section.body.filter { $0.count > 1 }.flatMap { $0[1].components(separatedBy: "\n") }
    }

    /// The id, where the library holds it
    private static func known(_ id: String?) -> String? {
        id.flatMap { ChantCatalog.chant($0)?.id }
    }
}
