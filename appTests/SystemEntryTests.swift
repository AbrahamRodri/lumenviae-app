//
//  SystemEntryTests.swift
//  Lumen Viae Tests
//
//  The ways in from outside the app: every link Siri, the phone's search
//  and the icon's menu give is one the app opens on the right page, every
//  prayer, chant and mystery can be searched for, and Siri's phrases are
//  all in Spanish.
//

import CoreSpotlight
import Foundation
import Testing
import UIKit

@testable import app

@MainActor
struct SystemEntryTests {

    // MARK: - Links

    @Test func everySearchEntryOpensItsPage() {
        for entry in SpotlightIndex.entries {
            switch AppRouter.destination(of: entry.link) {
            case .prayer(let id): #expect(PrayerBook.prayers[id]?.listTitle == entry.title)
            case .chant(let id): #expect(ChantCatalog.chant(id)?.latinTitle == entry.title)
            case .mysteries(let category):
                let names = [category.devotionTitleWithArticle] + MysteryData.mysteries(for: category).map(\.name)
                #expect(names.contains(entry.title))
            default: Issue.record("\(entry.link) opens no page of its own")
            }
        }
    }

    @Test func theSearchHoldsTheWholeLibrary() {
        let entries = SpotlightIndex.entries
        let mysteries = MysteryCategory.allCategories.map { MysteryData.mysteries(for: $0).count + 1 }.reduce(0, +)
        #expect(entries.count == PrayerBook.prayers.count + ChantCatalog.all.count + mysteries)
        #expect(Set(entries.map(\.link)).count == entries.count, "Each has an identifier of its own")
        #expect(entries.allSatisfy { !$0.title.isEmpty && !$0.detail.isEmpty && UIImage(named: $0.painting) != nil })
    }

    @Test func aTapInTheSearchIsReadBackAsItsLink() throws {
        let activity = NSUserActivity(activityType: CSSearchableItemActionType)
        activity.userInfo = [CSSearchableItemActivityIdentifier: AppLink.prayer("memorare").absoluteString]
        let link = try #require(SpotlightIndex.link(from: activity))
        #expect(AppRouter.destination(of: link) == .prayer(id: "memorare"))
    }

    @Test func anEntryIsKeptPastTheSystemsMonth() {
        let entry = SpotlightIndex.Entry(
            link: AppLink.chant("rorate_caeli"), title: "Rorate Caeli", detail: "", painting: "")
        let item = SpotlightIndex.item(entry, thumbnail: nil)
        #expect(item.expirationDate == .distantFuture)
        #expect(item.domainIdentifier == "chant")
    }

    @Test(arguments: MysteriesChoice.allCases)
    func siriPraysTheMysteriesNamed(_ choice: MysteriesChoice) {
        #expect(choice.rawValue == choice.category.rawValue)
        let intent = PrayMysteriesIntent()
        intent.mysteries = choice
        #expect(AppRouter.destination(of: intent.link) == .pray(choice.category))
    }

    @Test func siriPraysTodaysRosary() {
        #expect(AppRouter.destination(of: PrayTodaysRosaryIntent().link) == .prayTodaysRosary)
    }

    // MARK: - Names

    @Test func aPrayerIsFoundByAnyOfItsNames() async throws {
        let query = PrayerQuery()
        #expect(try await query.entities(matching: "memorare").first?.id == "memorare")
        #expect(try await query.entities(matching: "Salve Regina").contains { $0.id == "hail_holy_queen" })
        #expect(try await query.entities(matching: "  ").isEmpty)
        #expect(try await query.entities(for: ["memorare", "gone"]).map(\.id) == ["memorare"])
    }

    @Test func aChantIsFoundWithoutItsAccents() async throws {
        #expect(try await ChantQuery().entities(matching: "rorate coeli").contains { $0.id == "rorate_caeli" })
    }

    // MARK: - The icon's menu

    @Test func theMenuIsPrayPrayersAndChant() {
        let actions = QuickActions.actions(leftOff: nil)
        #expect(actions.map { AppRouter.destination(of: $0.link) } == [.prayTodaysRosary, .prayers, .chantLibrary])
        #expect(actions.allSatisfy { UIImage(named: $0.icon) != nil })
    }

    @Test func aRosaryLeftOffStandsSecondWithItsMystery() {
        let left = InProgressPrayer(
            kind: .rosaryAloud, meditationSetId: 0, setName: "", category: "joyful", mysteryIndex: 1, beadIndex: 4,
            startedAt: Date(), accumulatedSeconds: 60, savedAt: Date())
        let actions = QuickActions.actions(leftOff: left)
        #expect(actions.count == 4)
        #expect(actions[1].detail == "The Visitation")
        #expect(AppRouter.destination(of: actions[1].link) == .continueRosary)
        #expect(UIImage(named: actions[1].icon) != nil)
    }

    // MARK: - Spanish

    @Test func theShortcutsStringsAreInSpanish() throws {
        let path = try #require(Bundle.main.path(forResource: "es", ofType: "lproj"))
        let spanish = try #require(Bundle(path: path))
        for key in [
            "Pray Today's Rosary", "Pray the Mysteries", "Open a Prayer", "Open a Chant", "Pray ${mysteries}",
            "Open ${prayer}", "Open ${chant}", "Pray Now", "Remind Me in an Hour",
        ] {
            #expect(spanish.localizedString(forKey: key, value: nil, table: nil) != key, "\(key)")
        }
    }
}
