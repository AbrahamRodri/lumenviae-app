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
        #expect(section.displayName(.both) == "Psalm 92")
        #expect(section.displayName(.latinUnderEnglish) == "Psalm 92")
        #expect(section.displayName(.english) == "Psalm 92")
        #expect(section.displayName(.latin) == "Psalmus 92")
    }
}

/// The parts of an hour as the reader names them (`OfficeReaderSection.build`),
/// from lines as Divinum Officium sends them
@MainActor
struct OfficeReaderSectionTests {

    private func section(_ latin: String?, _ english: String?, _ pairs: [(String, String)]) -> OfficeSection {
        OfficeSection(
            latin: OfficeCell(title: latin, note: nil, lines: pairs.map(\.0)),
            vernacular: OfficeCell(title: english, note: nil, lines: pairs.map(\.1))
        )
    }

    @Test func aPsalmIsNamedAndItsVersesStandInTheMargin() throws {
        let built = OfficeReaderSection.build(from: [
            section("Psalmi", "Psalms", [
                ("Ant. Hoc est præcéptum meum.", "Ant. This is my commandment."),
                ("Psalmus 109 [1]", "Psalm 109 [1]"),
                ("109:1 Dixit Dóminus Dómino meo.", "109:1 The Lord said to my Lord."),
                ("109:1b Donec ponam.", "109:1b Until I make."),
            ]),
            section(nil, nil, [("Psalmus 18(2-7b) [2]", "Psalm 18(2-7b) [2]"), ("18:2 Cæli.", "18:2 The heavens.")]),
        ])
        let first = try #require(built.first)
        #expect(built.map(\.railName) == ["Psalm 109", "Psalm 18(2-7b)"])
        #expect(first.latin == ["Ant. Hoc est præcéptum meum.", "Dixit Dóminus Dómino meo.", "Donec ponam."])
        #expect(first.vernacular[1] == "The Lord said to my Lord.")
        #expect(first.verses == [nil, "1", "1"])
        #expect(first.secondaryLatin == nil)
    }

    @Test func aNocturnStandsUnderItsFirstPsalmsName() throws {
        let built = OfficeReaderSection.build(from: [
            section("Psalmi cum lectionibus", "Psalms with lections", [
                ("Nocturnus I", "Nocturn I"), ("Ant. In omnem terram.", "Ant. Their sound."),
                ("Psalmus 18 [1]", "Psalm 18 [1]"), ("18:2 Cæli.", "18:2 The heavens."),
            ]),
            section(nil, nil, [("℣. Iube, Dómine.", "℣. Grant, Lord."), ("Lectio 1", "Reading 1"), ("1 Cor 4:1-5", "1 Cor 4:1-5"), ("16 In princípio.", "16 In the beginning.")]),
        ])
        #expect(built.first?.nocturn == "Nocturn I")
        #expect(built.first?.latinNocturn == "Nocturnus I")
        #expect(built.map(\.railName) == ["Psalm 18", "Reading 1"])
        #expect(built.last?.latin == ["℣. Iube, Dómine.", "*1 Cor 4:1-5*", "In princípio."])
        #expect(built.last?.verses == [nil, nil, "16"])
    }

    @Test func aBareNumberIsAVerseOnlyWhereBothSidesOpenOnIt() {
        let built = OfficeReaderSection.build(from: [
            section("Lectiones", "Readings", [
                ("Lectio 7", "Reading 7"), ("16 In illo témpore.", "16 At that time."),
                ("Homilia 39 in Evangelia", "39 on the Gospels."),
            ])
        ])
        #expect(built.first?.verses == ["16", nil])
        #expect(built.first?.vernacular == ["At that time.", "39 on the Gospels."])
    }

    @Test func theGospelCanticleKeepsTheNameItIsKnownBy() throws {
        let built = OfficeReaderSection.build(from: [
            section("Canticum: Magnificat", "Canticle: Magnificat", [
                ("Ant. Quia vidísti me.", "Ant. Because thou hast seen."),
                ("Canticum B. Mariæ Virginis", "Canticle of the Blessed Virgin"),
                ("Luc. 1:46-55", "Luke 1:46-55"),
                ("1:46 Magníficat.", "1:46 My soul."),
            ])
        ])
        let canticle = try #require(built.first)
        #expect(canticle.railName == "Magnificat")
        #expect(canticle.secondaryLatin == "Canticum")
        #expect(canticle.latin == ["Ant. Quia vidísti me.", "*Luc. 1:46-55*", "Magníficat."])
        #expect(canticle.verses == [nil, nil, "46"])
    }

    @Test func whatTheDayLeavesOutIsNotDrawn() {
        let built = OfficeReaderSection.build(from: [
            section("Incipit", "Start", [("℣. Deus in adiutórium.", "℣. O God.")]),
            section(nil, nil, [("Preces Feriales{omittitur}", "Weekday Intercessions{omit}")]),
            section("Conclusio", "Conclusion", [("℣. Dómine, exáudi.", "℣. O Lord, hear.")]),
        ])
        #expect(built.map(\.railName) == ["Opening", "Closing"])
        #expect(built.map(\.index) == [0, 1])
        #expect(built.first?.verses.isEmpty == true)
    }

    @Test func theDaySaysWhatKindOfFeastItIs() {
        let line = { (title: String, rank: String) in
            OfficeViewModel.feastLine(name: LiturgicalNames.plain(title), title: title, rank: rank)
        }
        #expect(line("St. Thomas the Apostle", "II. classis") == "St. Thomas the Apostle, a feast")
        #expect(line("Nativity of the Lord", "I. classis") == "Nativity of the Lord, a great feast")
        #expect(line("Feria II after IV Sunday of Advent", "II. classis") == "Monday of the fourth week of Advent")
        #expect(line("Vigil of the Nativity of the Lord", "I. classis") == "Vigil of the Nativity of the Lord")
    }

    @Test func eachHourSaysWhenItBegins() {
        #expect(CanonicalHour.matins.beginsLabel == "Midnight")
        #expect(CanonicalHour.sext.beginsLabel == "Noon")
        #expect(CanonicalHour.vespers.beginsLabel.contains("4") || CanonicalHour.vespers.beginsLabel.contains("16"))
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
