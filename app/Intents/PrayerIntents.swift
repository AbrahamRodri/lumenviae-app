//
//  PrayerIntents.swift
//  Lumen Viae
//
//  What Siri and Shortcuts can ask of the app: pray today's Rosary or the
//  mysteries chosen, open a prayer from the Prayer Book, open a chant.
//  Each opens the app on one of its own `lumenviae://` links, held by
//  `AppLinkInbox` as a widget's is, so a prayer under way is never taken
//  away.
//

import AppIntents
import Foundation

/// An intent that opens one of the app's links
protocol AppLinkIntent: AppIntent {
    var link: URL { get }
}

extension AppLinkIntent {
    static var openAppWhenRun: Bool { true }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppLinkInbox.shared.receive(link)
        return .result()
    }
}

// MARK: - The Rosary

struct PrayTodaysRosaryIntent: AppLinkIntent {
    static let title: LocalizedStringResource = "Pray Today's Rosary"
    static let description = IntentDescription("Opens the day's mysteries, straight to prayer.")

    var link: URL { AppLink.prayTodaysRosary }
}

struct PrayMysteriesIntent: AppLinkIntent {
    static let title: LocalizedStringResource = "Pray the Mysteries"
    static let description = IntentDescription("Opens the mysteries you choose, straight to prayer.")

    @Parameter(title: "Mysteries")
    var mysteries: MysteriesChoice

    static var parameterSummary: some ParameterSummary { Summary("Pray \(\.$mysteries)") }

    var link: URL { AppLink.pray(mysteries.category) }
}

/// The sets of mysteries as Shortcuts lists them
enum MysteriesChoice: String, AppEnum, CaseIterable {
    case joyful, sorrowful, glorious, luminous
    case sevenSorrows = "seven_sorrows"

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Mysteries"

    static let caseDisplayRepresentations: [MysteriesChoice: DisplayRepresentation] = [
        .joyful: "Joyful Mysteries",
        .sorrowful: "Sorrowful Mysteries",
        .glorious: "Glorious Mysteries",
        .luminous: "Luminous Mysteries",
        .sevenSorrows: "Seven Sorrows of Mary",
    ]

    var category: MysteryCategory {
        switch self {
        case .joyful: return .joyful
        case .sorrowful: return .sorrowful
        case .glorious: return .glorious
        case .luminous: return .luminous
        case .sevenSorrows: return .sevenSorrows
        }
    }
}

// MARK: - A prayer

struct OpenPrayerIntent: AppLinkIntent {
    static let title: LocalizedStringResource = "Open a Prayer"
    static let description = IntentDescription("Opens a prayer from the Prayer Book.")

    @Parameter(title: "Prayer")
    var prayer: PrayerEntity

    static var parameterSummary: some ParameterSummary { Summary("Open \(\.$prayer)") }

    var link: URL { AppLink.prayer(prayer.id) }
}

/// A prayer of the Prayer Book; the reader's own prayers stay in the app
struct PrayerEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Prayer"
    static let defaultQuery = PrayerQuery()

    let id: String
    let name: String
    let secondName: String?

    var displayRepresentation: DisplayRepresentation {
        guard let secondName else { return DisplayRepresentation(title: "\(name)") }
        return DisplayRepresentation(title: "\(name)", subtitle: "\(secondName)")
    }

    init(_ prayer: BookPrayer) {
        id = prayer.id
        name = prayer.listTitle
        secondName = prayer.secondTitle ?? prayer.latinTitle
    }
}

struct PrayerQuery: EntityStringQuery {
    @MainActor
    func entities(for identifiers: [String]) async throws -> [PrayerEntity] {
        identifiers.compactMap { PrayerBook.prayers[$0] }.map(PrayerEntity.init)
    }

    @MainActor
    func entities(matching string: String) async throws -> [PrayerEntity] {
        LibraryNames.matching(string, in: LibraryNames.prayers) {
            [$0.listTitle, $0.title, $0.latinTitle, $0.secondTitle].compactMap(\.self) + $0.searchWords
        }
        .map(PrayerEntity.init)
    }

    @MainActor
    func suggestedEntities() async throws -> [PrayerEntity] {
        LibraryNames.prayers.map(PrayerEntity.init)
    }
}

// MARK: - A chant

struct OpenChantIntent: AppLinkIntent {
    static let title: LocalizedStringResource = "Open a Chant"
    static let description = IntentDescription("Opens a chant with its score.")

    @Parameter(title: "Chant")
    var chant: ChantEntity

    static var parameterSummary: some ParameterSummary { Summary("Open \(\.$chant)") }

    var link: URL { AppLink.chant(chant.id) }
}

struct ChantEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Chant"
    static let defaultQuery = ChantQuery()

    let id: String
    let name: String
    let detail: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(detail)")
    }

    init(_ chant: Chant) {
        id = chant.id
        name = chant.latinTitle
        detail = LibraryNames.detail(of: chant)
    }
}

struct ChantQuery: EntityStringQuery {
    @MainActor
    func entities(for identifiers: [String]) async throws -> [ChantEntity] {
        identifiers.compactMap { ChantCatalog.chant($0) }.map(ChantEntity.init)
    }

    @MainActor
    func entities(matching string: String) async throws -> [ChantEntity] {
        LibraryNames.matching(string, in: ChantCatalog.all) { [$0.latinTitle, $0.englishTitle] }
            .map(ChantEntity.init)
    }

    @MainActor
    func suggestedEntities() async throws -> [ChantEntity] {
        ChantCatalog.all.map(ChantEntity.init)
    }
}

// MARK: - The links

/// The app's links as Siri, Spotlight and the app icon's menu name them.
/// `AppRouter.destination(of:)` reads them.
enum AppLink {
    static let prayTodaysRosary = URL(string: "lumenviae://rosary/pray")!
    static let continueRosary = URL(string: "lumenviae://rosary/continue")!
    static let prayers = URL(string: "lumenviae://prayers")!
    static let chants = URL(string: "lumenviae://chant")!

    static func pray(_ category: MysteryCategory) -> URL { url("rosary/pray", category.rawValue) }
    static func mysteries(_ category: MysteryCategory) -> URL { url("mysteries", category.rawValue) }
    static func prayer(_ id: String) -> URL { url("prayer", id) }
    static func chant(_ id: String) -> URL { url("chant", id) }

    private static func url(_ path: String, _ id: String) -> URL {
        URL(string: "lumenviae://\(path)")!.appending(path: id)
    }
}

// MARK: - Names

/// The library's names, for Siri, Shortcuts and Spotlight
enum LibraryNames {

    /// The Prayer Book's prayers by name, the best known of Our Lady's first
    static var prayers: [BookPrayer] {
        let known = PrayerBook.bestKnownMarianIDs
        return PrayerBook.prayers.values.sorted { first, second in
            let ranks = [first, second].map { known.firstIndex(of: $0.id) ?? known.count }
            if ranks[0] != ranks[1] { return ranks[0] < ranks[1] }
            return first.listTitle.localizedCaseInsensitiveCompare(second.listTitle) == .orderedAscending
        }
    }

    /// The English name and the setting, under a chant's Latin one
    static func detail(of chant: Chant) -> String {
        [chant.englishTitle, chant.distinctSetting].compactMap(\.self).joined(separator: " · ")
    }

    /// The items one of whose names holds `words`, those that begin with
    /// them first; accents, case and æ read as every search of the app reads them
    static func matching<Item>(_ words: String, in items: [Item], names: (Item) -> [String]) -> [Item] {
        let asked = SearchText.needle(words)
        guard !asked.isEmpty else { return [] }
        let folded = items.map { (item: $0, names: names($0).map { SearchText.fold($0) }) }
        let found = folded.filter { $0.names.contains { $0.contains(asked) } }
        let leading = found.filter { $0.names.contains { $0.hasPrefix(asked) } }
        let rest = found.filter { !$0.names.contains { $0.hasPrefix(asked) } }
        return (leading + rest).map(\.item)
    }
}
