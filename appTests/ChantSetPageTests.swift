//
//  ChantSetPageTests.swift
//  Lumen Viae Tests
//
//  A sung set's page: what its ··· holds for an occasion and for a set of
//  the reader's own, which acts a row offers (never a move past either
//  end), that an occasion's directions are not shown, how its chants are
//  numbered, and what VoiceOver hears of a pause.
//

import Foundation
import Testing
@testable import app

@MainActor
struct ChantSetPageTests {

    typealias Page = ChantSetPage

    // MARK: - The ···

    @Test func anOccasionsMenuHoldsOnlyThePauseBetweenChants() {
        // Saving it is the bookmark's, beside the ···, never the menu's too
        #expect(Page.MoreItem.groups(own: false, hasItems: true) == [[.pausesBetween]])
    }

    @Test func aSetOfOnesOwnSharesRenamesPausesAndDeletes() {
        #expect(
            Page.MoreItem.groups(own: true, hasItems: true)
                == [[.share, .rename], [.pausesBetween], [.delete]])
    }

    @Test func anEmptySetHasNothingToShare() {
        #expect(
            Page.MoreItem.groups(own: true, hasItems: false)
                == [[.rename], [.pausesBetween], [.delete]])
    }

    // MARK: - A row's acts

    private var ownSet: ChantSet {
        ChantSet(name: "Test", items: [
            ChantSet.Item(kind: .chant(id: "ave_maria", times: 3)),
            ChantSet.Item(kind: .pause(note: "Silent prayer", seconds: 600)),
            ChantSet.Item(kind: .chant(id: "gloria_patri", times: 1))
        ])
    }

    @Test func theFirstRowCannotMoveUpNorTheLastDown() {
        let rows = Page.content(of: ownSet).rows
        #expect(Page.rowActions(for: rows[0], own: true, position: 0, count: 3) == [.openChant, .moveDown, .remove])
        #expect(Page.rowActions(for: rows[1], own: true, position: 1, count: 3) == [.moveUp, .moveDown, .remove])
        #expect(Page.rowActions(for: rows[2], own: true, position: 2, count: 3) == [.openChant, .moveUp, .remove])
    }

    @Test func aRowAloneCanOnlyBeRemoved() {
        let set = ChantSet(name: "One", items: [ChantSet.Item(kind: .pause(note: "Kneel.", seconds: 0))])
        let row = Page.content(of: set).rows[0]
        #expect(Page.rowActions(for: row, own: true, position: 0, count: 1) == [.remove])
    }

    // MARK: - What the order shows

    private func chants(_ rows: [Page.Row]) -> [Page.Row] {
        rows.filter { if case .chant = $0.kind { return true } else { return false } }
    }

    /// "i dont want to include the parts like 'the priest offers incense'"
    @Test func anOccasionShowsItsChantsAndNoDirections() throws {
        let benediction = try #require(ChantOccasion.occasion("benediction"))
        let rows = Page.content(of: benediction).rows
        #expect(rows.count == 4)
        #expect(chants(rows).count == 4)
        #expect(Page.rowActions(for: rows[0], own: false, position: 0, count: 4) == [.openChant])
    }

    @Test func theRosarySaysOnceHowOftenItsDecadeComesRound() throws {
        let rosary = try #require(ChantOccasion.occasion("sung_rosary"))
        let rows = Page.content(of: rosary).rows
        let rounds = rows.filter { if case .rounds(5) = $0.kind { return true } else { return false } }
        #expect(rounds.count == 1)
        #expect(rows.count == chants(rows).count + 1)
        let numbers = Page.chantNumbers(of: rows)
        #expect(chants(rows).map { numbers[$0.id] } == Array(1...chants(rows).count).map { Optional($0) })
        #expect(numbers[rounds[0].id] == nil)
    }

    /// A kept occasion carries its directions, which are neither listed
    /// nor shared; the reader's own notes are
    @Test func aKeptOccasionShowsOnlyTheReadersOwnNotes() throws {
        let defaults = try #require(UserDefaults(suiteName: "ChantSetPageTests.\(UUID().uuidString)"))
        let shelf = ChantShelfStore(defaults: defaults)
        let benediction = try #require(ChantOccasion.occasion("benediction"))
        let id = shelf.saveOccasion(benediction).id
        #expect(Page.content(of: try #require(shelf.set(id))).rows.count == 4)
        shelf.addPause(note: "Pray for Anna.", seconds: 0, to: id)
        let set = try #require(shelf.set(id))
        #expect(Page.content(of: set).rows.count == 5)
        #expect(!Page.shareText(set).contains("incense"))
        #expect(Page.shareText(set).contains("Pray for Anna."))
    }

    @Test func aRowIsMovedBeforeTheOneItIsLetGoOver() throws {
        let defaults = try #require(UserDefaults(suiteName: "ChantSetPageTests.\(UUID().uuidString)"))
        let shelf = ChantShelfStore(defaults: defaults)
        let set = shelf.newSet(named: "Test", with: "adoro_te")
        shelf.addChant("ave_verum", to: set.id)
        shelf.addChant("tantum_ergo", to: set.id)
        func order() -> [String] { shelf.set(set.id)!.items.compactMap { $0.chant?.id } }
        let first = shelf.set(set.id)!.items[0].id
        shelf.moveItem(first, before: nil, in: set.id)
        #expect(order() == ["ave_verum", "tantum_ergo", "adoro_te"])
        shelf.moveItem(first, before: shelf.set(set.id)!.items[1].id, in: set.id)
        #expect(order() == ["ave_verum", "adoro_te", "tantum_ergo"])
        // Let go where it stands, it stays
        shelf.moveItem(first, before: first, in: set.id)
        #expect(order() == ["ave_verum", "adoro_te", "tantum_ergo"])
    }

    // MARK: - Words

    @Test func aPauseIsHeardWithItsSilence() {
        #expect(Page.spokenPause("Silent prayer", seconds: 300) == "Silent prayer, 5 minutes of silence")
        #expect(Page.spokenPause("Kneel.", seconds: 0) == "Kneel., a note")
        #expect(Page.pauseWords("") == "Silence")
    }
}
