//
//  RoutineTests.swift
//  Lumen Viae Tests
//
//  The routine's rules: which time of day stands open at an hour, what
//  the clock makes of it, and the day once every time is prayed.
//

import Foundation
import Testing
@testable import app

@MainActor
struct RoutineTests {

    private func day(at hour: Int, minute: Int = 0, prayed: Set<String> = []) -> RoutineDay {
        RoutineDay(routine: .starter, minutes: hour * 60 + minute) { prayed.contains($0.id) }
    }

    @Test func theStarterRoutineKeepsTheDaysOwnPrayersAtTheirHours() {
        #expect(Routine.starter.ordered.map(\.id) == ["morning", "noon", "evening", "night"])
        #expect(Routine.starter.times.allSatisfy { !PrayerShortcut.decode($0.items).isEmpty })
    }

    @Test func theTimeWhoseHourHasComeStandsOpen() {
        let evening = day(at: 19, minute: 2, prayed: ["morning", "noon"])
        #expect(evening.openID == "evening")
        #expect(evening.moment == .now)
    }

    @Test func beforeTheFirstTimeTheFirstIsNext() {
        let early = day(at: 5)
        #expect(early.openID == "morning")
        #expect(early.moment == .next)
    }

    @Test func aTimePrayedGivesWayToTheNextOneAhead() {
        let afternoon = day(at: 15, minute: 15, prayed: ["morning", "noon"])
        #expect(afternoon.openID == "evening")
        #expect(afternoon.moment == .next)
    }

    @Test func aTimeGoneByUnprayedIsNotBroughtBack() {
        // Noon was prayed, the morning was not: evening is next, and
        // nothing is said of the morning
        let afternoon = day(at: 15, prayed: ["noon"])
        #expect(afternoon.openID == "evening")
        #expect(!afternoon.prayed.contains("morning"))
    }

    @Test func theDayPrayedHasNoTimeOpen() {
        let night = day(at: 22, prayed: ["morning", "noon", "evening", "night"])
        #expect(night.openID == nil)
        #expect(night.isPrayed)
    }

    @Test func theLastTimeUnprayedStaysOpenIntoTheNight() {
        let late = day(at: 23, minute: 30, prayed: ["morning", "noon", "evening"])
        #expect(late.openID == "night")
        #expect(late.moment == .now)
    }

    @Test func timesAreReadInTheClocksOrder() {
        var routine = Routine.starter
        routine.times.reverse()
        #expect(routine.ordered.map(\.id) == ["morning", "noon", "evening", "night"])
    }

    @Test func theClockCountsMinutesFromMidnight() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 19, minute: 2))!
        #expect(RoutineClock.minutes(of: date, calendar: calendar) == 19 * 60 + 2)
    }

    @Test func aRoutineIsKeptAndReadBack() throws {
        let name = "routine-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        let store = RoutineStore(defaults: defaults)
        #expect(store.routine == .starter)
        store.routine.times[0].minutes = 7 * 60

        #expect(RoutineStore(defaults: defaults).routine.times[0].minutes == 7 * 60)
    }

    // MARK: - The prayer day after midnight

    /// Christmas, half past midnight: still Christmas Eve's prayer day
    private func halfPastMidnight(_ calendar: Calendar = .current) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 0, minute: 30))!
    }

    @Test func pastMidnightTheEveningIsNotOver() {
        #expect(RoutineClock.prayerMinutes(of: halfPastMidnight()) == 24 * 60 + 30)
        let four = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 4))!
        #expect(RoutineClock.prayerMinutes(of: four) == 4 * 60)
    }

    @Test func anUnprayedNightStaysOpenPastMidnight() {
        let minutes = RoutineClock.prayerMinutes(of: halfPastMidnight())
        let late = RoutineDay(routine: .starter, minutes: minutes) { ["morning", "noon", "evening"].contains($0.id) }
        #expect(late.openID == "night")
        #expect(late.moment == .now)
    }

    @Test func pastMidnightTheDayPrayedWaitsForTheComingMorning() {
        let minutes = RoutineClock.prayerMinutes(of: halfPastMidnight())
        let done = RoutineDay(routine: .starter, minutes: minutes) { _ in true }
        #expect(done.isPrayed)
        // Tomorrow is the morning coming, Christmas, not the day after it
        let christmas = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 25))!
        #expect(RoutineClock.tomorrow(after: halfPastMidnight()) == christmas)
        let eveningBefore = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 22))!
        #expect(RoutineClock.tomorrow(after: eveningBefore) == christmas)
    }

    // MARK: - Which Rosary was prayed

    @Test func theChapletIsNotARosaryNorARosaryTheChaplet() {
        let chaplet = [MysteryCategory.sevenSorrows.rawValue]
        let joyful = [MysteryCategory.joyful.rawValue]

        #expect(RoutineFacts.rosaryIsPrayed(.sevenSorrows, among: chaplet))
        #expect(!RoutineFacts.rosaryIsPrayed(.todaysRosary, among: chaplet))
        #expect(!RoutineFacts.rosaryIsPrayed(.scripturalRosary, among: chaplet))

        #expect(RoutineFacts.rosaryIsPrayed(.todaysRosary, among: joyful))
        #expect(RoutineFacts.rosaryIsPrayed(.rosaryAloud, among: joyful))
        #expect(!RoutineFacts.rosaryIsPrayed(.sevenSorrows, among: joyful))

        #expect(!RoutineFacts.rosaryIsPrayed(.todaysRosary, among: []))
        #expect(RoutineFacts.rosaryIsPrayed(.todaysRosary, among: chaplet + joyful))
    }

    // MARK: - Keeping

    @Test func aKindThisBuildDoesNotKnowIsKeptAsTheReadersOwn() throws {
        let blob = """
        {"times":[
          {"id":"vespers","kind":"vespers","name":"Vespers","minutes":1080,"items":["office"]},
          {"id":"night","kind":"night","minutes":1290,"items":["night_prayers"]}
        ]}
        """
        let routine = try JSONDecoder().decode(Routine.self, from: Data(blob.utf8))
        #expect(routine.times.map(\.kind) == [.own, .night])
        #expect(routine.times[0].title == "Vespers")
    }

    // MARK: - Two times at one hour

    private var twoAtNoon: Routine {
        Routine(times: [
            RoutineTime(id: "b", kind: .own, name: "B", minutes: 720, items: ["angelus"]),
            RoutineTime(id: "a", kind: .own, name: "A", minutes: 720, items: ["office"]),
            RoutineTime(id: "early", kind: .morning, name: nil, minutes: 360, items: ["morning_prayers"]),
        ])
    }

    @Test func twoTimesAtOneHourKeepTheOrderTheyWereKeptIn() {
        #expect(twoAtNoon.ordered.map(\.id) == ["early", "b", "a"])
    }

    @Test func ofTwoTimesAtOneHourTheFirstUnprayedStandsOpen() {
        let first = RoutineDay(routine: twoAtNoon, minutes: 730) { _ in false }
        #expect(first.openID == "b")
        #expect(first.moment == .now)

        let second = RoutineDay(routine: twoAtNoon, minutes: 730) { $0.id == "b" }
        #expect(second.openID == "a")
        #expect(second.moment == .now)
    }

    // MARK: - What the app knows was prayed

    private func stores(_ name: String) throws -> (PrayerBookStore, PrayerResumeService, () -> Void) {
        let suite = "RoutineTests.\(name).\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        return (PrayerBookStore(defaults: defaults), PrayerResumeService(defaults: defaults), {
            defaults.removePersistentDomain(forName: suite)
        })
    }

    /// Christmas Eve, a quarter past noon
    private var noonOnChristmasEve: Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 12, minute: 15))!
    }

    @Test func theAngelusOfferedMarksNoonPrayed() throws {
        let (book, resume, clean) = try stores("angelus")
        defer { clean() }
        let facts = RoutineFacts(now: noonOnChristmasEve, book: book, resume: resume)
        let noon = try #require(Routine.starter.times.first { $0.id == "noon" })

        #expect(facts.day(of: .starter).openID == "noon")
        #expect(facts.prayers(of: noon, in: .starter).first?.isPrayed == false)

        book.markOffered(try #require(PrayerShortcut.angelus.prayerOrderID), on: noonOnChristmasEve)
        #expect(facts.prayers(of: noon, in: .starter).first?.isPrayed == true)
        #expect(facts.day(of: .starter).prayed.contains("noon"))
        #expect(facts.day(of: .starter).openID == "evening")
    }

    @Test func theMassIsNeverMarkedSoBeginOpensWhatIsNotKnownPrayed() throws {
        let (book, resume, clean) = try stores("mass")
        defer { clean() }
        let facts = RoutineFacts(now: noonOnChristmasEve, book: book, resume: resume)
        let morning = try #require(Routine.starter.times.first { $0.id == "morning" })

        book.markOffered(try #require(PrayerShortcut.morningPrayers.prayerOrderID), on: noonOnChristmasEve)
        let prayers = facts.prayers(of: morning, in: .starter)
        #expect(prayers.map(\.act) == [.morningPrayers, .mass])
        #expect(prayers.last?.isPrayed == nil)
        #expect(facts.next(in: morning, of: .starter)?.act == .mass)
        #expect(facts.day(of: .starter).prayed.contains("morning"))
    }

    @Test func aRosaryOfTheDaysMysteriesMarksTheEveningPrayed() throws {
        let (book, resume, clean) = try stores("rosary")
        defer { clean() }
        var facts = RoutineFacts(now: noonOnChristmasEve, book: book, resume: resume)
        let evening = try #require(Routine.starter.times.first { $0.id == "evening" })

        #expect(facts.prayers(of: evening, in: .starter).first?.isPrayed == false)
        facts.rosariesToday = [MysteryCategory.sevenSorrows.rawValue]
        #expect(facts.prayers(of: evening, in: .starter).first?.isPrayed == false)
        facts.rosariesToday = [MysteryCategory.joyful.rawValue]
        #expect(facts.prayers(of: evening, in: .starter).first?.isPrayed == true)
        #expect(facts.prayers(of: evening, in: .starter).first?.stoppedAt == nil)
    }

    // MARK: - Where the pill stands

    private func pillStands(over routes: [AppRoute?], tab: AppTab = .home) -> Bool {
        ContentView.routinePillStands(
            over: routes, pathIsEmpty: routes.isEmpty, tab: tab,
            barShows: true, keyboardIsUp: false, tourRuns: false)
    }

    @Test func thePillStandsAtATabsOwnPageButNotOnRoutines() {
        #expect(pillStands(over: []))
        #expect(!pillStands(over: [], tab: .routine))
    }

    /// A Rosary prayed live with others, its wait included, is a prayer
    /// under way: the pill never offers to begin another over it, as a
    /// link and the Angelus bell never open over one
    @Test func thePillNeverStandsOverALiveRosaryOrAnyPrayerUnderWay() {
        let live = RosaryInvitation(category: .joyful, form: .aloud, live: TogetherCode.code(for: "a key"))
        #expect(!ContentView.routinePillStands(
            over: [.rosaryTogether(live)], pathIsEmpty: true, tab: .home,
            barShows: true, keyboardIsUp: false, tourRuns: false))
        #expect(!ContentView.routinePillStands(
            over: [.completion], pathIsEmpty: true, tab: .home,
            barShows: true, keyboardIsUp: false, tourRuns: false))
    }
}
