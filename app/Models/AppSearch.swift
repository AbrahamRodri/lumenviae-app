//
//  AppSearch.swift
//  Lumen Viae
//
//  The one search the app has. Explore's field, the Prayers page's glass
//  and the Chant page's glass all open it; what differs is only where it
//  was opened from (`AppSearch.Origin`), which decides the kind whose
//  section stands first.
//
//  The page it builds is a section per kind, the page's own kind first and
//  the rest by how closely their names answer the words, and within each
//  the closest names first. Every hit is the same row (Jan 2027); a
//  best-match card and chips stood over the sections until then.
//
//  Everything here is found on the device. Prayers, chants, mysteries
//  and readings are bundled, so a search in a chapel with no signal
//  finds them; the meditation sets are the server's, fetched by the page
//  and handed in. The finding itself is each area's own
//  (`PrayerBook.search`, `PrayerBook.searchOrders`, `ChantCatalog.search`);
//  this file only gathers and orders.
//

import Foundation

enum AppSearch {

    /// Where the search was opened from
    enum Origin: Hashable {
        /// Home's glass and Explore: no kind leads
        case everywhere
        case prayers
        case chant

        /// The kind whose section stands first, if any
        var leadingKind: Kind? {
            switch self {
            case .everywhere: return nil
            case .prayers: return .prayers
            case .chant: return .chants
            }
        }
    }

    /// The kinds of thing the search finds, in the order they stand among
    /// names that answer equally when no kind leads
    enum Kind: String, CaseIterable, Identifiable {
        case mysteries
        case pages
        case readings
        case prayers
        case chants
        case meditations

        var id: String { rawValue }

        /// The section's heading
        var title: String {
            switch self {
            case .mysteries: return String(localized: "Rosary Mysteries", comment: "Search results: the heading of a section of results")
            case .pages: return String(localized: "Pages", comment: "Search results: the heading of a section of results")
            case .readings: return String(localized: "Readings", comment: "Search results: the heading of a section of results")
            case .prayers: return String(localized: "Prayers", comment: "Search results: the heading of a section of results")
            case .chants: return String(localized: "Chants", comment: "Search results: the heading of a section of results")
            case .meditations: return String(localized: "Meditations", comment: "Search results: the heading of a section of results")
            }
        }
    }

    /// A door of the app found by name (the Missal, How to Pray…). The
    /// page knows what each opens; the search knows only its words.
    struct Page: Hashable {
        let id: String
        let title: String
        let matchText: String

        /// The Rosary's own door (Pray the Rosary), which wins a tie with
        /// any other hit, so "rosary" finds the Rosary before the
        /// Scriptural Rosary
        static let rosaryID = "rosary"

        /// The doors that are ways of praying the Rosary: their row hangs
        /// today's mysteries' painting, as Home's arch does
        static let rosaryWayIDs: Set<String> = [rosaryID, "scripturalRosary", "rosaryAloud"]

        var isRosaryWay: Bool { Self.rosaryWayIDs.contains(id) }
    }

    /// One thing found
    enum Hit: Identifiable {
        case mysteries(MysteryCategory)
        case mystery(Mystery)
        case page(Page)
        case reading(shelf: ReadingShelf, reading: LibraryReading)
        case topic(PrayerBookChapter)
        case order(PrayerOrder)
        case prayer(BookPrayer)
        case chant(Chant)
        case meditationSet(MeditationSetSummary)

        var id: String {
            switch self {
            case .mysteries(let category): return "mysteries:\(category.rawValue)"
            case .mystery(let mystery): return "mystery:\(mystery.category):\(mystery.order)"
            case .page(let page): return "page:\(page.id)"
            case .reading(_, let reading): return "reading:\(reading.id)"
            case .topic(let chapter): return "topic:\(chapter.id)"
            case .order(let order): return "order:\(order.id)"
            case .prayer(let prayer): return "prayer:\(prayer.id)"
            case .chant(let chant): return "chant:\(chant.id)"
            case .meditationSet(let summary): return "set:\(summary.id)"
            }
        }

        /// The Rosary's own door
        var isTheRosary: Bool {
            if case .page(let page) = self { return page.id == Page.rosaryID }
            return false
        }

        var kind: Kind {
            switch self {
            case .mysteries, .mystery: return .mysteries
            case .page: return .pages
            case .reading: return .readings
            case .topic, .order, .prayer: return .prayers
            case .chant: return .chants
            case .meditationSet: return .meditations
            }
        }

        /// The names it is known by on a day, for judging how well it
        /// matches: an order of prayer goes by its day's name
        func names(on date: Date) -> [String] {
            switch self {
            case .mysteries(let category): return [category.devotionTitle]
            case .mystery(let mystery): return [mystery.name]
            case .page(let page): return [page.title]
            case .reading(_, let reading): return [reading.title]
            case .topic(let chapter): return [chapter.topic, chapter.title]
            case .order(let order): return [order.title(on: date), order.latinTitle]
            case .prayer(let prayer): return [prayer.listTitle, prayer.title] + [prayer.latinTitle].compactMap { $0 }
            case .chant(let chant): return [chant.latinTitle, chant.englishTitle]
            case .meditationSet(let summary): return [summary.name]
            }
        }
    }

    struct Section: Identifiable {
        let kind: Kind
        let hits: [Hit]
        var id: Kind { kind }
    }

    struct Results {
        /// Everything found, the closest name first
        let hits: [Hit]
        /// The day the search was made for, whose names its orders of
        /// prayer are drawn with
        var date = Date()

        /// Nothing searched for, or nothing found
        static let empty = Results(hits: [])

        var isEmpty: Bool { hits.isEmpty }

        /// The kind the search was opened from, whose section leads
        var leadingKind: Kind? = nil

        /// The kinds found: the leading one, then each as the list, closest
        /// name first, comes to it
        var kinds: [Kind] {
            var seen = Set<Kind>()
            let met = hits.map(\.kind).filter { seen.insert($0).inserted }
            guard let leadingKind, met.contains(leadingKind) else { return met }
            return [leadingKind] + met.filter { $0 != leadingKind }
        }

        /// A section per kind
        var sections: [Section] {
            let byKind = Dictionary(grouping: hits, by: \.kind)
            return kinds.map { Section(kind: $0, hits: byKind[$0] ?? []) }
        }

        /// The kind found when there is no other, which is listed whole
        var onlyKind: Kind? { kinds.count == 1 ? kinds.first : nil }

        func count(of kind: Kind) -> Int {
            hits.filter { $0.kind == kind }.count
        }

        /// These results laid over a list already on the page: what stood
        /// there keeps its place and what is new follows it. The
        /// meditation sets come from the server a moment after the rest,
        /// and put in their own places they moved the rows under a finger.
        func settled(over shown: Results) -> Results {
            let found = Set(hits.map(\.id))
            let kept = shown.hits.filter { found.contains($0.id) }
            let keptIDs = Set(kept.map(\.id))
            return Results(hits: kept + hits.filter { !keptIDs.contains($0.id) }, date: date, leadingKind: leadingKind)
        }
    }

    // MARK: - Searching

    /// Everything the words find, shaped for where the search began.
    /// `sets` are the meditation sets the page has fetched; `pages` the
    /// app's doors it can open; `shelves` the reading shelves not put
    /// away; `date` the day whose names the orders of prayer go by
    /// (Queen of Heaven for the Angelus in Eastertide).
    static func results(
        for query: String,
        from origin: Origin,
        sets: [MeditationSetSummary] = [],
        pages: [Page] = [],
        shelves: [ReadingShelf] = defaultShelves,
        on date: Date = Date()
    ) -> Results {
        let needle = SearchText.needle(query)
        guard !needle.isEmpty else { return .empty }

        var found: [Kind: [Hit]] = [:]
        found[.mysteries] = mysteryHits(needle)
        found[.pages] = pages.filter { SearchText.fold("\($0.title) \($0.matchText)").contains(needle) }.map(Hit.page)
        found[.readings] = readingHits(needle, shelves: shelves)
        // A topic the words name (Prayers to Mary), then an order of
        // prayer (Visiting Jesus in Church), then the prayers, as the
        // Prayers page once set its own search
        found[.prayers] =
            PrayerBook.topics(matching: needle).prefix(2).map(Hit.topic)
            + orderHits(needle, on: date).prefix(3).map(Hit.order)
            + PrayerBook.search(needle).map(Hit.prayer)
        found[.chants] = chantHits(needle)
        found[.meditations] = sets.filter { matches($0, needle: needle) }.map(Hit.meditationSet)

        // One letter is the start of a word, not a search: "m" once listed
        // every name with an m anywhere in it, some 150 things. Until a
        // second letter, only names with a word beginning with it answer.
        if needle.count == 1 {
            found = found.mapValues { hits in
                hits.filter { closenessOfBest($0, to: needle, on: date) >= .wordStart }
            }
        }

        return shape(found, needle: needle, origin: origin, on: date)
    }

    /// The orders of prayer the words name, by the book's own search and
    /// by the name the order goes by on the day, which the book's search
    /// does not know: in Eastertide "queen of heaven" is the Angelus
    static func orderHits(_ needle: String, on date: Date) -> [PrayerOrder] {
        let searched = PrayerBook.searchOrders(needle)
        let found = Set(searched.map(\.id))
        let seasonal = PrayerBook.orders.filter { order in
            !found.contains(order.id) && SearchText.fold(order.title(on: date)).contains(needle)
        }
        return searched + seasonal
    }

    /// Chants by their names, then by the prayer they sing and by a line
    /// of what is sung, as the Chant Library's own search found them
    static func chantHits(_ needle: String) -> [Hit] {
        var seen = Set<String>()
        let byName = ChantCatalog.search(needle)
        let byPrayer = ChantSearch.chants(singingPrayerMatching: needle)
        let byWords = ChantSearch.chants(withWordsMatching: needle)
        return (byName + byPrayer + byWords)
            .filter { seen.insert($0.id).inserted }
            .map(Hit.chant)
    }

    /// One list of what was found, the closest name first. Names that
    /// answer equally stand by kind, the leading kind first, then in the
    /// kind's own order; the Rosary stands before its equals, so "rosary"
    /// finds Pray the Rosary before the Scriptural Rosary. Split from the
    /// finding so it can be tested with hits of one's own.
    static func shape(_ found: [Kind: [Hit]], needle: String, origin: Origin, on date: Date = Date()) -> Results {
        let all = withoutTwins(kindOrder(for: origin).flatMap { found[$0] ?? [] }, on: date)
        let ranked = all.enumerated()
            .map { (offset: $0.offset, hit: $0.element, closeness: closenessOfBest($0.element, to: needle, on: date)) }
            .sorted { a, b in
                if a.closeness != b.closeness { return a.closeness > b.closeness }
                if a.hit.isTheRosary != b.hit.isTheRosary { return a.hit.isTheRosary }
                return a.offset < b.offset
            }
            .map(\.hit)
        return Results(hits: ranked, date: date, leadingKind: origin.leadingKind)
    }

    /// The hits without a prayer whose name an order of prayer found
    /// beside it already has: "angelus" found the Angelus as both, one
    /// thing listed twice. Never a chant: two melodies share a name (the
    /// simple and the solemn Salve Regina) and both are wanted.
    private static func withoutTwins(_ hits: [Hit], on date: Date) -> [Hit] {
        let orders = Set(hits.compactMap { hit -> String? in
            if case .order(let order) = hit { return SearchText.fold(order.title(on: date)) }
            return nil
        })
        return hits.filter { hit in
            if case .prayer(let prayer) = hit { return !orders.contains(SearchText.fold(prayer.listTitle)) }
            return true
        }
    }

    /// The kinds' order among equals: the leading kind, then the other
    /// page's kind (Chants after Prayers, Prayers after Chants), then the
    /// rest
    static func kindOrder(for origin: Origin) -> [Kind] {
        guard let lead = origin.leadingKind else { return Kind.allCases }
        let second: Kind = lead == .prayers ? .chants : .prayers
        return [lead, second] + Kind.allCases.filter { $0 != lead && $0 != second }
    }

    // MARK: - Closeness

    /// How well a name answers the words, best first
    enum Closeness: Int, Comparable {
        case none = 0
        /// The words are somewhere in the name
        case within
        /// A word of the name begins with them
        case wordStart
        /// The name begins with them
        case start
        /// The name is the words
        case exact

        static func < (lhs: Closeness, rhs: Closeness) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    static func closeness(of name: String, to needle: String) -> Closeness {
        let name = SearchText.fold(name)
        let needle = SearchText.fold(needle)
        guard !needle.isEmpty else { return .none }
        if name == needle { return .exact }
        if name.hasPrefix(needle) { return .start }
        let words = name.split { !$0.isLetter && !$0.isNumber }
        if words.contains(where: { $0.hasPrefix(needle) }) { return .wordStart }
        return name.contains(needle) ? .within : .none
    }

    static func closenessOfBest(_ hit: Hit, to needle: String, on date: Date) -> Closeness {
        hit.names(on: date).map { closeness(of: $0, to: needle) }.max() ?? .none
    }

    // MARK: - The kinds Explore found itself
    //
    // Each takes the words already folded (`SearchText.needle`), and folds what it
    // matches them against, so "therese" finds Thérèse and "caeli" Cæli.

    /// The reading shelves search looks in: every one not put away
    static var defaultShelves: [ReadingShelf] {
        LibraryReadings.shelves.filter { !ArchivedPages.hides(shelf: $0) }
    }

    /// A devotion by its name or what it is about, and a single mystery
    /// by its name. A devotion found by name stands before its mysteries.
    /// `mysteries` are the bundled ones, but for a test.
    static func mysteryHits(_ needle: String, among mysteries: [Mystery]? = nil) -> [Hit] {
        let categories = MysteryCategory.allCases.filter {
            SearchText.fold($0.devotionTitle).contains(needle) || SearchText.fold($0.subtitle).contains(needle)
        }
        // A mystery opens its devotion's page, so one with none is no hit:
        // it was a row whose tap did nothing
        let named = (mysteries ?? MysteryCategory.allCases.flatMap { MysteryData.mysteries(for: $0) })
            .filter { $0.mysteryCategory != nil && SearchText.fold($0.name).contains(needle) }
        return categories.map(Hit.mysteries) + named.map(Hit.mystery)
    }

    /// A reading by its title or its dating line. A shelf's own title
    /// answers only when no reading does: matched as well, "carlo"
    /// listed every one of St. Carlo's readings and buried the one asked
    /// for.
    static func readingHits(_ needle: String, shelves: [ReadingShelf]) -> [Hit] {
        let shelved = shelves.flatMap { shelf in shelf.entries.map { (shelf, $0) } }
        let named = shelved.filter { SearchText.fold($0.1.title).contains(needle) || SearchText.fold($0.1.detail).contains(needle) }
        let hits = named.isEmpty ? shelved.filter { SearchText.fold($0.0.title).contains(needle) } : named
        return hits.map { Hit.reading(shelf: $0.0, reading: $0.1) }
    }

    /// A meditation set by its name, author, source (in English too, so
    /// "Liguori" still finds San Alfonso in Spanish), labels (by the word
    /// the shelf shows as well as the one the server stores) or devotion
    static func matches(_ summary: MeditationSetSummary, needle: String) -> Bool {
        let words =
            [summary.name, summary.author, summary.source,
             summary.englishName, summary.englishAuthor, summary.englishSource,
             MysteryCategory(rawValue: summary.category)?.devotionTitle]
            .compactMap { $0 }
            + (summary.labels ?? []).flatMap { [$0, MeditationLabel.displayName($0)] }
        return words.contains { SearchText.fold($0).contains(needle) }
    }
}
