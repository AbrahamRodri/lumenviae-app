//
//  RosaryInvitationTests.swift
//  Lumen Viae Tests
//
//  The link that asks others to pray a Rosary: what the app writes, the
//  website's and its own, and what it makes of one anybody could have
//  written.
//

import Foundation
import Testing
import UserNotifications

@testable import app

@MainActor
struct RosaryInvitationTests {

    private let now = Date(timeIntervalSince1970: 1_797_000_000)
    private var hour: Date { now.addingTimeInterval(3 * 3600) }

    private func read(_ link: String) throws -> RosaryInvitation? {
        RosaryInvitation(url: try #require(URL(string: link)), now: now)
    }

    // MARK: - Written

    @Test func theLinkNamesTheRosaryAndKeepsTheRestInItsFragment() throws {
        let link = try #require(RosaryInvitation(
            category: .sevenSorrows, form: .set(27), intention: "For Anna & her son", time: hour).url)
        #expect(link.absoluteString
            == "https://www.lumenviae.org/pray-together/seven_sorrows/27#for=For%20Anna%20%26%20her%20son&at=1797010800")
        // What a browser sends the server: nothing the sender wrote
        #expect(link.path() == "/pray-together/seven_sorrows/27")
        #expect(link.query() == nil)
    }

    @Test func aPlainInvitationHasNoFragment() {
        #expect(RosaryInvitation(category: .joyful, form: .aloud).url?.absoluteString
            == "https://www.lumenviae.org/pray-together/joyful/aloud")
        #expect(RosaryInvitation(category: .joyful, form: nil).url == nil)
        #expect(RosaryInvitation(category: nil, form: .aloud).url == nil)
    }

    @Test(arguments: [
        "For Anna", "Por mi papá, ¿sí? (¡gracias!)", "a=b&at=1#x%20+", "“Ora pro nobis” 🙏🏽", "<script>alert(1)</script>",
    ])
    func everyLinkIsReadBackAsItWasWritten(_ words: String) throws {
        for form in [RosaryInvitation.Form.scriptural, .aloud, .bundled, .set(27)] {
            for category in MysteryCategory.allCases {
                let sent = RosaryInvitation(category: category, form: form, intention: words, time: hour)
                #expect(RosaryInvitation(url: try #require(sent.url), now: now) == sent)
                #expect(RosaryInvitation(url: try #require(sent.appURL), now: now) == sent)
            }
        }
    }

    @Test func theAppsOwnSetsGoByTheirForm() {
        #expect(RosaryInvitation.Form(setID: 27) == .set(27))
        #expect(RosaryInvitation.Form(setID: 0) == .bundled)
        #expect(RosaryInvitation.Form(setID: -3) == .bundled)
    }

    @Test func theMessageEndsWithTheLink() throws {
        let plain = RosaryInvitation(category: .joyful, form: .aloud)
        #expect(plain.message
            == "Pray the Joyful Mysteries with me.\nhttps://www.lumenviae.org/pray-together/joyful/aloud")
        // The words never repeat an intention the sender put in the link
        let full = RosaryInvitation(category: .joyful, form: .aloud, intention: "For Anna", time: hour)
        let lines = try #require(full.message).split(separator: "\n")
        #expect(lines.count == 2)
        #expect(!lines[0].contains("Anna"))
        #expect(String(lines[1]) == full.url?.absoluteString)
    }

    // MARK: - Read

    @Test(arguments: [
        "https://www.lumenviae.org/", "https://www.lumenviae.org/meditation-sets/27",
        "https://www.lumenviae.org/pray-togetherness/joyful/aloud",
        "http://www.lumenviae.org/pray-together/joyful/aloud",
        "https://www.lumenviae.org.example.com/pray-together/joyful/aloud",
        "https://example.com/pray-together/joyful/aloud",
        "lumenviae://home", "lumenviae://prayers/pray-together", "mailto:pray-together/joyful/aloud",
    ])
    func anotherLinkIsNoInvitation(_ link: String) throws {
        #expect(try read(link) == nil)
    }

    @Test(arguments: ["https://lumenviae.org", "https://WWW.LumenViae.org", "lumenviae:/", "lumenviae:"])
    func theSamePathIsReadFromEachPlace(_ start: String) throws {
        #expect(try read("\(start)/pray-together/joyful/aloud") == RosaryInvitation(category: .joyful, form: .aloud))
    }

    @Test(arguments: [
        ("pray-together", nil, nil),
        ("pray-together/joyful", nil, nil),
        ("pray-together/joyful/aloud/more", nil, nil),
        ("pray-together/cheerful/aloud", nil, RosaryInvitation.Form.aloud),
        ("pray-together/joyful/sung", .joyful, nil),
        ("pray-together/joyful/0", .joyful, nil),
        ("pray-together/joyful/-4", .joyful, nil),
        ("pray-together/joyful/+4", .joyful, nil),
        ("pray-together/joyful/27x", .joyful, nil),
        ("pray-together/joyful/٢٧", .joyful, nil),
        ("pray-together/joyful/99999999999999999999", .joyful, nil),
        ("pray-together/joyful/..", .joyful, nil),
    ] as [(String, MysteryCategory?, RosaryInvitation.Form?)])
    func whatItCannotReadIsLeftOut(_ path: String, _ category: MysteryCategory?, _ form: RosaryInvitation.Form?) throws {
        let encoded = try #require(path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed))
        #expect(try read("https://www.lumenviae.org/\(encoded)") == RosaryInvitation(category: category, form: form))
    }

    @Test(arguments: [
        "for=", "for=%20%0A", "for=%FF%FE", "For=Anna", "note=Anna", "for", "=Anna",
        "for=" + String(repeating: "a", count: 201), "for=" + String(repeating: "%61", count: 3000),
    ])
    func badWordsAreNoIntention(_ fragment: String) throws {
        let link = "https://www.lumenviae.org/pray-together/joyful/aloud#\(fragment)"
        #expect(try read(link) == RosaryInvitation(category: .joyful, form: .aloud))
    }

    @Test func theFirstOfTwoIsRead() throws {
        #expect(try read("https://www.lumenviae.org/pray-together/joyful/aloud#for=Anna&for=Other")?.intention == "Anna")
    }

    @Test func anHourIsReadOnlyWhenItCouldBePrayed() throws {
        func at(_ text: String) throws -> Date? {
            try read("https://www.lumenviae.org/pray-together/joyful/aloud#at=\(text)")?.time
        }
        let seconds = Int(now.timeIntervalSince1970)
        #expect(try at("\(seconds + 3600)") == now.addingTimeInterval(3600))
        #expect(try at("\(seconds - 3600)") == now.addingTimeInterval(-3600))
        #expect(try at("\(seconds - 2 * 86_400)") == nil)
        #expect(try at("\(seconds + 400 * 86_400)") == nil)
        for bad in ["", "0", "-1", "1e9", "tomorrow", "1797010800.5", "0x6B1D", "99999999999999999999", "%2B179701080"] {
            #expect(try at(bad) == nil)
        }
    }

    // MARK: - Opened

    private func opened(_ link: String, over route: AppRoute? = nil) throws -> AppRouter {
        let router = AppRouter()
        router.switchTo(.prayers)
        if let route { router.push(route) }
        router.open(try #require(URL(string: link)))
        return router
    }

    @Test func aLinkOpensTheRosarysPageOverHome() throws {
        let router = try opened("https://www.lumenviae.org/pray-together/glorious/scriptural#for=Anna", over: .spiritualReading)
        #expect(router.selectedTab == .home)
        #expect(router.routes
            == [.rosaryInvitation(RosaryInvitation(category: .glorious, form: .scriptural, intention: "Anna"))])
    }

    @Test func aFormItDoesNotKnowOpensItsMysteries() throws {
        let router = try opened("lumenviae://pray-together/glorious/sung")
        #expect(router.routes == [.meditationSelection(category: .glorious)])
    }

    @Test func mysteriesItDoesNotKnowOpenTodays() throws {
        let router = try opened("https://www.lumenviae.org/pray-together/cheerful/aloud")
        #expect(router.routes == [.meditationSelection(category: ScheduleService.categoryForToday())])
    }

    @Test func aLinkNeverTakesAPrayerUnderWay() throws {
        let prayer = AppRoute.scripturalRosaryPrayer(ScripturalRosaryLaunch(category: .joyful))
        let router = try opened("https://www.lumenviae.org/pray-together/glorious/aloud", over: prayer)
        #expect(router.routes == [prayer])
    }

    // MARK: - The reminder

    @Test func theReminderComesOnceAndDoesNotSayTheIntention() throws {
        let invitation = RosaryInvitation(category: .joyful, form: .set(27), intention: "For Anna", time: hour)
        let request = try #require(InvitationReminder.request(for: invitation, now: now))
        let trigger = try #require(request.trigger as? UNTimeIntervalNotificationTrigger)
        #expect(trigger.timeInterval == 3 * 3600)
        #expect(!trigger.repeats)
        #expect(!(request.content.title + request.content.body).contains("Anna"))
        #expect(request.content.body.contains("Joyful Mysteries"))

        let link = try #require(request.content.userInfo[InvitationReminder.linkKey] as? String)
        #expect(RosaryInvitation(url: try #require(URL(string: link)), now: now) == invitation)
    }

    @Test func anHourGoneByIsNotOffered() {
        func offered(_ time: Date?, form: RosaryInvitation.Form? = .aloud) -> Bool {
            InvitationReminder.isOffered(RosaryInvitation(category: .joyful, form: form, time: time), now: now)
        }
        #expect(offered(hour))
        #expect(!offered(now.addingTimeInterval(-60)))
        #expect(!offered(now.addingTimeInterval(30)))
        #expect(!offered(nil))
        #expect(InvitationReminder.request(
            for: RosaryInvitation(category: .joyful, form: .aloud, time: now.addingTimeInterval(-60)), now: now) == nil)
    }

    @Test func theHourOfferedIsTheNextWholeOne() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        let evening = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 18, minute: 10)))
        #expect(calendar.component(.hour, from: InviteSheet.nextHour(after: evening, calendar: calendar)) == 19)
        let later = evening.addingTimeInterval(30 * 60)
        #expect(calendar.component(.hour, from: InviteSheet.nextHour(after: later, calendar: calendar)) == 20)
    }
}
