//
//  OfficeHoursTests.swift
//  Lumen Viae Tests
//
//  The Office's clock and ranks: which canonical hour each clock hour
//  falls in (one boundary table, `beginsAtClockHour`, which the ledger,
//  the hour now and `CanonicalClock` all read), how the hours wrap, what the
//  landing says of when the present hour lapses, and how the engine's Latin
//  class is read and named in the Missal's words.
//

import Foundation
import Testing
@testable import app

@MainActor
struct OfficeHoursTests {

    // MARK: - The Present Hour

    @Test func everyClockHourFallsInTheHourWhoseBoundaryPrecedesIt() {
        let expected: [CanonicalHour] = [
            .matins, .matins, .matins, .matins, .matins,   // 0–4
            .lauds, .lauds,                                // 5–6
            .prime, .prime,                                // 7–8
            .terce, .terce, .terce,                        // 9–11
            .sext, .sext,                                  // 12–13
            .nones, .nones,                                // 14–15
            .vespers, .vespers, .vespers,                  // 16–18
            .compline, .compline, .compline, .compline, .compline  // 19–23
        ]
        for clockHour in 0..<24 {
            #expect(CanonicalHour.present(atClockHour: clockHour) == expected[clockHour],
                    "clock hour \(clockHour)")
        }
    }

    @Test func eachHourIsPresentAtItsOwnBoundary() {
        for hour in CanonicalHour.allCases {
            #expect(CanonicalHour.present(atClockHour: hour.beginsAtClockHour) == hour)
        }
    }

    @Test func theBoundariesRunInTheHoursOrder() {
        let boundaries = CanonicalHour.allCases.map(\.beginsAtClockHour)
        #expect(boundaries == boundaries.sorted())
        #expect(Set(boundaries).count == boundaries.count)
        #expect(boundaries.first == 0)
    }

    // MARK: - Wrapping

    @Test func complineIsFollowedByMatinsButHasNoNext() {
        #expect(CanonicalHour.compline.following == .matins)
        #expect(CanonicalHour.compline.next == nil)
        #expect(CanonicalHour.matins.previous == nil)
    }

    @Test func followingAndNextAgreeWithinTheDay() {
        for hour in CanonicalHour.allCases where hour != .compline {
            #expect(hour.next == hour.following)
            #expect(hour.following.previous == hour)
        }
    }

    // MARK: - When an Hour Lapses

    @Test func theHourNowSaysWhenItLapsesInWords() {
        #expect(CanonicalHour.terce.lapses == "until noon")
        #expect(CanonicalHour.compline.lapses == "until midnight")
        #expect(CanonicalHour.matins.lapses == "until five")
        #expect(CanonicalHour.vespers.lapses == "until seven")
    }

    // MARK: - The Engine's Class

    @Test(arguments: [
        ("I. classis", OfficeRank.first),
        ("II. classis", .second),
        ("III. classis", .third),
        ("IV. classis", .fourth),
        ("  iii. classis ", .third),
        ("II", .second),
        ("Feria", .feria),
        ("", .feria)
    ])
    func theLatinClassIsRead(text: String, rank: OfficeRank) {
        #expect(OfficeRank(text) == rank)
    }

    @Test func noRankIsAFeria() {
        #expect(OfficeRank(nil) == .feria)
    }

    @Test func theClassIsNamedInTheMissalsWords() {
        #expect(OfficeRank.first.englishLabel == "Great Feast")
        #expect(OfficeRank.second.englishLabel == "Feast")
        #expect(OfficeRank.third.englishLabel == "Lesser Feast")
        #expect(OfficeRank.feria.englishLabel == "Weekday")
    }

    @Test func aFeriaSaysItsSeason() {
        #expect(OfficeRank.feria.plainLabel(title: "Quadragesimæ") == "Lenten Weekday")
        #expect(OfficeRank.feria.plainLabel(title: "Hebdomadæ I Adventus") == "Advent Weekday")
    }

    @Test func greaterFeastsBurnBrighterAndAFeriaNotAtAll() {
        let ranks: [OfficeRank] = [.first, .second, .third, .fourth, .feria]
        let opacities = ranks.map(\.markOpacity)
        #expect(opacities == opacities.sorted(by: >))
        #expect(OfficeRank.feria.markOpacity == 0)
    }
    // MARK: - The Hours' Paintings

    @Test func noTwoHoursSideBySideShareAPainting() {
        for hour in CanonicalHour.allCases {
            #expect(PrayerBookPainting.office(hour).asset != PrayerBookPainting.office(hour.following).asset)
        }
    }

    @Test func everyHoursPaintingIsInTheCatalog() {
        for hour in CanonicalHour.allCases {
            let painting = PrayerBookPainting.office(hour)
            #expect(painting.resolvedAsset == painting.asset)
        }
    }

    // MARK: - Section Headings

    @Test func aBilingualHeadingIsTheEnglishAlone() throws {
        let sections = OfficeReaderSection.build(from: [
            OfficeSection(
                latin: OfficeCell(title: "Psalmi", note: nil, lines: ["Psalmus 92"]),
                vernacular: OfficeCell(title: "Psalms", note: nil, lines: ["Psalm 92"])
            )
        ])
        let section = try #require(sections.first)
        #expect(section.displayName(.both) == "Psalms")
        #expect(section.displayName(.latinUnderEnglish) == "Psalms")
        #expect(section.displayName(.english) == "Psalms")
        #expect(section.displayName(.latin) == "Psalmi")
    }
}

/// A small rubric inside a line comes in `marked_lines`, in braces
@Suite struct OfficeMarkedLinesTests {
    private func cell(_ json: String) throws -> OfficeCell {
        try JSONDecoder().decode(OfficeCell.self, from: Data(json.utf8))
    }

    @Test func markedLinesAreDrawnWhereTheServerSendsThem() throws {
        let decoded = try cell("""
        {"title": null, "note": null,
         "lines": ["word and deed: strikes his breast through my fault"],
         "marked_lines": ["word and deed: {strikes his breast} through my fault"]}
        """)
        #expect(decoded.shownLines == ["word and deed: {strikes his breast} through my fault"])
    }

    @Test func plainLinesStandWhereNoneAreMarked() throws {
        let null = try cell(#"{"title": null, "note": null, "lines": ["Amen."], "marked_lines": null}"#)
        let absent = try cell(#"{"title": null, "note": null, "lines": ["Amen."]}"#)
        #expect(null.shownLines == ["Amen."])
        #expect(absent.shownLines == ["Amen."])
    }

    @Test func markedLinesThatDoNotMatchTheLinesAreSetAside() throws {
        let decoded = try cell(#"{"title": null, "note": null, "lines": ["a", "b"], "marked_lines": ["{a}"]}"#)
        #expect(decoded.shownLines == ["a", "b"])
    }

    @Test func aCachedCellKeepsItsMarks() throws {
        let original = OfficeCell(title: nil, note: nil, lines: ["x y"], markedLines: ["x {y}"])
        let again = try JSONDecoder().decode(OfficeCell.self, from: JSONEncoder().encode(original))
        #expect(again == original)
    }

    // MARK: - The Calendar's Names

    /// A day's name waits until its year's Missal names are answered for,
    /// so the breviary's Latin is never shown and then replaced
    @Test func aDayNameIsHeldUntilTheMissalNamesAreAnsweredFor() {
        #expect(OfficeCalendarSheet.holdsName(missal: nil, settled: false))
        // The English has come: shown at once
        #expect(!OfficeCalendarSheet.holdsName(missal: "Ember Friday of Advent", settled: false))
        // Asked and not had (offline): the breviary's own name stands
        #expect(!OfficeCalendarSheet.holdsName(missal: nil, settled: true))
    }
}
