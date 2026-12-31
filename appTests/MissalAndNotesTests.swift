//
//  MissalAndNotesTests.swift
//  Lumen Viae Tests
//
//  The Missal's day rules — the Gloria silent in violet, black and rose,
//  the Credo on Sundays and the greater feasts, the Asperges at a sung
//  Sunday Mass — and its page built from the day's propers whatever
//  they turn out to hold; then the What's New notes, the reading goal's
//  words, and a set pinned on the shelf.
//

import Foundation
import SwiftUI
import Testing
import UIKit
@testable import app

@MainActor
struct MissalDayRulesTests {

    private func info(rank: Int? = 3, colors: [String]? = ["w"]) throws -> MissalInfo {
        var json: [String: Any] = ["title": "A Day"]
        if let rank { json["rank"] = rank }
        if let colors { json["colors"] = colors }
        let data = try JSONSerialization.data(withJSONObject: json)
        return try JSONDecoder().decode(MissalInfo.self, from: data)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    // 4 October 2026 is a Sunday, the 5th a Monday
    private var sunday: Date { date(2026, 10, 4) }
    private var monday: Date { date(2026, 10, 5) }

    @Test func theGloriaFallsAwayWithThePenitentialColours() throws {
        #expect(MissalOrderData.saysGloria(try info(colors: ["w"])))
        #expect(MissalOrderData.saysGloria(try info(colors: ["r"])))
        #expect(!MissalOrderData.saysGloria(try info(colors: ["v"])))
        #expect(!MissalOrderData.saysGloria(try info(colors: ["b"])))
        #expect(!MissalOrderData.saysGloria(try info(colors: ["p"])), "rose stands in for violet")
    }

    @Test func withNothingKnownTheGloriaIsSaid() throws {
        #expect(MissalOrderData.saysGloria(nil))
        #expect(MissalOrderData.saysGloria(try info(colors: nil)))
    }

    @Test func theCredoBelongsToSundaysAndTheGreaterFeasts() throws {
        #expect(MissalOrderData.saysCredo(try info(rank: 4), date: sunday))
        #expect(MissalOrderData.saysCredo(try info(rank: 1), date: monday))
        #expect(MissalOrderData.saysCredo(try info(rank: 2), date: monday))
        #expect(!MissalOrderData.saysCredo(try info(rank: 3), date: monday))
        #expect(!MissalOrderData.saysCredo(nil, date: monday))
    }

    @Test func theAspergesOpensOnlyASungSundayMass() {
        #expect(MissalOrderData.saysAsperges(date: sunday, highMass: true))
        #expect(!MissalOrderData.saysAsperges(date: sunday, highMass: false))
        #expect(!MissalOrderData.saysAsperges(date: monday, highMass: true))
    }

    @Test func thePropersAreKeptInTheOrderServed() throws {
        let propers = [
            MissalSection(id: "Introitus", label: "Introit", body: [["Gaudeamus", "Let us rejoice"]]),
            MissalSection(id: "Oratio", label: "Collect", body: [["Deus", "O God"]]),
            MissalSection(id: "Strange Rite", label: "Something New", body: [["x", "y"]]),
            MissalSection(id: "Evangelium", label: "Gospel", body: [["In illo", "At that time"]])
        ]
        for scope in MissalScope.allCases {
            let sections = MissalOrderData.readerSections(
                propers: propers, ordo: [], scope: scope,
                info: try info(), date: sunday, highMass: true
            )
            // With no Ordo on hand the page is the day's texts alone
            #expect(sections.map(\.id) == ["proper-0", "proper-1", "proper-2", "proper-3"])
            #expect(sections.map(\.section.body) == propers.map(\.body))
            #expect(sections[0].latinName == "Introitus")
            #expect(sections[2].englishName == "Something New", "an unknown section keeps the API's own name")
        }
    }

    @Test func noPropersAndNoOrdoIsAnEmptyPage() throws {
        let sections = MissalOrderData.readerSections(
            propers: [], ordo: [], scope: .full, info: nil, date: monday, highMass: false
        )
        #expect(sections.isEmpty)
    }
}

@MainActor
struct WhatsNewNotesTests {

    @Test func aVersionWithNoNotesShowsNothing() {
        #expect(WhatsNewRelease.release(for: "4.2")?.items.count == 2)
        #expect(WhatsNewRelease.release(for: "0.1") == nil)
        #expect(WhatsNewRelease.release(for: "4.0.1") == nil, "a point release has no notes of its own")
    }

    @Test func theFourOhNotesNameWhatItAdded() throws {
        let release = try #require(WhatsNewRelease.release(for: "4.0"))
        #expect(release.items.map(\.title) == [
            "Prayers", "The Chant Library", "The Audio Rosary"
        ])
    }

    @Test func noCardOpensAnArchivedPage() {
        #expect(WhatsNewRelease.shown.flatMap(\.items).allSatisfy { !$0.isArchived })
    }

    /// The notes are kept short: three things at most, each a few words
    /// (Abraham, 24 Dec 2026: "plain and super wordy")
    @Test func theNotesStayShort() {
        for release in WhatsNewRelease.all {
            #expect((1...WhatsNewRelease.mostItems).contains(release.items.count), "\(release.version)")
            for item in release.items {
                #expect(item.title.count <= 28, "\(item.title)")
                #expect(item.detail.count <= WhatsNewRelease.longestDetail, "\(item.detail)")
            }
        }
    }

    @Test func everyCardIsADoorWithItsWords() {
        for release in WhatsNewRelease.all {
            let titles = release.items.map(\.title)
            #expect(Set(titles).count == titles.count, "\(release.version) names a thing twice")
            let doors = Set(release.items.map(\.door))
            #expect(doors.count == release.items.count, "\(release.version) opens one place twice")
            for item in release.items {
                #expect(!item.detail.isEmpty)
                // No counts, no durations, no marketing gloss
                #expect(!item.detail.lowercased().contains("minute"), "\(item.title)")
                #expect(!item.detail.contains("!"), "\(item.title)")
            }
        }
    }

    @Test func aCardOpensItsTabOrItsPage() {
        let router = AppRouter()
        router.open(.page(.intentions))
        #expect(!router.path.isEmpty)
        router.open(.tab(.routine))
        #expect(router.selectedTab == .routine)
        #expect(router.path.isEmpty)
    }

    @Test func aTipIsOwedOnce() throws {
        let name = "OneTimeTipTests"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(OneTimeTip.copyParagraph.isOwed(in: defaults))
        OneTimeTip.copyParagraph.markSeen(in: defaults)
        #expect(!OneTimeTip.copyParagraph.isOwed(in: defaults))
    }

    @Test func eachVersionHasOneSetOfNotes() {
        let versions = WhatsNewRelease.all.map(\.version)
        #expect(Set(versions).count == versions.count)
    }
}

@MainActor
struct ReadingGoalTests {

    @Test func theMinutesOfEachGoal() {
        #expect(ReadingGoal.fewMinutes.minutes == 5)
        #expect(ReadingGoal.quarterHour.minutes == 15)
        #expect(ReadingGoal.halfHour.minutes == 30)
        #expect(ReadingGoal.chapterADay.minutes == nil)
    }

    @Test func aGoalIsReadBackByItsKeyOrItsOldWords() {
        for goal in ReadingGoal.allCases {
            #expect(ReadingGoal.stored(goal.rawValue) == goal)
            // A goal stored by its sentence before keys were stable
            #expect(ReadingGoal.stored(goal.title) == goal)
        }
        #expect(ReadingGoal.stored("an hour of reading") == nil)
    }

    @Test func aGoalNeverCountsAgainstTheReader() {
        for goal in ReadingGoal.allCases {
            let words = (goal.title + goal.readingPhrase).lowercased()
            #expect(!words.contains("streak") && !words.contains("missed"))
        }
    }
}

@MainActor
struct PinnedSetsTests {

    @Test func aSetIsPinnedAndLetGo() {
        let favorites = FavoritesService(previewFavorites: [3])
        #expect(favorites.isFavorite(3))
        #expect(!favorites.isFavorite(7))
        favorites.toggle(7)
        #expect(favorites.isFavorite(7))
        favorites.toggle(3)
        #expect(!favorites.isFavorite(3))
        #expect(favorites.ids == [7])
    }

    @Test func aPreviewNeverWritesToTheReadersPins() {
        let key = "userSettings.favoriteMeditationSets"
        let before = UserDefaults.standard.array(forKey: key) as? [Int]
        let favorites = FavoritesService(previewFavorites: [])
        favorites.toggle(987_654)
        #expect(UserDefaults.standard.array(forKey: key) as? [Int] == before)
    }
}

/// The dialogue's speaker marks: only the Latin's "S." (sacerdos) and
/// "M." (ministri) are rewritten. The English already says "P." and "S."
/// for priest and people, as on Palm Sunday 2026, where the people's
/// "S. And with thy spirit." must stay the people's.
struct MissalSpeakerMarkTests {

    @Test func theEnglishKeepsItsOwnMarks() {
        #expect(missalSpeakerMarked("S. And with thy spirit.", latin: false) == "S. And with thy spirit.")
        #expect(missalSpeakerMarked("P. The Lord be with you.", latin: false) == "P. The Lord be with you.")
        #expect(missalLines(of: "P. The Lord be with you.\nS. And with thy spirit.", latin: false)
            == ["P. The Lord be with you.", "S. And with thy spirit."])
    }

    @Test func theLatinIsStillRewritten() {
        #expect(missalSpeakerMarked("S. Dóminus vobíscum.", latin: true) == "P. Dóminus vobíscum.")
        #expect(missalSpeakerMarked("M. Et cum spíritu tuo.", latin: true) == "S. Et cum spíritu tuo.")
        // A saint named at the head of a line is not a speaker
        #expect(missalSpeakerMarked("S. Joánnis Baptístæ", latin: true) == "S. Joánnis Baptístæ")
    }

    @Test func anAntiphonSaysTheWordInEitherLanguage() {
        #expect(missalSpeakerMarked("Ant. Hosánna fílio David.", latin: true) == "Antiphon: Hosánna fílio David.")
        #expect(missalSpeakerMarked("Ant. Hosanna to the Son of David.", latin: false) == "Antiphon: Hosanna to the Son of David.")
    }
}

// MARK: - The Section Under the Header

/// Missale Meum's misprint at the foot of the altar is mended as a
/// section is read, whether it comes from the network or the kept copy.
@MainActor
struct MissalErrataTests {

    @Test func theMisprintInPsalm42IsMendedAsASectionIsDecoded() throws {
        let json = #"{"id":"","label":"Prayers at the foot of the altar","body":[["P. Why go I sorrowful whilst the enemy afflictech me?","P. Quare tristis incedo, dum affligit me inimicus?"]]}"#
        let section = try JSONDecoder().decode(MissalSection.self, from: Data(json.utf8))
        #expect(section.body[0][0] == "P. Why go I sorrowful whilst the enemy afflicteth me?")
        #expect(section.body[0][1] == "P. Quare tristis incedo, dum affligit me inimicus?", "the Latin is untouched")
    }

    @Test func aTextAlreadyRightPassesThroughUntouched() {
        let right = "whilst the enemy afflicteth me"
        #expect(MissalErrata.mended(right) == right)
        #expect(MissalErrata.mended("He afflicteth no one") == "He afflicteth no one")
    }
}

/// Which section a reader lights on its rail, from the sections' tops
/// and the line under the header (`ReaderSectionSpy`).
@MainActor
struct ReaderSectionSpyTests {

    private let tops: [Int: CGFloat] = [0: 0, 1: 400, 2: 900]

    @Test func theLastSectionPastTheLineIsLit() {
        #expect(ReaderSectionSpy.active(tops: tops, line: 33, current: 0) == 0)
        #expect(ReaderSectionSpy.active(tops: tops, line: 401, current: 0) == 1)
        #expect(ReaderSectionSpy.active(tops: tops, line: 2000, current: 1) == 2)
    }

    @Test func aSectionIsHeldUntilItsTopIsClearlyBelowTheLineAgain() {
        // Its top has dropped just under the line: a page at rest on the
        // boundary, or rubber-banding there, must not flicker
        #expect(ReaderSectionSpy.active(tops: tops, line: 399, current: 1) == 1)
        #expect(ReaderSectionSpy.active(tops: tops, line: 400 - ReaderSectionSpy.slack + 1, current: 1) == 1)
        // And once it is clear, the section above is lit
        #expect(ReaderSectionSpy.active(tops: tops, line: 400 - ReaderSectionSpy.slack, current: 1) == 0)
    }

    @Test func aLongWayBackIsNotHeld() {
        #expect(ReaderSectionSpy.active(tops: tops, line: 50, current: 2) == 0)
    }

    @Test func nothingMeasuredLightsTheFirst() {
        #expect(ReaderSectionSpy.active(tops: [:], line: 500, current: 3) == 0)
    }

    @Test func aChosenSectionStaysLitUntilThePageIsMoved() {
        // A short last section never rises to the line: the jump's own
        // choice stands while the page rests where the jump left it
        let start = Date(timeIntervalSinceReferenceDate: 0)
        var landing = ReaderLanding(index: 8, pastTop: 7500, at: start)
        // The travel's tail: the page is still easing into place
        let easing = landing.holds(pastTop: 7590, at: start.addingTimeInterval(0.2))
        let arriving = landing.holds(pastTop: 7600, at: start.addingTimeInterval(0.5))
        #expect(easing && arriving)
        let later = start.addingTimeInterval(ReaderLanding.settle + 1)
        let resting = landing.holds(pastTop: 7600, at: later)
        #expect(resting)
        let banded = landing.holds(pastTop: 7600 - ReaderSectionSpy.slack, at: later)
        #expect(banded, "a rubber band")
        let moved = landing.holds(pastTop: 7500, at: later)
        #expect(!moved, "the reader moved the page")
    }
}
