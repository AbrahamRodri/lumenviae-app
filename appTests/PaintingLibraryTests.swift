//
//  PaintingLibraryTests.swift
//  appTests
//
//  The server's paintings laid over the app's: a picture the app already
//  carries is never fetched, another is kept only when it is the file its
//  address names and shown only once it is here, a choice the app cannot
//  draw is passed over, and what the server does not mention stays the
//  app's. And the server's wording of the mysteries over the app's.
//

import CryptoKit
import Foundation
import SwiftUI
import Testing
import UIKit

@testable import app

private func temporaryDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("PaintingLibraryTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

private func digest(_ data: Data) -> String {
    String(SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined().prefix(16))
}

private func picture(_ side: CGFloat = 40, _ color: UIColor = .blue) -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    return UIGraphicsImageRenderer(size: CGSize(width: side, height: side * 2), format: format).image { context in
        color.setFill()
        context.fill(CGRect(x: 0, y: 0, width: side, height: side * 2))
    }.jpegData(compressionQuality: 0.9)!
}

private func artwork(_ name: String, _ digest: String, focal: (Double, Double)? = (0.2, 0.1)) -> ServerArtwork {
    ServerArtwork(
        url: "https://files.test/paintings/\(name)/\(digest).jpg", focalX: focal?.0, focalY: focal?.1,
        attribution: ArtworkAttribution(title: "The New One", artist: nil, year: nil, sourceUrl: nil, license: nil))
}

private func document(
    _ paintings: [(String, ServerArtwork)], _ assignments: [PaintingLibraryDocument.Assignment] = []
) -> PaintingLibraryDocument {
    PaintingLibraryDocument(
        version: "1", updatedAt: nil, paintings: paintings.map { .init(name: $0.0, artwork: $0.1) },
        assignments: assignments)
}

private let own = PaintingLibrary.Placed(name: "hour_night", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The app's")

struct PaintingLibraryTests {

    private func library(
        _ document: PaintingLibraryDocument?, mysteries: RosaryMysteriesDocument? = nil, in directory: URL? = nil
    ) -> PaintingLibrary {
        PaintingLibrary(
            library: document, mysteries: mysteries, directory: directory,
            bundled: ["hour_night": "aaaaaaaaaaaaaaaa"], carries: { ["hour_night", "hour_morning"].contains($0) })
    }

    @Test func withNothingFromTheServerEverythingIsTheApps() {
        let library = library(nil)
        #expect(library.placed("order:night", own: own) == own)
        #expect(library.painting(ofMystery: "joyful_1", own: "joyful_annunciation") == "joyful_annunciation")
        #expect(library.wanted.isEmpty)
        #expect(document([]).problem == nil, "an empty library is a good answer")
    }

    @Test func aPictureTheAppCarriesIsNeverFetched() {
        let library = library(document([("hour_night", artwork("hour_night", "aaaaaaaaaaaaaaaa"))]))
        #expect(library.wanted.isEmpty)
        #expect(library.file(for: "hour_night") == nil)
        #expect(library.placed("order:night", own: own) == own, "the app framed its own copy")
    }

    @Test func aNewPictureIsShownOnceItIsHere() throws {
        let directory = try temporaryDirectory()
        let data = picture()
        let document = document([("hour_night", artwork("hour_night", digest(data)))])
        let before = library(document, in: directory)
        let file = try #require(before.wanted.first)
        #expect(before.file(for: "hour_night") == nil)
        #expect(before.placed("order:night", own: own) == own)

        try PaintingAssetStore.keep(data, as: file, in: directory)
        let after = library(document, in: directory)
        #expect(after.file(for: "hour_night")?.lastPathComponent == file.localName)
        #expect(after.placed("order:night", own: own).focal == UnitPoint(x: 0.2, y: 0.1), "its own framing")
    }

    @Test func aChoiceIsFollowedWhereTheAppCanDrawIt() {
        let library = library(
            document(
                [("hour_morning", artwork("hour_morning", "bbbbbbbbbbbbbbbb")), ("new", artwork("new", "cccccccccccccccc"))],
                [
                    .init(subject: "order:night", painting: "hour_morning"),
                    .init(subject: "topic:day", painting: "hour_night", focalX: 0.9, focalY: 0.8, caption: "Here"),
                    .init(subject: "prayer:memorare", painting: "new"),
                ]))
        #expect(
            library.placed("order:night", own: own)
                == .init(name: "hour_morning", focal: UnitPoint(x: 0.2, y: 0.1), caption: "The New One"))
        #expect(
            library.placed("topic:day", own: own)
                == .init(name: "hour_night", focal: UnitPoint(x: 0.9, y: 0.8), caption: "Here"))
        #expect(library.placed("prayer:memorare", own: own) == own, "its file is not here yet")
    }

    @Test func aMysterysOwnPictureComesBeforeTheLibrarysChoice() throws {
        let directory = try temporaryDirectory()
        let data = picture()
        let mysteries = RosaryMysteriesDocument(
            version: "1", updatedAt: nil,
            mysteries: [.init(key: "joyful_1", artwork: artwork("mystery", digest(data)))])
        let document = document([], [.init(subject: "mystery:joyful_1", painting: "hour_morning")])
        let before = library(document, mysteries: mysteries, in: directory)
        #expect(before.painting(ofMystery: "joyful_1", own: "joyful_annunciation") == "hour_morning")

        try PaintingAssetStore.keep(data, as: try #require(before.wanted.first), in: directory)
        let after = library(document, mysteries: mysteries, in: directory)
        #expect(after.painting(ofMystery: "joyful_1", own: "joyful_annunciation") == "mystery_art_joyful_1")
        #expect(after.canShow("mystery_art_joyful_1"))
    }

    @Test func anAddressOrNameThatIsNotPlainIsNeverFetched() {
        #expect(PaintingFile(name: "../x", artwork: artwork("x", "aa")) == nil)
        #expect(PaintingFile(name: "x", artwork: ServerArtwork(url: "http://files.test/a.jpg")) == nil)
        #expect(PaintingFile(name: "x", artwork: ServerArtwork(url: "https://files.test/")) == nil)
    }

    /// The digests are written by Tools/BundledPaintings/generate.py
    @Test @MainActor func everyPaintingTheAppCarriesHasItsDigest() {
        let mysteries = MysteryCategory.allCases.flatMap { category in
            (0..<7).compactMap { Constants.mysteryImageURL(category: category.rawValue, index: $0) }
        }
        let named = Set(mysteries + PrayerBookPainting.scenes.values.map(\.asset) + ChantLibraryData.paintings.values)
        #expect(named.subtracting(BundledPaintings.digests.keys) == [])
    }

    /// The server's answer, read as the app keeps it
    @Test func theServersDocumentDecodes() throws {
        let json = """
            {"version": "1", "updated_at": "2026-12-12T00:00:00Z",
             "paintings": [{"name": "a", "artwork": {"url": "https://files.test/a/aa.jpg", "width": 1, "height": 2,
               "alt": "x", "alignment": "top", "focal_x": 0.1, "focal_y": 0.2, "variants": [],
               "attribution": {"title": "T", "artist": null, "year": null, "source_url": null, "license": "cc0"}}}],
             "assignments": [{"subject": "prayer:x", "painting": "a", "focal_x": null, "focal_y": null, "caption": null}]}
            """
        let document = try JSONDecoder().decode(PaintingLibraryDocument.self, from: Data(json.utf8))
        #expect(document.paintings.first?.artwork.focal == UnitPoint(x: 0.1, y: 0.2))
        #expect(document.assignments.first?.focal == nil)
        #expect(document.problem == nil)
    }
}

@MainActor
struct PaintingAssetStoreTests {

    private func file(_ data: Data, name: String = "hour_night") throws -> PaintingFile {
        try #require(PaintingFile(name: name, artwork: artwork(name, digest(data))))
    }

    @Test func aFileThatIsNotTheOneNamedIsNeverKept() throws {
        let directory = try temporaryDirectory()
        let wanted = try file(picture())
        #expect(throws: PaintingAssetStore.Failure.checksumMismatch) {
            try PaintingAssetStore.keep(picture(60), as: wanted, in: directory)
        }
        let words = Data("not a picture".utf8)
        #expect(throws: PaintingAssetStore.Failure.notAPicture) {
            try PaintingAssetStore.keep(words, as: try file(words), in: directory)
        }
        #expect(PaintingAssetStore.files(in: directory).isEmpty)
    }

    @Test func aVeryLargePictureIsKeptAtTheSizeTheAppDraws() throws {
        let directory = try temporaryDirectory()
        let data = picture(1500)
        let wanted = try file(data)
        try PaintingAssetStore.keep(data, as: wanted, in: directory)
        let kept = try #require(UIImage(contentsOfFile: directory.appendingPathComponent(wanted.localName).path))
        #expect(kept.size.height * kept.scale == CGFloat(PaintingAssetStore.maxSide))
    }

    @Test func anOlderPictureStaysUntilTheNewerIsHere() throws {
        let directory = try temporaryDirectory()
        let old = picture()
        let new = picture(44, .red)
        try PaintingAssetStore.keep(old, as: try file(old), in: directory)
        PaintingAssetStore.prune(keeping: [try file(new)], in: directory, showing: .none)
        #expect(PaintingAssetStore.files(in: directory)["hour_night"] == [try file(old).localName])

        try PaintingAssetStore.keep(new, as: try file(new), in: directory)
        PaintingAssetStore.prune(keeping: [try file(new)], in: directory, showing: .none)
        #expect(PaintingAssetStore.files(in: directory)["hour_night"] == [try file(new).localName])

        PaintingAssetStore.prune(keeping: [], in: directory, showing: .none)
        #expect(PaintingAssetStore.files(in: directory).isEmpty, "taken down: the app's own again")
    }

    @Test func aWidgetsCopyIsMadeAgainForANewPicture() throws {
        let directory = try temporaryDirectory()
        let folder = try temporaryDirectory()
        let data = picture()
        let document = document([("hour_night", artwork("hour_night", digest(data)))])
        WidgetSnapshotStore.copyPaintings(["hour_night"], into: folder, library: .none)
        #expect(WidgetSnapshotStore.outdated(["hour_night"], in: folder, library: .none).isEmpty)

        try PaintingAssetStore.keep(data, as: try file(data), in: directory)
        let changed = PaintingLibrary(library: document, directory: directory)
        #expect(WidgetSnapshotStore.outdated(["hour_night"], in: folder, library: changed) == ["hour_night"])
        WidgetSnapshotStore.copyPaintings(["hour_night"], into: folder, library: changed)
        #expect(WidgetSnapshotStore.outdated(["hour_night"], in: folder, library: changed).isEmpty)
        #expect(WidgetSnapshotStore.outdated(["hour_night"], in: folder, library: .none) == ["hour_night"])
    }
}

@MainActor
struct ServerMysteriesTests {

    @Test func theServersWordsAreLaidOverTheApps() {
        let laid = MysteryData.laidOver(
            MysteryData.joyful,
            server: [
                "joyful_1": .init(key: "joyful_1", name: "The Annunciation of Our Lady", description: "New words."),
                "joyful_2": .init(key: "joyful_2", name: "", scriptureReference: "Luke 1:39-45"),
                "joyful_9": .init(key: "joyful_9", name: "No such mystery"),
            ])
        #expect(laid.count == 5)
        #expect(laid[0].storedName == "The Annunciation of Our Lady")
        #expect(laid[0].description == "New words.")
        #expect(laid[0].scriptureReference == MysteryData.joyful[0].scriptureReference)
        #expect(laid[1].storedName == MysteryData.joyful[1].storedName, "an empty name is no name")
        #expect(laid[1].scriptureReference == "Luke 1:39-45")
        #expect(laid[2] == MysteryData.joyful[2])
    }
}
