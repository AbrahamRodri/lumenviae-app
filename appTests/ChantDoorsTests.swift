//
//  ChantDoorsTests.swift
//  appTests
//
//  The doors from the Mass and the Hours to the Chant Library, on the
//  texts the two books send.
//

import Foundation
import Testing

@testable import app

@MainActor
struct ChantDoorsTests {

    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(Calendar.current.date(from: DateComponents(year: year, month: month, day: day)))
    }

    private func info(_ title: String, _ rank: Int?, _ colors: [String]) -> MissalInfo {
        MissalInfo(id: nil, title: title, description: nil, date: nil, rank: rank, colors: colors,
                   tempora: nil, tags: nil, commemorations: nil)
    }

    /// The chant of one part of an hour, as the engine sends it
    private func hour(_ title: String, _ lines: [String]) -> String? {
        OfficeReaderSection.build(from: [
            OfficeSection(latin: OfficeCell(title: title, note: nil, lines: lines), vernacular: nil)
        ]).first?.chantID
    }

    private func mass(id: String?, label: String, _ latin: String, setting: MassSetting? = nil, on date: Date = .now) -> String? {
        ChantDoors.chant(
            for: MissalReaderSection(
                id: "part", latinName: label, englishName: label, isProper: id != nil, posture: nil,
                section: MissalSection(id: id, label: label, body: [["", latin]])
            ),
            setting: setting, date: date
        )
    }

    // MARK: - The Hours

    @Test func aHymnIsKnownByItsWordsAfterTheReading() {
        #expect(hour("Capitulum Hymnus Versus", [
            "Gen 49:10", "Non auferétur sceptrum de Iuda.", "℟. Deo grátias.", "Hymnus",
            "Creátor alme síderum,", "Ætérna lux credéntium,",
        ]) == "creator_alme")
        // The breviary prints "Iesu" where the chant has "Jesu"
        #expect(hour("Capitulum Hymnus Versus", [
            "Hymnus", "Iesu, Redémptor ómnium,", "Quem lucis ante oríginem",
        ]) == "jesu_redemptor")
    }

    @Test func aHymnTheLibraryDoesNotSingHasNoDoor() {
        #expect(hour("Hymnus", ["Te lucis ante términum,", "Rerum Creátor, póscimus,", "Ut pro tua cleméntia"]) == nil)
    }

    @Test func theMagnificatHasItsOwnChantAndTheGreatAntiphonsTheirs() {
        #expect(hour("Canticum: Magnificat", [
            "Ant. Hódie * Christus natus est.", "Canticum B. Mariæ Virginis", "1:46 Magníficat ✠ * ánima mea Dóminum.",
        ]) == "magnificat")
        #expect(hour("Canticum: Magnificat", [
            "Ant. O Rex géntium, * et desiderátus eárum, lapísque anguláris, qui facis útraque unum.",
            "Canticum B. Mariæ Virginis",
        ]) == "o_rex_magnificat")
    }

    @Test func theSongToMaryIsTheSeasonsSimpleMelody() {
        #expect(hour("Antiphona finalis B.M.V.", [
            "Alma Redemptóris Mater, quæ pérvia cæli porta manes,", "et stella maris, succúrre cadénti,",
        ]) == "alma_redemptoris_simple")
    }

    // MARK: - The Mass

    @Test(arguments: [
        ("Holy Thursday", 1, "w", false),
        ("Vigil of the Ascension", 2, "w", false),
        ("St. Anne, Mother of the Blessed Virgin", 2, "w", false),
        ("Commemoration of All Souls", 1, "b", false),
        ("Ember Wednesday of September", 2, "v", false),
        ("Feria in the Octave of Christmas", 2, "w", true),
        ("Tuesday after Pentecost", 1, "r", true),
        ("St. Matthew", 2, "r", true),
    ])
    func theCreedIsSaidOnlyOnItsDays(title: String, rank: Int, color: String, says: Bool) throws {
        #expect(try MissalOrderData.saysCredo(info(title, rank, [color]), date: day(2027, 9, 22)) == says)
    }

    @Test func aSequenceIsKnownByItsWords() {
        #expect(mass(id: "Sequentia", label: "Sequence", "Víctimæ pascháli laudes ímmolent Christiáni.\nAgnus rédemit oves") == "victimae_paschali")
        #expect(mass(id: "Sequentia", label: "Sequence", "Dies iræ, dies illa\nSolvet sæclum in favílla:") == "dies_irae")
        // Pentecost's Alleluia opens on the sequence's first words
        #expect(mass(id: "Graduale", label: "Gradual", "Allelúja. Veni, Sancte Spíritus, reple tuórum corda fidélium") == nil)
    }

    @Test func theOffertoryAveMariaIsNotTheAntiphon() {
        #expect(mass(id: "Offertorium", label: "Offertory", "*Luc 1:28*\nAve, María, gratia plena; Dóminus tecum: benedícta tu in muliéribus, et benedíctus fructus ventris tui.") == nil)
    }

    /// Through the page's own builder, so a renamed part cannot lose its door
    @Test func aSundaysPageHasADoorToEachUnchangingPart() throws {
        let ordo = ["Asperges", "Kyrie", "Gloria", "Credo", "Agnus Dei"].map {
            MissalSection(id: nil, label: $0, body: [["English", "Latin"]])
        } + [MissalSection(id: nil, label: "Preface", body: [["a", "a"], ["b", "b"], ["c", "c"]])]
        let sunday = try day(2027, 1, 17)
        let info = info("II Sunday after Epiphany", 2, ["g"])
        let doors = MissalOrderData.readerSections(
            propers: [], ordo: ordo, scope: .full, info: info, date: sunday, highMass: true
        ).compactMap { ChantDoors.chant(for: $0, setting: MassSetting.of(info, date: sunday), date: sunday) }
        #expect(doors == ["asperges_me", "kyrie_orbis_factor", "gloria_orbis_factor", "credo_iii", "sanctus_orbis_factor", "agnus_orbis_factor"])
    }

    @Test func theUnchangingPartsTakeTheDaysSetting() throws {
        #expect(mass(id: nil, label: "kyrie", "", setting: .orbisFactor) == "kyrie_orbis_factor")
        #expect(mass(id: nil, label: "agnus dei", "", setting: .angels) == "agnus_de_angelis")
        #expect(mass(id: nil, label: "kyrie", "") == nil)
        #expect(mass(id: nil, label: "canon", "", setting: .angels) == nil)
        #expect(try mass(id: nil, label: "asperges", "", on: day(2027, 4, 11)) == "vidi_aquam")
        #expect(try mass(id: nil, label: "asperges", "", on: day(2027, 7, 11)) == "asperges_me")
    }

    @Test func aDayIsSungInTheSettingItIsFor() throws {
        #expect(try MassSetting.of(info("The Nativity of Our Lord", 1, ["w"]), date: day(2026, 12, 25)) == .angels)
        #expect(try MassSetting.of(info("II Sunday after Epiphany", 2, ["g"]), date: day(2027, 1, 17)) == .orbisFactor)
        #expect(try MassSetting.of(info("Low Sunday", 1, ["w"]), date: day(2027, 4, 4)) == .angels)
    }

    @Test func theLibraryHasNoMassForAdventAWeekdayOrTheDead() throws {
        #expect(try MassSetting.of(info("I Sunday of Advent", 1, ["v"]), date: day(2027, 11, 28)) == nil)
        #expect(try MassSetting.of(info("III Sunday of Advent", 1, ["p", "v"]), date: day(2026, 12, 13)) == nil)
        #expect(try MassSetting.of(info("Commemoration of All Souls", 1, ["b"]), date: day(2027, 11, 2)) == nil)
        #expect(try MassSetting.of(info("Feria", 4, ["g"]), date: day(2027, 7, 16)) == nil)
    }

    @Test func aFeastsMassIsSungInTheOrderOfTheMass() throws {
        let easter = MissalProper(info: info("Easter Sunday", 1, ["w"]), sections: [
            MissalSection(id: "Sequentia", label: "Sequence", body: [["", "Víctimæ pascháli laudes ímmolent Christiáni."]])
        ])
        #expect(try ChantDoors.sungMass(of: easter, date: day(2027, 3, 28)) == .sungMass(.angels, chantIDs: [
            "kyrie_de_angelis", "gloria_de_angelis", "victimae_paschali", "credo_iii", "sanctus_de_angelis", "agnus_de_angelis",
        ]))

        // Pentecost's octave is named as weekdays, and is sung as a feast
        let monday = MissalProper(info: info("Monday after Pentecost", 1, ["r"]), sections: [])
        #expect(try ChantDoors.sungMass(of: monday, date: day(2027, 5, 17))?.chants?.count == 5)

        // A third-class feast says no Creed
        let lesser = MissalProper(info: info("Seven Holy Brothers", 3, ["r"]), sections: [])
        #expect(try ChantDoors.sungMass(of: lesser, date: day(2027, 7, 10))?.chants?.count == 4)
    }

    @Test func aSungMassOpensAsAShelfInItsOrder() throws {
        let sunday = MissalProper(info: info("II Sunday after Epiphany", 2, ["g"]), sections: [])
        let shelf = try #require(ChantDoors.sungMass(of: sunday, date: day(2027, 1, 17)))
        #expect(shelf.title == "Mass XI, Orbis factor")
        #expect(shelf.note == "For the Sundays through the year")
        #expect(shelf.chants?.first?.id == "kyrie_orbis_factor")
        #expect(shelf.numbersItsChants)
    }

    @Test func anHourIsOnePageForItsDay() {
        let landing = OfficeViewModel()
        #expect(OfficeHourDoor(hour: .lauds, viewModel: landing) == OfficeHourDoor(hour: .lauds, viewModel: landing))
        #expect(OfficeHourDoor(hour: .lauds, viewModel: landing) != OfficeHourDoor(hour: .vespers, viewModel: landing))
        #expect(OfficeHourDoor(hour: .lauds, viewModel: landing) != OfficeHourDoor(hour: .lauds, viewModel: OfficeViewModel()))
    }
}
