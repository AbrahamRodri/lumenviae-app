//
//  AppSearchTests.swift
//  Lumen Viae Tests
//
//  The one search: a section per kind, the kind it was opened from
//  first, the closest names first, and the bundled kinds found with no
//  network.
//

import Foundation
import Testing

@testable import app

@MainActor
struct AppSearchTests {

    // MARK: - Order

    @Test func kindsKeepTheirOrderWhenNoneLeads() {
        #expect(AppSearch.kindOrder(for: .everywhere) == AppSearch.Kind.allCases)
    }

    @Test func theOriginsKindLeadsAndTheRestKeepTheirOrder() {
        let fromPrayers = AppSearch.kindOrder(for: .prayers)
        #expect(fromPrayers.first == .prayers)
        let rest = AppSearch.Kind.allCases.filter { $0 != .prayers && $0 != .chants }
        #expect(Array(fromPrayers.dropFirst(2)) == rest)

        let fromChant = AppSearch.kindOrder(for: .chant)
        #expect(fromChant.first == .chants)
        #expect(Set(fromChant) == Set(AppSearch.Kind.allCases))
    }

    // MARK: - Closeness

    @Test func closenessRanksExactOverStartOverWordOverWithin() {
        #expect(AppSearch.closeness(of: "Salve Regina", to: "salve regina") == .exact)
        #expect(AppSearch.closeness(of: "Salve Regina", to: "salve") == .start)
        #expect(AppSearch.closeness(of: "Hail, Holy Queen", to: "queen") == .wordStart)
        #expect(AppSearch.closeness(of: "Salvete", to: "lvet") == .within)
        #expect(AppSearch.closeness(of: "Memorare", to: "queen") == .none)
    }

    @Test func closenessFoldsAccentsAndLigatures() {
        #expect(AppSearch.closeness(of: "Regina Cæli", to: "regina caeli") == .exact)
        #expect(AppSearch.closeness(of: "Misericórdiæ", to: "misericordiae") == .exact)
    }

    // MARK: - From Prayers and from Chant

    @Test func fromPrayersAPrayerLeads() {
        let results = AppSearch.results(for: "queen", from: .prayers)
        #expect(results.sections.first?.kind == .prayers)
        #expect(results.kinds.contains(.chants))
    }

    @Test func fromChantAChantLeads() {
        let results = AppSearch.results(for: "salve", from: .chant)
        #expect(results.sections.first?.kind == .chants)
        #expect(results.kinds.contains(.prayers))
    }

    @Test func theSameWordsFindTheSameThingsFromEitherPage() {
        let fromPrayers = AppSearch.results(for: "salve", from: .prayers)
        let fromChant = AppSearch.results(for: "salve", from: .chant)
        #expect(Set(fromPrayers.hits.map(\.id)) == Set(fromChant.hits.map(\.id)))
    }

    @Test func everythingFoundStandsOnceAndIsCounted() {
        let results = AppSearch.results(for: "queen", from: .chant)
        #expect(!results.isEmpty)
        #expect(Set(results.hits.map(\.id)).count == results.hits.count)
        #expect(results.kinds.map(results.count(of:)).reduce(0, +) == results.hits.count)
    }

    @Test func theListRunsFromTheClosestNameToTheLeastClose() {
        for origin in [AppSearch.Origin.everywhere, .prayers, .chant] {
            let results = AppSearch.results(for: "mary", from: origin)
            let closeness = results.hits.map { AppSearch.closenessOfBest($0, to: "mary", on: results.date) }
            #expect(closeness == closeness.sorted(by: >))
        }
    }

    // MARK: - From anywhere

    @Test func fromAnywhereTheClosestNameIsFirst() {
        // "Memorare" is a prayer's name and a chant's: both exact, so the
        // kind that stands first, Prayers, wins the tie
        let results = AppSearch.results(for: "memorare", from: .everywhere)
        #expect(results.sections.first?.kind == .prayers)
    }

    @Test func fromPrayersTheAngelusIsAPrayerNotAChant() {
        // The Daily Prayers topic answers "angelus" by its other words: the
        // first must still be the Angelus itself, never that topic or the
        // Angelus chant
        for word in ["angelus", "night prayers", "morning prayers"] {
            let first = AppSearch.results(for: word, from: .prayers).sections.first?.hits.first
            #expect(first?.kind == .prayers, "\(word) gave \(first?.id ?? "nothing")")
            if case .topic = first { Issue.record("\(word): a topic found by its other words stands first") }
        }
    }

    @Test func novenaListsEveryNovena() {
        for origin in [AppSearch.Origin.prayers, .everywhere] {
            let ids = AppSearch.results(for: "novena", from: origin).hits.map(\.id)
            #expect(ids.contains("prayer:st_jude_novena"))
            #expect(ids.contains("prayer:holy_spirit_novena"))
        }
        // A saint's name only one novena carries puts it first
        let jude = AppSearch.results(for: "novena to st jude", from: .prayers)
        #expect(jude.hits.first?.id == "prayer:st_jude_novena")
    }

    @Test func inEastertideTheAngelusIsFoundAndNamedAsQueenOfHeaven() {
        let calendar = Calendar(identifier: .gregorian)
        let easterSeason = calendar.date(from: DateComponents(year: 2027, month: 4, day: 10, hour: 12))!
        let results = AppSearch.results(for: "queen of heaven", from: .prayers, on: easterSeason)
        #expect(results.hits.first?.id == "order:\(PrayerBook.angelusOrderID)")
        #expect(results.hits.first?.names(on: results.date).first == "Queen of Heaven")

        // Out of the season the Angelus keeps its own name
        let october = calendar.date(from: DateComponents(year: 2026, month: 10, day: 12, hour: 12))!
        let ordinary = AppSearch.results(for: "queen of heaven", from: .prayers, on: october)
        #expect(ordinary.hits.first?.id != "order:\(PrayerBook.angelusOrderID)")
    }

    @Test func heavensOlderSpellingFindsTheQueenOfHeaven() {
        // "Regina Coeli" is how many still spell it
        let results = AppSearch.results(for: "regina coeli", from: .chant)
        let ids = results.hits.map(\.id)
        #expect(ids.contains("chant:regina_caeli_simple"))
        #expect(ids.contains("prayer:regina_caeli"))
    }

    @Test func aChantIsFoundByItsSungWords() {
        // A line of the Salve Regina that no title holds
        let results = AppSearch.results(for: "spes nostra", from: .chant)
        let chants = results.hits
            .filter { $0.kind == .chants }
        #expect(chants.contains { $0.id.hasPrefix("chant:salve_regina") })
    }

    @Test func aChantIsFoundByThePrayerItSingsAndListedOnce() {
        let hits = AppSearch.chantHits("mary")
        let ids = hits.map(\.id)
        #expect(Set(ids).count == ids.count)
        let singing = ChantSearch.chants(singingPrayerMatching: "mary").map { "chant:\($0.id)" }
        #expect(!singing.isEmpty)
        #expect(Set(singing).isSubset(of: Set(ids)))
    }

    @Test func fromEitherPageTheOtherPagesKindComesSecond() {
        #expect(Array(AppSearch.kindOrder(for: .prayers).prefix(2)) == [.prayers, .chants])
        #expect(Array(AppSearch.kindOrder(for: .chant).prefix(2)) == [.chants, .prayers])
    }

    // MARK: - Readings and meditation sets

    private static func reading(_ id: String, _ title: String, _ detail: String) -> LibraryReading {
        LibraryReading(id: id, title: title, detail: detail, paragraphs: [], quote: nil)
    }

    private static let shelf = ReadingShelf(
        id: "test", icon: "lv-rose", title: "Where Mary Appeared", marginLabel: "", subtitle: "",
        entries: [reading("lourdes", "Mary at Lourdes", "1858 · Bernadette"), reading("fatima", "Fátima", "1917")]
    )

    @Test func aReadingIsFoundByTitleOrDatingLineFolded() {
        let byTitle = AppSearch.readingHits("fatima", shelves: [Self.shelf])
        #expect(byTitle.map(\.id) == ["reading:fatima"])
        let byDetail = AppSearch.readingHits("bernadette", shelves: [Self.shelf])
        #expect(byDetail.map(\.id) == ["reading:lourdes"])
    }

    @Test func aShelfsTitleAnswersOnlyWhenNoReadingDoes() {
        // No reading holds "appeared": the shelf's title brings them all
        #expect(AppSearch.readingHits("appeared", shelves: [Self.shelf]).count == 2)
        // "mary" is in the shelf's title and in one reading's: the reading
        // answers alone
        #expect(AppSearch.readingHits("mary", shelves: [Self.shelf]).map(\.id) == ["reading:lourdes"])
    }

    @Test func aReadingOnAShelfPutAwayIsNotFound() throws {
        let hidden = try #require(LibraryReadings.shelves.first { ArchivedPages.hides(shelf: $0) })
        let reading = try #require(hidden.entries.first)
        let results = AppSearch.results(for: reading.title, from: .everywhere)
        let found = results.hits
        #expect(!found.contains { $0.id == "reading:\(reading.id)" })
    }

    @Test func aMeditationSetIsFoundByAuthorAndByTheLabelTheShelfShows() {
        let set = MeditationSetSummary(
            id: 9, name: "The Little Way", category: "joyful", description: nil,
            labels: ["Scriptural"], author: "St. Thérèse"
        )
        #expect(AppSearch.matches(set, needle: "therese"))
        #expect(AppSearch.matches(set, needle: "scriptural"))
        #expect(AppSearch.matches(set, needle: SearchText.needle("Gospel")))
        #expect(AppSearch.matches(set, needle: "joyful"))
        #expect(!AppSearch.matches(set, needle: "sorrowful"))
    }

    @Test func aMysteryIsFoundByItsOwnName() {
        let results = AppSearch.results(for: "coronation", from: .everywhere)
        let all = results.hits
        #expect(
            all.contains {
                if case .mystery(let m) = $0 { return m.name.contains("Coronation") }
                return false
            })
    }

    @Test func aDevotionIsFoundByItsTitle() {
        let results = AppSearch.results(for: "sorrowful", from: .everywhere)
        let all = results.hits
        #expect(all.contains { $0.id == "mysteries:sorrowful" })
    }

    // MARK: - Shaping hits of one's own

    @Test func aLeadingKindWithNothingFoundGivesWay() {
        let chant = ChantCatalog.all.first { $0.latinTitle == "Salve Regina" }!
        let results = AppSearch.shape([.chants: [.chant(chant)]], needle: "salve", origin: .prayers)
        #expect(results.hits.map(\.id) == ["chant:\(chant.id)"])
        #expect(results.kinds == [.chants])
        #expect(results.count(of: .chants) == 1)
    }

    @Test func aHitFoundOnlyInItsWordsStandsAfterANameThatAnswers() {
        let words = AppSearch.Page(id: "missal", title: "Today's Mass", matchText: "missal propers")
        let named = AppSearch.Page(id: "named", title: "The Propers", matchText: "")
        let results = AppSearch.shape([.pages: [.page(words), .page(named)]], needle: "propers", origin: .everywhere)
        #expect(results.hits.map(\.id) == ["page:named", "page:missal"])
    }

    @Test func pagesAreFoundByTitleOrWords() {
        let pages = [
            AppSearch.Page(id: "missal", title: "Today's Mass", matchText: "missal propers 1962"),
            AppSearch.Page(id: "office", title: "Hours of Prayer", matchText: "divine office breviary"),
        ]
        let results = AppSearch.results(for: "breviary", from: .everywhere, pages: pages)
        let found = results.hits
        #expect(found.map(\.id).contains("page:office"))
        #expect(!found.map(\.id).contains("page:missal"))
    }

    /// "rosary" names the Scriptural Rosary as well as Pray the Rosary,
    /// and a search once named the Scriptural Rosary first: the Rosary
    /// itself wins the tie, wherever it stands among the pages
    @Test func theRosaryItselfIsFirstForRosary() {
        let pages = [
            AppSearch.Page(id: "scripturalRosary", title: "The Scriptural Rosary", matchText: "scriptural rosary"),
            AppSearch.Page(id: "rosaryAloud", title: "No Meditation", matchText: "audio rosary holy rosary"),
            AppSearch.Page(id: AppSearch.Page.rosaryID, title: "Pray the Rosary", matchText: "rosary rosario"),
        ]
        let english = AppSearch.results(for: "rosary", from: .everywhere, pages: pages)
        #expect(english.hits.first?.id == "page:\(AppSearch.Page.rosaryID)")

        let spanish = [
            AppSearch.Page(id: "scripturalRosary", title: "El Rosario de las Escrituras", matchText: "scriptural rosary"),
            AppSearch.Page(id: AppSearch.Page.rosaryID, title: "Rezar el Rosario", matchText: "rosary rosario"),
        ]
        let rosario = AppSearch.results(for: "rosario", from: .everywhere, pages: spanish)
        #expect(rosario.hits.first?.id == "page:\(AppSearch.Page.rosaryID)")
    }

    @Test func theRosarysWaysAreTheRosaryWays() {
        for id in [AppSearch.Page.rosaryID, "scripturalRosary", "rosaryAloud"] {
            #expect(AppSearch.Page(id: id, title: "", matchText: "").isRosaryWay)
        }
        #expect(!AppSearch.Page(id: "office", title: "", matchText: "").isRosaryWay)
    }

    // MARK: - Ranking (Dec 2026)

    @Test func novenaListsTheNovenasBeforeAPageFoundByItsOtherWords() {
        // A page called Prayers answers "novena" only by its other words
        let pages = [AppSearch.Page(id: "prayerBook", title: "Prayers", matchText: "prayer book novena litany")]
        let results = AppSearch.results(for: "novena", from: .everywhere, pages: pages)
        #expect(results.sections.first?.kind == .prayers)
        #expect(results.kinds.contains(.pages))
    }

    @Test func anOrdersTwinPrayerIsNotListedAgain() {
        // "angelus" found the Angelus as an order of prayer and as a prayer.
        // A day outside Eastertide, when the order is the Queen of Heaven
        let day = Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 15))!
        let results = AppSearch.results(for: "angelus", from: .prayers, on: day)
        let named = results.hits.filter {
            $0.kind == .prayers && SearchText.fold($0.names(on: results.date).first ?? "") == "the angelus"
        }
        #expect(named.count == 1, "listed: \(named.map(\.id))")
    }

    @Test func oneLetterFindsOnlyWordsBeginningWithIt() {
        let one = AppSearch.results(for: "m", from: .everywhere)
        let all = one.hits
        #expect(!all.isEmpty)
        for hit in all {
            #expect(AppSearch.closenessOfBest(hit, to: "m", on: one.date) >= .wordStart, "\(hit.id)")
        }
    }

    @Test func bothMelodiesOfAChantStand() {
        let results = AppSearch.results(for: "salve", from: .chant)
        #expect(results.hits.filter { $0.id.hasPrefix("chant:salve_regina") }.count >= 2)
    }

    @Test func setsArrivingLateFollowWhatIsAlreadyListed() {
        let page = AppSearch.Hit.page(AppSearch.Page(id: "p", title: "A page", matchText: ""))
        let chant = AppSearch.Hit.chant(ChantCatalog.all.first { $0.latinTitle == "Salve Regina" }!)
        let shown = AppSearch.Results(hits: [chant])
        let all = AppSearch.Results(hits: [page, chant])
        #expect(all.settled(over: shown).hits.map(\.id) == [chant.id, page.id])
        // Nothing listed yet: the found order stands
        #expect(all.settled(over: .empty).hits.map(\.id) == [page.id, chant.id])
    }

    @Test func theSectionsHoldEveryHitOnce() {
        for origin in [AppSearch.Origin.everywhere, .prayers, .chant] {
            let results = AppSearch.results(for: "salve", from: origin)
            #expect(results.sections.map(\.kind) == results.kinds)
            #expect(results.sections.flatMap(\.hits).count == results.hits.count)
            #expect(Set(results.sections.map(\.kind)).count == results.sections.count)
        }
    }

    @Test func aKindFoundAloneStaysWholeWhenTheSetsArrive() {
        let prayers = PrayerBook.search("mary").prefix(6).map { AppSearch.Hit.prayer($0) }
        let alone = AppSearch.Results(hits: prayers)
        #expect(alone.onlyKind == .prayers)
        let withAPage = AppSearch.Results(hits: prayers + [.page(AppSearch.Page(id: "missal", title: "Mary", matchText: ""))])
        #expect(withAPage.onlyKind == nil)
        #expect(AppSearch.Results.empty.onlyKind == nil)
    }

    // MARK: - The rows

    @Test func everyRowHangsAPaintingTheAppHas() {
        let pages = ["missal", "office", "prayerBook", "chantLibrary", "spiritualReading", "trueDevotion",
                     "devotionSummary", "scripture", "carloAcutis", "prayerRecord", "journal", "unknown"]
            .map { AppSearch.Page(id: $0, title: "mary \($0)", matchText: "") }
        for word in ["mary", "salve", "rosary", "sorrowful", "mass"] {
            let results = AppSearch.results(for: word, from: .everywhere, pages: pages)
            for hit in results.hits {
                #expect(PaintingSource.exists(AppSearchPicture(of: hit, on: results.date).name), "\(hit.id)")
            }
        }
    }

    // MARK: - Recent searches

    @Test func aRecentSearchLeadsAndIsKeptOnce() {
        var recents = SearchRecents.adding("salve", to: [])
        recents = SearchRecents.adding("memorare", to: recents)
        recents = SearchRecents.adding("  Salve ", to: recents)
        #expect(recents == ["Salve", "memorare"])
        #expect(SearchRecents.adding("   ", to: recents) == recents)
    }

    @Test func recentSearchesKeepOnlyTheLatest() {
        var recents: [String] = []
        for word in ["a1", "a2", "a3", "a4", "a5", "a6", "a7", "a8"] {
            recents = SearchRecents.adding(word, to: recents)
        }
        #expect(recents.count == SearchRecents.limit)
        #expect(recents.first == "a8")
        #expect(!recents.contains("a1"))
    }

    @Test func everySuggestionFindsSomething() {
        for origin in [AppSearch.Origin.prayers, .chant] {
            #expect(!origin.suggestions.isEmpty)
            for words in origin.suggestions {
                #expect(!AppSearch.results(for: words, from: origin).isEmpty, "\(words) found nothing")
            }
        }
    }

    @Test func emptyWordsFindNothing() {
        #expect(AppSearch.results(for: "   ", from: .chant).isEmpty)
    }
}
