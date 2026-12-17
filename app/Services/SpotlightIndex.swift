//
//  SpotlightIndex.swift
//  Lumen Viae
//
//  The phone's own search finds the app's prayers, chants and mysteries,
//  each opening its page. What is indexed is kept by the system from one
//  launch to the next; it is written again only when the library, the
//  paintings, the app or its language has changed (`fingerprint`). The
//  reader's own prayers and journal are never given to it.
//

import CoreSpotlight
import Foundation
import UIKit
import UniformTypeIdentifiers

enum SpotlightIndex {

    /// One thing the search can find. Its link is its identifier, so a tap
    /// on it is opened as any other link.
    nonisolated struct Entry: Equatable, Sendable {
        let link: URL
        let title: String
        let detail: String
        /// Other names it is asked for by
        var otherNames: [String] = []
        let painting: String
    }

    nonisolated private static let name = "library"

    /// Raised when what an entry says is changed in the code
    private static let format = 1

    /// What the index was written from; the same, and it stands
    static var fingerprint: String {
        [
            "\(format)", AppLanguage.code,
            Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String,
            LibraryContent.prayerBook.version, LibraryContent.chantLibrary.version,
            LibraryContent.paintingStore.current()?.version,
        ]
        .map { $0 ?? "" }.joined(separator: "|")
    }

    // MARK: - What is found

    static var entries: [Entry] {
        let prayers = LibraryNames.prayers.map { prayer in
            let second = prayer.secondTitle ?? prayer.latinTitle
            return Entry(
                link: AppLink.prayer(prayer.id), title: prayer.listTitle,
                detail: second ?? String(localized: "Prayer", comment: "Search, the best match card: small capitals saying what kind of thing the match is"),
                otherNames: [prayer.title, prayer.latinTitle, prayer.secondTitle].compactMap(\.self) + prayer.searchWords,
                painting: PrayerBookPainting.prayer(prayer.id).resolvedAsset)
        }
        let chants = ChantCatalog.all.map { chant in
            Entry(
                link: AppLink.chant(chant.id), title: chant.latinTitle,
                // Said to be one: the Memorare is a prayer and a chant
                detail: "\(String(localized: "Chant")) · \(LibraryNames.detail(of: chant))",
                otherNames: [chant.englishTitle],
                painting: ChantCatalog.painting(for: chant))
        }
        let sets = MysteryCategory.allCategories.map { category in
            Entry(
                link: AppLink.mysteries(category), title: category.devotionTitleWithArticle, detail: category.subtitle,
                otherNames: [category.devotionTitle, String(localized: "The Rosary")],
                painting: category.cardImageName)
        }
        let mysteries = MysteryCategory.allCategories.flatMap { category in
            MysteryData.mysteries(for: category).enumerated().map { index, mystery in
                Entry(
                    // Its set's page; the number only tells the five apart
                    link: URL(string: "\(AppLink.mysteries(category).absoluteString)#\(index + 1)")!,
                    title: mystery.name, detail: category.mysteryLabel(ordinal: index + 1),
                    painting: Constants.mysteryImageURL(category: category.rawValue, index: index)
                        ?? category.cardImageName)
            }
        }
        return prayers + chants + sets + mysteries
    }

    /// The link of the thing tapped in the phone's search
    static func link(from activity: NSUserActivity) -> URL? {
        (activity.userInfo?[CSSearchableItemActivityIdentifier] as? String).flatMap(URL.init(string:))
    }

    // MARK: - Writing it

    /// Writes the index again if what it was written from has changed.
    /// Asked once a launch: the app reads a newer library at its next one.
    static func refreshIfChanged() async {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        let wanted = Data(fingerprint.utf8)
        guard await lastState() != wanted else { return }
        await write(entries, state: wanted)
    }

    @concurrent
    nonisolated private static func lastState() async -> Data? {
        try? await CSSearchableIndex(name: name).fetchLastClientState()
    }

    @concurrent
    nonisolated private static func write(_ entries: [Entry], state: Data) async {
        let index = CSSearchableIndex(name: name)
        let paintings = paintings(Set(entries.map(\.painting)))
        do {
            // What has left the library leaves the search with it
            try await index.deleteAllSearchableItems()
            index.beginBatch()
            try await index.indexSearchableItems(entries.map { item($0, thumbnail: paintings[$0.painting]) })
            // Last, so an index cut short is written again
            try await index.endBatch(withClientState: state)
        } catch {
            // Left as it was read: the next launch tries again
        }
    }

    nonisolated static func item(_ entry: Entry, thumbnail: Data?) -> CSSearchableItem {
        let attributes = CSSearchableItemAttributeSet(contentType: .text)
        attributes.title = entry.title
        attributes.contentDescription = entry.detail
        attributes.alternateNames = entry.otherNames
        attributes.keywords = entry.otherNames
        attributes.thumbnailData = thumbnail
        let item = CSSearchableItem(
            uniqueIdentifier: entry.link.absoluteString, domainIdentifier: entry.link.host(), attributeSet: attributes)
        // The system forgets an item after a month unless told otherwise
        item.expirationDate = .distantFuture
        return item
    }

    /// Each painting small, by name
    nonisolated private static func paintings(_ names: Set<String>) -> [String: Data] {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("spotlight-paintings")
        defer { try? FileManager.default.removeItem(at: folder) }
        WidgetSnapshotStore.copyPaintings(names, into: folder, longestSide: 240)
        return names.reduce(into: [:]) { found, name in
            found[name] = try? Data(contentsOf: folder.appendingPathComponent("\(name).jpg"))
        }
    }
}
