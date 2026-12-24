//
//  IntentionStoreTests.swift
//  Lumen Viae Tests
//
//  My Intentions: written once, answered, prayed for again and taken
//  away, and what a prayer keeps chosen from them.
//

import Foundation
import Testing

@testable import app

@MainActor
struct IntentionStoreTests {

    private let defaults = UserDefaults(suiteName: "IntentionStoreTests.\(UUID().uuidString)")!
    private let noon = Date(timeIntervalSince1970: 1_797_940_800)

    private func store() -> IntentionStore { IntentionStore(defaults: defaults) }

    @Test func theNewestStandsFirstAndIsKept() {
        let list = store()
        list.add("For Anna", now: noon)
        list.add("  Dad's\n surgery ", now: noon.addingTimeInterval(60))
        #expect(list.add("   ") == nil)
        #expect(list.openWords == ["Dad's surgery", "For Anna"])
        #expect(store().list == list.list)
    }

    @Test func theSameWordsAreOneWhileItIsPrayedFor() throws {
        let list = store()
        let first = try #require(list.add("For Ana", now: noon))
        #expect(list.add("for aná")?.id == first.id)
        list.markAnswered(first.id, now: noon)
        #expect(list.add("For Ana")?.id != first.id)
        #expect(list.list.count == 2)
    }

    @Test func oneIsAnsweredPrayedForAgainAndTakenAway() throws {
        let list = store()
        let one = try #require(list.add("For Anna", now: noon))
        list.markAnswered(one.id, now: noon)
        #expect(list.open.isEmpty)
        #expect(list.answered.first?.answeredAt == noon)
        list.prayAgain(one.id)
        #expect(list.open == [one])
        list.reword(one.id, to: " ")
        #expect(list.openWords == ["For Anna"])
        list.reword(one.id, to: "For Anna, and her baby")
        #expect(list.openWords == ["For Anna, and her baby"])
        list.remove(one.id)
        #expect(store().list.isEmpty)
    }

    @Test func aPrayerKeepsWhatWasChosenUntilItIsAnswered() throws {
        let list = store()
        let anna = try #require(list.add("For Anna", now: noon))
        list.add("Dad's surgery", now: noon.addingTimeInterval(60))
        #expect(list.chosen(for: "st_jude") == nil)
        list.choose("For Anna\nDad's surgery", for: "st_jude")
        #expect(store().chosen(for: "st_jude") == "Dad's surgery\nFor Anna")
        #expect(list.chosen(for: "st_anne") == nil)
        list.reword(anna.id, to: "For Anna Maria")
        #expect(list.chosen(for: "st_jude") == "Dad's surgery\nFor Anna Maria")
        list.markAnswered(anna.id)
        #expect(list.chosen(for: "st_jude") == "Dad's surgery")
        list.choose(nil, for: "st_jude")
        #expect(store().chosen(for: "st_jude") == nil)
    }

    @Test func theSameFromTwoPhonesIsOne() throws {
        let list = store()
        let here = Intention(words: "For Anna", addedAt: noon)
        let there = Intention(words: "For Anna", addedAt: noon.addingTimeInterval(60))
        list.choose(nil, for: "st_jude")
        list.replace(with: [here])
        list.choose("For Anna", for: "st_jude")
        list.replace(with: [here, there])
        #expect(list.open == [there])
        #expect(list.chosen(for: "st_jude") == "For Anna")
        list.markAnswered(there.id, now: noon)
        #expect(list.open.isEmpty)
        #expect(list.answered.count == 1)
        list.remove(here.id)
        #expect(list.list.isEmpty)
    }

    @Test func theFirstListBeginsWithTheNovenasUnderWay() {
        let list = IntentionStore(defaults: defaults, first: { _ in ["My brother's new job"] })
        #expect(list.openWords == ["My brother's new job"])
        list.remove(list.list[0].id)
        #expect(IntentionStore(defaults: defaults, first: { _ in ["My brother's new job"] }).list.isEmpty)
    }

    @Test func anIntentionCorrectedIsCorrectedInItsNovena() throws {
        let novenas = NovenaStore(defaults: defaults, schedulesNotifications: false)
        let novena = try #require(LibraryContent.prayerBook.novenas.first)
        novenas.begin(novena, intention: "For Ana\nDad's surgery")
        novenas.reword("For Ana", to: "For Anna")
        #expect(novenas.progress[novena.id]?.intention == "For Anna\nDad's surgery")
        // Corrected to one it is already prayed for, it stands once
        novenas.reword("Dad's surgery", to: "For Anna")
        #expect(novenas.progress[novena.id]?.intention == "For Anna")
    }
}
