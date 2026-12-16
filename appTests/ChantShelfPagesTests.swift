//
//  ChantShelfPagesTests.swift
//  appTests
//
//  The pages SEE ALL opens: the contents of All Chants, a shelf, and how
//  a shelf lays out its rows.
//

import Foundation
import Testing

@testable import app

@MainActor
struct ChantShelfPagesTests {

    // MARK: - All Chants

    @Test func theTwelveCardsHangDifferentPaintings() {
        let paintings = ChantCatalog.shelves.map(\.painting)
        #expect(paintings.count == 12)
        #expect(Set(paintings).count == paintings.count, "Two cards hang the same painting: \(paintings)")
        for name in paintings {
            #expect(ImageCacheService.shared.image(named: name) != nil, "No painting \(name)")
        }
    }

    // MARK: - Melodies under one name

    @Test func melodiesStandingTogetherShareTheName() throws {
        let simple = try #require(ChantCatalog.chant("salve_regina_simple"))
        let solemn = try #require(ChantCatalog.chant("salve_regina_solemn"))
        let other = try #require(ChantCatalog.chant("sub_tuum"))
        #expect(simple.melody == "Simple melody")
        #expect(other.melody == nil)

        let list: [Chant?] = [other, simple, solemn, nil, simple, other, solemn]
        let places = list.indices.map { ChantMelodyPlace.of($0, in: list) }
        #expect(places == [.alone, .first, .following, .alone, .alone, .alone, .alone])
    }

    @Test func everyChantIsBehindOneCard() {
        let behindCards = ChantCatalog.shelves.flatMap { ChantBrowseScope.group($0.id).chants ?? [] }
        #expect(behindCards.count == ChantCatalog.all.count, "A chant stands on two shelves, or on none")
        #expect(Set(behindCards.map(\.id)) == Set(ChantCatalog.all.map(\.id)))
    }

    @Test func theMassChantsStandOnOneShelf() {
        let mass = Set((ChantBrowseScope.group("mass").chants ?? []).map(\.id))
        for group in ChantCatalog.groups where ["asperges", "mass", "creed", "requiem"].contains(group.id) {
            for chant in ChantCatalog.chants(in: group) {
                #expect(mass.contains(chant.id), "\(chant.id) is a Mass chant on another shelf")
            }
        }
        #expect(mass.count == 12)
    }

    @Test func aChantNoShelfNamesGoesWhereItsSectionWent() {
        func chant(_ id: String, in group: String) -> Chant {
            Chant(
                id: id, groupID: group, latinTitle: "Nova", englishTitle: "New", setting: nil, detail: "",
                prayerIDs: [], duration: 60, score: [], audio: Chant.unavailable.audio,
                sourceURL: ChantCatalog.sourceSite
            )
        }
        let added = [chant("new_adoration_hymn", in: "benediction"), chant("new_unfiled", in: "a_section_of_tomorrow")]
        let shelves = ChantCatalog.shelves(
            plans: ChantLibraryData.shelfPlans, groups: ChantCatalog.groups, chants: ChantCatalog.all + added)
        func ids(_ shelf: String) -> [String] {
            shelves.first { $0.id == shelf }?.parts.flatMap(\.chantIDs) ?? []
        }
        #expect(ids("blessed_sacrament").last == "new_adoration_hymn")
        // A section no shelf takes goes to the first shelf, so it is never lost
        #expect(ids("our_lady").last == "new_unfiled")
        // A new Mass chant is never filed under another run's heading
        let third = chant("kyrie_of_tomorrow", in: "mass")
        let withMass = ChantCatalog.shelves(
            plans: ChantLibraryData.shelfPlans, groups: ChantCatalog.groups, chants: ChantCatalog.all + [third])
        let itsPart = withMass.first { $0.id == "mass" }?.parts.first { $0.chantIDs.contains("kyrie_of_tomorrow") }
        #expect(itsPart?.chantIDs == ["kyrie_of_tomorrow"])
        #expect(itsPart?.title == ChantCatalog.groups.first { $0.id == "mass" }?.title)
        #expect(shelves.flatMap { $0.parts.flatMap(\.chantIDs) }.count == ChantCatalog.all.count + 2)
    }

    @Test func anAddressFromBeforeTheShelvesStillOpensOne() {
        #expect(ChantBrowseScope.group("ourLady").group?.id == "our_lady")
        #expect(ChantBrowseScope.group("benediction").group?.id == "blessed_sacrament")
        #expect(ChantBrowseScope.group("seasons").group?.id == "advent_christmas")
    }

    @Test func theSeasonsSongToMaryStandsFirstOnTheChantPage() {
        let advent = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 16))!
        let summer = Calendar.current.date(from: DateComponents(year: 2026, month: 8, day: 1))!
        #expect(Array(ChantLibraryData.songsToMary(on: advent).prefix(2)) == ["alma_redemptoris_simple", "alma_redemptoris"])
        #expect(Array(ChantLibraryData.songsToMary(on: summer).prefix(2)) == ["salve_regina_simple", "salve_regina_solemn"])
        #expect(ChantLibraryData.songsToMary(on: advent).sorted() == ChantLibraryData.songsToMary.sorted())
    }

    @Test func aCardSaysItsCountInWords() {
        #expect(ChantBrowseScope.chantCount(1) == "1 chant")
        #expect(ChantBrowseScope.chantCount(8) == "8 chants")
    }

    @Test func theLibraryNeverSaysASetsNameTwice() {
        let titles = ChantCatalog.shelves.map { ChantBrowseScope.cardTitle(of: $0) }
        #expect(titles.contains("From the Mass"))
        // The sung set keeps that name
        #expect(!titles.contains("Adoration and Blessing"))
    }

    // MARK: - A shelf

    @Test func aShelfOpensOnTheCardItWasOpenedFrom() {
        for group in ChantCatalog.shelves {
            #expect(ChantBrowseScope.group(group.id).painting == group.painting)
            #expect(ChantBrowseScope.group(group.id).note == group.note)
        }
        #expect(ChantBrowseScope.songsToMary.painting == "glorious_coronation")
        // The shelf's note says when, not the shelf's name again
        #expect(ChantBrowseScope.massOfTheAngels.note == "For feasts, and any Sunday")
        // The Ordinary's part keeps its own
        let angels = ChantBrowseScope.group("mass").parts.first { $0.chantIDs.contains("kyrie_de_angelis") }
        #expect(angels?.note == "The Mass of the Angels: for feasts, and any Sunday")
        #expect(ChantBrowseScope.songsToMary.note == nil)
    }

    @Test func aShelfOfOneListIsOnePartInItsOrder() {
        let parts = ChantBrowseScope.songsToMary.parts
        #expect(parts.count == 1)
        #expect(parts.first?.title == nil)
        #expect(parts.first?.chantIDs == ChantLibraryData.songsToMary)
        #expect(ChantBrowseScope.massOfTheAngels.parts.first?.chantIDs.count == 4)
        let seasons = ChantBrowseScope.group("advent_christmas").parts
        #expect(seasons.compactMap(\.title).first == "Advent")
        #expect(ChantBrowseScope.all.parts.isEmpty)
    }

    @Test func rowsAreNumberedWhereEveryChantSharesOnePainting() {
        #expect(ChantBrowseScope.numbersItsChants(ChantBrowseScope.massOfTheAngels.chants ?? []))
        #expect(!ChantBrowseScope.numbersItsChants(ChantBrowseScope.songsToMary.chants ?? []))
        #expect(!ChantBrowseScope.numbersItsChants(ChantBrowseScope.group("our_lady").chants ?? []))
        #expect(!ChantBrowseScope.numbersItsChants(ChantBrowseScope.group("advent_christmas").chants ?? []))
    }

    @Test func rowsNameTheSettingOnlyWhereNoHeadingDoes() {
        let mass = ChantBrowseScope.massOfTheAngels
        // Four times "Mass of the Angels" under a shelf of that name says nothing
        for chant in mass.chants ?? [] {
            #expect(!ChantBrowseScope.rowSaysSetting(of: chant, under: [mass.title, nil, nil]))
        }
        // Under the Ordinary, each Mass's heading names its setting
        let ordinary = ChantBrowseScope.group("mass")
        for part in ordinary.parts where part.chantIDs.contains(where: { $0.hasPrefix("kyrie_") }) {
            for chant in ChantCatalog.chants(in: part) {
                #expect(!ChantBrowseScope.rowSaysSetting(of: chant, under: [ordinary.title, part.title, part.note]))
            }
        }
        // The simple Salve Regina beside the solemn
        let salve = ChantCatalog.chant("salve_regina_simple")!
        #expect(ChantBrowseScope.rowSaysSetting(of: salve, under: ["Songs to Mary", nil, nil]))
        // No heading of the Holy Spirit's shelf says "feast poem"
        let shelf = ChantBrowseScope.group("holy_spirit")
        let poem = (shelf.chants ?? []).first { $0.id == "veni_sancte_spiritus" }
        #expect(poem != nil)
        if let poem {
            #expect(ChantBrowseScope.rowSaysSetting(of: poem, under: [shelf.title, nil, nil]))
        }
    }
}
