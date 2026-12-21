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
        #expect(MissalPaintings.painting(for: "St. Thomas the Apostle", on: day).asset != "advent_isaiah")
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
}
