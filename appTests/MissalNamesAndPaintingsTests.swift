//
//  MissalNamesAndPaintingsTests.swift
//  appTests
//
//  The Mass's day names in plain English, the painting each day opens on,
//  and what is said once instead of on every line: a posture, a speaker's
//  mark, the day a second prayer is for.
//

import Foundation
import Testing
import UIKit
@testable import app

@MainActor
struct LiturgicalNamesTests {

    @Test(arguments: [
        ("Feria II after IV Sunday of Advent", "Monday of the fourth week of Advent"),
        ("XIII Sunday after Pentecost", "Thirteenth Sunday after Pentecost"),
        ("St. Thomas the Apostle", "St. Thomas the Apostle"),
        ("Feria", "Weekday"),
        ("III Mass of the B. V. M. – Salve, Sancta Parens", "Mass of the Blessed Virgin Mary"),
    ])
    func aDayIsNamedInPlainEnglish(raw: String, plain: String) {
        #expect(LiturgicalNames.plain(raw) == plain)
    }
}

@MainActor
struct MissalPaintingsTests {

    @Test func everyPaintingIsInTheCatalog() {
        for asset in MissalPaintings.assets {
            #expect(UIImage(named: asset) != nil, "\(asset) is not in the catalog")
        }
    }

    @Test func aFeastOpensOnItsOwnAndAWeekdayOnTheSeasons() throws {
        let day = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 22)))
        #expect(MissalPaintings.painting(for: "Feria III after IV Sunday of Advent", on: day).asset == "advent_isaiah")
        #expect(MissalPaintings.painting(for: "St. Thomas the Apostle", on: day).asset == "easter_saint_thomas")
    }

    @Test func eachMassOfAllSoulsKeepsItsPainting() throws {
        let day = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 2)))
        for title in ["Commemoration of All Souls", "Commemoration of All Souls – Second Mass", "Commemoration of All Souls – Third Mass"] {
            #expect(MissalPaintings.painting(for: title, on: day).asset == "devotion_holy_souls")
        }
    }
}

@MainActor
struct MissalSaidOnceTests {

    private func section(_ id: String, _ posture: MissalPosture?) -> MissalReaderSection {
        MissalReaderSection(id: id, latinName: id, englishName: id, isProper: true, posture: posture,
                            section: MissalSection(id: id, label: id, body: []))
    }

    @Test func aPostureIsSaidOnlyWhereItChanges() {
        let sections = [section("a", .stand), section("b", .stand), section("c", nil), section("d", .sit), section("e", .stand)]
        #expect(sections.postureChanges == [.stand, nil, nil, .sit, .stand])
    }

    /// The Order of Mass's English keeps the Latin's letters, so the two
    /// said "P." and "S." of the same priest
    @Test func theOrdinarysEnglishMarksItsSpeakersAsItsLatinDoes() {
        #expect(missalEnglish("S. I will go in.\nM. To God.", beside: "S. Introíbo.\nM. Ad Deum.")
            == ["P. I will go in.", "S. To God."])
        // The propers' English already says P. and S.
        #expect(missalEnglish("P. The Lord be with you.\nS. And with thy spirit.", beside: "S. Dóminus vobíscum.\nM. Et cum.")
            == ["P. The Lord be with you.", "S. And with thy spirit."])
    }

    /// The words round a day's own text are prayed at every Mass
    @Test func theAnswerAfterTheEpistleIsKept() {
        let epistle = ["– Epistle in today Mass –\n\n℟. Thanks be to God.", "– Epistle in today Mass –\n\n℟. Deo gratias."]
        let parts = MissalText.parts(of: epistle)
        #expect(parts.count == 2)
        #expect(MissalText.direction(in: parts[0]) == "The day's Epistle")
        #expect(parts[1] == ["℟. Thanks be to God.", "℟. Deo gratias."])

        let collect = ["Let us pray.\n\n– Collect in today Mass –\n\n℟. Amen.", "Oremus.\n\n– Collect in today Mass –\n\n℟. Amen."]
        #expect(MissalText.parts(of: collect).count == 3)
        #expect(MissalText.parts(of: ["Amen.", "Amen."]) == [["Amen.", "Amen."]])
    }

    @Test func theTranslationKeepsNoGapWhereACrossStood() {
        #expect(MissalText.unmarked("Through Him ✠ , and with Him ✠ , and in Him") == "Through Him, and with Him, and in Him")
    }

    @Test func onlyACitationIsSetOnceForBothSides() {
        #expect(missalSharedReference("*Ps 138:17*", "*Ps 138:17*", primaryIsLatin: true) == "Ps 138:17")
        #expect(missalSharedReference("*Deinde Sacerdos absolute dicit:*", "*Prayer over the people*", primaryIsLatin: true) == nil)
    }

    @Test func aPrefacesNameIsACaptionInBothLanguages() {
        #expect(missalPairedReference("*de Apostolis*", "*of Apostles*", primaryIsLatin: true) == "de Apostolis\nof Apostles")
        #expect(missalPairedReference("*Eph 2:19-20*", "*Eph 2:19-20*", primaryIsLatin: true) == "Eph 2:19-20")
        #expect(missalPairedReference("*de Apostolis*", "It is truly meet", primaryIsLatin: true) == nil)
        #expect(missalSharedReference(
            "*Commemoratio S. Marci Evangelistæ*", "*Commemoration St. Mark*", primaryIsLatin: true
        ) == "Commemoration St. Mark")
    }
}
