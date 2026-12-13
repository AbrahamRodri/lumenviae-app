//
//  PrayerReportTests.swift
//  Lumen Viae Tests
//
//  What the app tells its server about prayer: the form each Rosary goes
//  by, which pray-alongs are counted and which are the reader's own, and
//  the moments a devotion is counted once and not again. The requests
//  themselves are in APIClientTests.
//

import Foundation
import SwiftData
import Testing
@testable import app

/// Missale Meum with one day in it, 1 March 1999. Its own stub, with nothing
/// kept, since the Missal goes on fetching the week ahead after a test ends.
private final class OneDayMissal: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let hasTexts = request.url!.path.hasSuffix("1999-03-01")
        let response = HTTPURLResponse(
            url: request.url!, statusCode: hasTexts ? 200 : 500, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(#"[{"info": {"title": "Feria"}, "sections": []}]"#.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

@MainActor
struct PrayerReportTests {

    /// Keeps what it is given, in place of sending it
    private final class Sent {
        var reports: [PrayerReport] = []
        lazy var reporter = PrayerReporter { [unowned self] in reports.append($0) }
    }

    private func set(id: Int, category: MysteryCategory) throws -> MeditationSet {
        let json = #"{"id": \#(id), "name": "Sheen", "category": "\#(category.rawValue)", "meditations": []}"#
        return try JSONDecoder().decode(MeditationSet.self, from: Data(json.utf8))
    }

    // MARK: The forms of the Rosary

    @Test func aServersSetGoesByItsIdAlone() throws {
        let sent = CompletionRequest(set: try set(id: 12, category: .joyful), prayedAloud: true, appVersion: "4.5")
        #expect(sent.meditationSetId == 12)
        #expect(sent.form == nil)
        #expect(sent.category == nil)
        #expect(sent.prayedAloud)
        #expect(sent.appVersion == "4.5")
    }

    @Test(arguments: MysteryCategory.allCategories)
    func oneOfTheAppsOwnSetsGoesByItsFormAndMysteriesNeverItsId(category: MysteryCategory) throws {
        let own = try #require(BundledMeditationSets.all.first { $0.mysteryCategory == category })
        #expect(own.id < 0)
        let sent = CompletionRequest(set: own, prayedAloud: false)
        #expect(sent.meditationSetId == nil)
        #expect(sent.form == (category == .sevenSorrows ? "seven_sorrows" : "meditation_set"))
        #expect(sent.category == category.rawValue)
    }

    @Test func theScripturalAndAudioRosariesGoByTheirForms() {
        let scriptural = ScripturalRosaryViewModel(category: .glorious, form: .scriptural).completion
        #expect(scriptural.form == "scriptural")
        #expect(scriptural.category == "glorious")
        #expect(scriptural.meditationSetId == nil)
        #expect(!scriptural.prayedAloud, "no voice was praying it")

        let audio = ScripturalRosaryViewModel(category: .sorrowful, form: .plain).completion
        #expect(audio.form == "no_meditation")
        #expect(audio.category == "sorrowful")
    }

    @Test(arguments: [RosaryReportForm.scriptural, .noMeditation, .sevenSorrows])
    func theSevenSorrowsIsAChapletOfItsOwnHoweverItIsPrayed(form: RosaryReportForm) {
        let sent = CompletionRequest(form: form, category: .sevenSorrows, prayedAloud: true)
        #expect(sent.form == "seven_sorrows")
        #expect(sent.category == "seven_sorrows")
    }

    @Test func aRosaryIsReportedOnceHoweverOftenItsAmenIsTapped() throws {
        let sent = Sent()
        let vm = PrayerSessionViewModel(
            meditationSet: try set(id: 12, category: .joyful), reporter: sent.reporter)
        vm.reportCompletion()
        vm.reportCompletion()
        #expect(sent.reports == [.rosary(CompletionRequest(set: try set(id: 12, category: .joyful), prayedAloud: false))])
    }

    // MARK: The Prayer Book

    @Test func anOrderIsOneReportAndAPrayerAloneIsAnother() throws {
        let morning = try #require(PrayerBook.order("morning"))
        #expect(DevotionEvent(prayed: .order(morning)) == .prayerBookOrderPrayed)
        let memorare = try #require(PrayerBook.prayer("memorare"))
        #expect(DevotionEvent(prayed: .prayer(memorare)) == .prayerBookPrayerPrayed)
    }

    @Test func theReadersOwnPrayersAndPlaylistsAreNeverReported() {
        let own = CustomPrayer(title: "For Dad", text: "Lord, keep him.", art: nil)
        #expect(DevotionEvent(prayed: PrayAlongLaunch(orderID: nil, prayerIDs: [own.prayerID], title: own.title)) == nil)
        let playlist = PrayerPlaylist(name: "Evening", prayerIDs: ["memorare", own.prayerID], art: nil)
        #expect(DevotionEvent(prayed: .playlist(playlist)) == nil)
    }

    // MARK: Once, and not again

    @Test func aConsecrationDayIsCountedOnceAndNotForItsReflectionSavedAgain() throws {
        let container = try ModelContainer(
            for: ConsecrationProgress.self, JournalEntry.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let sent = Sent()
        let vm = ConsecrationViewModel(reporter: sent.reporter)
        vm.setModelContext(container.mainContext)
        vm.startConsecration(startingAt: 3)
        #expect(sent.reports.isEmpty)
        vm.completeDay(dayNumber: 2, journalEntry: "")
        vm.completeDay(dayNumber: 2, journalEntry: "Written later.")
        #expect(sent.reports == [.devotion(.consecrationDayCompleted)])
    }

    @Test func aDaysMassIsCountedOnceAVisitAndOnlyWithItsTexts() async {
        // A day long past, so what the Missal stores of it it also prunes
        let first = Calendar.current.date(from: DateComponents(year: 1999, month: 3, day: 1))!
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [OneDayMissal.self]
        let sent = Sent()
        let vm = MissalViewModel(
            api: MissalAPIService(session: URLSession(configuration: config)), date: first,
            reporter: sent.reporter)
        await vm.load()
        #expect(sent.reports == [.devotion(.missalDayOpened)])
        await vm.step(by: 1)
        #expect(sent.reports.count == 1, "a day whose texts never came was not opened")
        await vm.step(by: -1)
        #expect(sent.reports.count == 1, "stepping back to a day is the same opening")
    }

    @Test func aPageIsCountedTheFirstTimeInAVisit() {
        var opened = CountedOnce<String>()
        let asked = ["2026-12-12|lauds", "2026-12-12|lauds", "2026-12-12|vespers", "2026-12-12|lauds"]
        #expect(asked.map { opened.isFirst($0) } == [true, false, true, false])
    }

    @Test func theDevotionsAreTheServersEight() {
        #expect(Swift.Set(DevotionEvent.allCases.map(\.rawValue)) == [
            "prayer_book_prayer_prayed", "prayer_book_order_prayed", "novena_day_prayed",
            "consecration_day_completed", "chant_played", "missal_day_opened",
            "office_hour_opened", "reading_chapter_finished"
        ])
    }
}
