//
//  TogetherRosaryTests.swift
//  Lumen Viae Tests
//
//  A Rosary prayed together, without a network: the code made from the
//  key, the messages as the server writes them, the server's clock, the
//  rules a guest follows by, and what a session makes of what it is told.
//

import Foundation
import Testing

@testable import app

@MainActor
@Suite(.serialized)
struct TogetherRosaryTests {

    // MARK: - The code

    /// Worked out apart from the app, as the server does
    @Test(arguments: [
        (String(repeating: "a", count: 64), "77qfj7t24dfw3rs4"),
        (String(repeating: "0123456789abcdef", count: 4), "vcxg43xjfgv6uox4"),
    ])
    func theCodeIsMadeFromTheKeyAsTheServerMakesIt(_ key: String, _ code: String) {
        #expect(TogetherCode.code(for: key) == code)
        #expect(TogetherCode.isCode(code))
    }

    @Test func everyKeyIsNewAndLongEnough() {
        let keys = Set((0..<50).map { _ in TogetherCode.newKey() })
        #expect(keys.count == 50)
        #expect(keys.allSatisfy { $0.count == 64 })
    }

    // MARK: - The link

    @Test func theLinkCarriesTheCodeAndIsReadBack() throws {
        let code = TogetherCode.code(for: "a key")
        let sent = RosaryInvitation(category: .joyful, form: .aloud, live: code)
        let url = try #require(sent.url)
        #expect(url.absoluteString == "https://www.lumenviae.org/pray-together/joyful/aloud#live=\(code)")
        #expect(RosaryInvitation(url: url) == sent)
    }

    @Test(arguments: ["", "short", "ABCDEFGHIJKLMNOP", "abcdefghijklmno1", "abcdefghijklmnopq", "abcdefgh%2Fjklmno"])
    func aCodeThatIsNotOneIsLeftOut(_ word: String) throws {
        let url = try #require(URL(string: "https://www.lumenviae.org/pray-together/joyful/aloud#live=\(word)"))
        let read = try #require(RosaryInvitation(url: url))
        #expect(read.live == nil)
        #expect(read.form == .aloud)
    }

    // MARK: - The messages

    @Test func aMessageIsWrittenAsTheChannelReadsIt() throws {
        let place = TogetherPlace(
            step: 9, mystery: 0, bead: 2, kind: "prayer:hail_mary", at: 1.5, playing: true, finished: false, asOf: 1_798_000_000_123)
        let payload = try #require(TogetherMessage.encode(place))
        #expect(payload["as_of"] as? Int == 1_798_000_000_123)
        let text = try #require(TogetherMessage(joinRef: "1", ref: "2", topic: "together:x", event: "place", payload: payload).text)
        let read = try #require(TogetherMessage(text: text))
        #expect(read.joinRef == "1" && read.ref == "2" && read.topic == "together:x" && read.event == "place")
        #expect(TogetherMessage.decode(TogetherPlace.self, from: read.payload) == place)
    }

    /// What production answered, 24 Dec 2026
    @Test func theServersOwnWordsAreRead() throws {
        let pushed = try #require(TogetherMessage(text: """
            ["1",null,"together:vxaz77lwusduyxsq","place",{"at":0,"finished":false,"step":0,"kind":"prayer:sign_of_cross","as_of":1798130991331,"mystery":0,"bead":0,"playing":false}]
            """))
        #expect(pushed.ref == nil)
        let place = try #require(TogetherMessage.decode(TogetherPlace.self, from: pushed.payload))
        #expect(place.kind == "prayer:sign_of_cross" && !place.playing && place.asOf == 1_798_130_991_331)
        let rosary = try #require(TogetherMessage.decode(
            TogetherRosary.self,
            from: ["form": "aloud", "category": "joyful", "rate": 1, "voice": "father-alphonsus", "extras": ["memorare", "unknown"]] as [String: Any]))
        #expect(rosary.closingExtras == [.memorare])
    }

    @Test(arguments: ["", "{}", "[1,2]", "[null,null,3,\"place\",{}]"])
    func anythingElseIsNoMessage(_ text: String) {
        #expect(TogetherMessage(text: text) == nil)
    }

    @Test func theClockIsTakenFromTheQuickestAnswer() {
        var clock = TogetherClock()
        clock.heard(server: 10_500, asked: 1_000, answered: 1_800)
        #expect(clock.offset == 9_100)
        clock.heard(server: 11_050, asked: 2_000, answered: 2_100)
        #expect(clock.offset == 9_000)
        clock.heard(server: 99_999, asked: 3_000, answered: 3_900)
        #expect(clock.offset == 9_000)
    }

    // MARK: - The rules

    private func host(
        _ step: Int, at: Double = 0, playing: Bool = true, finished: Bool = false, kind: String = "prayer:hail_mary"
    ) -> TogetherPlace {
        TogetherPlace(step: step, mystery: 0, bead: 1, kind: kind, at: at, playing: playing, finished: finished, asOf: 1_000)
    }

    private func move(_ host: TogetherPlace, _ mine: TogetherRules.Mine, after seconds: Double = 0, rate: Double = 1) -> TogetherRules.Move {
        TogetherRules.move(to: host, now: 1_000 + Int(seconds * 1000), rate: rate, mine: mine, lastStep: 80)
    }

    @Test func whereTheHostIsMovesOnWithTheClockAtItsPace() {
        #expect(host(3, at: 2).reached(at: 4_000, rate: 1.2) == 2 + 3 * 1.2)
        #expect(host(3, at: 2, kind: "meditation").reached(at: 4_000, rate: 1.2) == 5)
        #expect(host(3, at: 2, playing: false).reached(at: 4_000, rate: 1.2) == 2)
    }

    @Test func inStepNothingIsTouched() {
        #expect(move(host(5, at: 3), .init(step: 5, at: 3.3, playing: true, length: 12)) == .stay)
        #expect(move(host(5, at: 3), .init(step: 5, at: 4, playing: true, length: 12)) == .seek(3))
        #expect(move(host(5, at: 3), .init(step: 5, at: 3, playing: true, length: 12), after: 2) == .seek(5))
    }

    @Test func nearItsEndTheNextPrayerComesByItself() {
        #expect(move(host(5, at: 11.8), .init(step: 5, at: 10, playing: true, length: 12)) == .stay)
        #expect(move(host(5, at: 11), .init(step: 5, at: 0, playing: true, between: true, length: 12)) == .stay)
        // Heard to its end here, and the host has gone back to its start
        #expect(move(host(5, at: 1), .init(step: 5, at: 0, playing: true, between: true, length: 12)) == .go(5))
    }

    @Test func aPrayerAheadByAMomentWaitsForTheHostsNextWord() {
        #expect(move(host(5, at: 11.5), .init(step: 6, at: 0.4, playing: true, length: 12)) == .stay)
        #expect(move(host(5, at: 4), .init(step: 6, at: 0.4, playing: true, length: 12)) == .go(5))
    }

    @Test func aPrayerBehindFinishesItsLastWord() {
        #expect(move(host(6), .init(step: 5, at: 11.6, playing: true, left: 0.4)) == .stay)
        #expect(move(host(6), .init(step: 5, at: 0, playing: true, between: true, left: 0)) == .stay)
        #expect(move(host(6), .init(step: 5, at: 6, playing: true, left: 6)) == .go(6))
        #expect(move(host(30), .init(step: 5, at: 11.6, playing: true, left: 0.4)) == .go(30))
    }

    @Test func theHostsPauseAndPlayAreEveryones() {
        #expect(move(host(5, at: 3, playing: false), .init(step: 5, at: 3.6, playing: true, length: 12), after: 60) == .hold(5, 3))
        #expect(move(host(5, at: 3, playing: false), .init(step: 5, at: 3, playing: false, length: 12)) == .stay)
        #expect(move(host(9, playing: false), .init(step: 5, at: 3, playing: false)) == .hold(9, 0))
        #expect(move(host(5, at: 3), .init(step: 5, at: 3, playing: false, length: 12)) == .go(5))
    }

    @Test func theEndIsReachedByEachPhoneOrGoneTo() {
        #expect(move(host(80, playing: false, finished: true), .init(step: 80, at: 2, playing: true)) == .stay)
        #expect(move(host(80, playing: false, finished: true), .init(step: 40, at: 2, playing: true)) == .finish)
        #expect(move(host(80, playing: false, finished: true), .init(step: 81, at: 0, playing: false, finished: true)) == .stay)
        // The host goes back from the last Amen
        #expect(move(host(79), .init(step: 81, at: 0, playing: false, finished: true)) == .go(79))
        // Said here a breath before the host's
        #expect(move(host(80, at: 3), .init(step: 81, at: 0, playing: false, finished: true)) == .stay)
    }

    @Test func aPrayerBeginsWhereTheHostIsInIt() {
        func start(_ host: TogetherPlace?, after seconds: Double) -> Double {
            TogetherRules.start(of: 5, host: host, now: 1_000 + Int(seconds * 1000), rate: 1, length: 12)
        }
        #expect(start(host(5), after: 4) == 4)
        #expect(start(host(5), after: 0.2) == 0)
        // Its last words, never the whole of it again
        #expect(start(host(5), after: 11.5) == 11.5)
        #expect(start(host(5), after: 13) == 11.9)
        #expect(start(host(5), after: 60) == 0)
        #expect(start(host(4), after: 4) == 0)
        #expect(start(host(5, playing: false), after: 4) == 0)
        #expect(start(nil, after: 4) == 0)
    }

    // MARK: - The session

    @Test func aGuestIsToldTheRosaryThePlaceAndTheEnd() {
        let session = TogetherSession.still(.guest)
        defer { session.leave() }
        var places = 0
        var scripts = 0
        var speeds = 0
        session.onPlace = { places += 1 }
        session.onNewScript = { scripts += 1 }
        session.onSpeed = { speeds += 1 }

        #expect(session.isFollowing && !session.hasBegun)
        var rosary = session.rosary!
        rosary.rate = 1.2
        session.pretend(.message("rosary", TogetherMessage.encode(rosary)!))
        #expect(speeds == 1 && scripts == 0)
        rosary.voice = "another"
        session.pretend(.message("rosary", TogetherMessage.encode(rosary)!))
        #expect(speeds == 1 && scripts == 1)

        session.pretend(.message("place", TogetherMessage.encode(host(2))!))
        #expect(places == 1 && session.hasBegun)
        session.pretend(.message("host", ["here": false]))
        #expect(!session.hostIsHere && !session.hostHasLeft)
        session.pretend(.message("ended", [:]))
        #expect(session.hostHasLeft && !session.isFollowing)
    }

    @Test func anEndAfterTheLastAmenIsNoHostLeaving() {
        let session = TogetherSession.still(.guest)
        defer { session.leave() }
        session.pretend(.message("place", TogetherMessage.encode(host(80, playing: false, finished: true))!))
        session.pretend(.message("ended", [:]))
        #expect(session.closed == .ended && !session.hostHasLeft)
    }

    @Test func aRosaryAlreadyInIsWaitedForAfterADeploy() {
        let session = TogetherSession.still(.guest)
        defer { session.leave() }
        session.pretend(.dropped)
        session.pretend(.refused("ended"))
        #expect(session.closed == nil && !session.isConnected)
        // Its own lost connection may still be counted among the twenty
        session.pretend(.refused("full"))
        #expect(session.closed == nil)
        session.pretend(.joined(["people": 1, "host": true]))
        #expect(session.isConnected)
    }

    @Test func aGuestBackInReachIsPutBackWithTheHost() {
        let session = TogetherSession.still(.guest)
        defer { session.leave() }
        let place = TogetherMessage.encode(host(4, playing: false))!
        session.pretend(.message("place", place))
        var places = 0
        session.onPlace = { places += 1 }
        session.pretend(.joined(["people": 1, "host": false, "place": place]))
        #expect(places == 0, "the host is still away")
        session.pretend(.joined(["people": 1, "host": true, "place": place]))
        #expect(places == 1)
    }

    // MARK: - Links and other pages

    @Test func aWaitWithOthersIsNotTakenAway() throws {
        let router = AppRouter()
        let mine = TogetherSession.still(.host)
        defer { mine.leave() }
        router.push(.rosaryTogether(mine.invitation))
        // A second tap on the glyph
        router.leadTogether(category: .joyful, form: .aloud, intention: nil)
        #expect(TogetherSession.current === mine && router.routes.count == 1)
        #expect(!AppRouter.angelusTapOpens(over: router.routes))
        router.open(try #require(URL(string: "lumenviae://prayers")))
        #expect(router.routes.count == 1)
        // Another's Rosary does not end the one led here
        let code = TogetherCode.code(for: "a friend")
        let friends = try #require(URL(string: "https://www.lumenviae.org/pray-together/joyful/aloud#live=\(code)"))
        router.open(friends)
        #expect(router.topRoute == .rosaryTogether(mine.invitation))
        // A guest's own wait gives way to it
        mine.leave()
        router.open(friends)
        #expect(router.topRoute == .rosaryTogether(try #require(RosaryInvitation(url: friends))))
    }

    @Test func aHostCountsWhoCame() {
        let session = TogetherSession.still(.host)
        defer { session.leave() }
        #expect(TogetherWords.joined(session.people) == "Waiting for others to join")
        session.pretend(.message("people", ["count": 1]))
        #expect(TogetherWords.joined(session.people) == "1 person has joined")
        session.pretend(.message("people", ["count": 3]))
        #expect(TogetherWords.praying(session.people) == "3 people are praying with you")
        session.begin()
        #expect(session.place?.playing == false && session.place?.kind == "prayer:sign_of_cross")
    }

    @Test func oneRosaryAtATime() {
        let first = TogetherSession.still(.guest)
        let second = TogetherSession.still(.host)
        defer { second.leave() }
        #expect(!first.isFollowing && second.isLeading)
        first.leave()
        #expect(TogetherSession.current === second)
    }
}
