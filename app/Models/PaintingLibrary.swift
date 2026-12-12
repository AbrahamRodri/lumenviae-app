//
//  PaintingLibrary.swift
//  Lumen Viae
//
//  The paintings as the server keeps them: every painting by the name of
//  the copy the app carries, and which of them a prayer, a topic, a chant
//  or a mystery is shown with (`GET /api/v2/paintings`, edited on the
//  console's Images page), and the mysteries' own pictures
//  (`GET /api/v2/rosary-content`).
//
//  The app carries every painting it was released with, so this only ever
//  lays changes over them: a picture whose address names the very file the
//  app carries is not fetched, one that differs is kept on the phone by
//  `PaintingAssetStore`, and whatever the server does not list, or whose
//  file is not here yet, stays as the app has it.
//
//  Read once, as the Prayer Book is: a change that arrives while the app
//  is open is kept, and shown from the next launch.
//

import Foundation
import SwiftUI
import UIKit

// MARK: - Documents

/// A picture on the server and its framing
nonisolated struct ServerArtwork: Codable, Sendable, Equatable {
    let url: String
    var focalX: Double?
    var focalY: Double?
    var attribution: ArtworkAttribution?

    enum CodingKeys: String, CodingKey {
        case url, attribution
        case focalX = "focal_x"
        case focalY = "focal_y"
    }

    var focal: UnitPoint { UnitPoint(x: focalX ?? 0.5, y: focalY ?? 0.5) }
}

/// `GET /api/v2/paintings`
nonisolated struct PaintingLibraryDocument: LibraryDocument {

    struct Painting: Codable, Sendable, Equatable {
        let name: String
        let artwork: ServerArtwork
    }

    struct Assignment: Codable, Sendable, Equatable {
        /// `<kind>:<id>`: `prayer:memorare`, `mystery:joyful_1`
        let subject: String
        let painting: String
        var focalX: Double?
        var focalY: Double?
        var caption: String?

        enum CodingKeys: String, CodingKey {
            case subject, painting, caption
            case focalX = "focal_x"
            case focalY = "focal_y"
        }

        /// Nil: the painting's own framing
        var focal: UnitPoint? {
            guard let focalX, let focalY else { return nil }
            return UnitPoint(x: focalX, y: focalY)
        }
    }

    var version: String?
    var updatedAt: String?
    var paintings: [Painting]
    var assignments: [Assignment]

    enum CodingKeys: String, CodingKey {
        case version, paintings, assignments
        case updatedAt = "updated_at"
    }

    /// Empty is a good answer: a library nobody has filled yet
    var problem: String? {
        guard Set(paintings.map(\.name)).count == paintings.count else { return "a painting twice" }
        guard Set(assignments.map(\.subject)).count == assignments.count else { return "a subject twice" }
        return nil
    }
}

/// The mysteries of `GET /api/v2/rosary-content`
nonisolated struct RosaryMysteriesDocument: LibraryDocument {

    struct Entry: Codable, Sendable, Equatable {
        /// "<category>_<order>", as `MysteryData`'s fruits are keyed
        let key: String
        var name: String?
        var scriptureReference: String?
        var description: String?
        var fruit: String?
        var artwork: ServerArtwork?

        enum CodingKeys: String, CodingKey {
            case key, name, description, fruit, artwork
            case scriptureReference = "scripture_reference"
        }
    }

    var version: String?
    var updatedAt: String?
    var mysteries: [Entry]

    enum CodingKeys: String, CodingKey {
        case version, mysteries
        case updatedAt = "updated_at"
    }

    var problem: String? {
        guard !mysteries.isEmpty else { return "empty" }
        guard Set(mysteries.map(\.key)).count == mysteries.count else { return "a mystery twice" }
        return nil
    }

    var byKey: [String: Entry] {
        Dictionary(mysteries.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
    }
}

// MARK: - PaintingFile

/// A picture to keep on the phone, under the painting's name and the hash
/// in its address, so a new picture is a new file beside the old one
nonisolated struct PaintingFile: Hashable, Sendable {
    let name: String
    let url: URL
    /// The address's last part without its extension: the first sixteen
    /// hex digits of the file's SHA-256
    let digest: String

    /// Nil for a name that is not a plain one, or an address that is not
    /// https: neither is ever fetched, nor made into a file's name
    init?(name: String, artwork: ServerArtwork) {
        guard Self.isPlain(name), LibraryContent.isHTTPS(artwork.url), let url = URL(string: artwork.url) else {
            return nil
        }
        let digest = url.deletingPathExtension().lastPathComponent
        guard Self.isPlain(digest) else { return nil }
        self.name = name
        self.url = url
        self.digest = digest
    }

    var localName: String { "\(name)\(Self.separator)\(digest).jpg" }

    static let separator = "~"

    static func isPlain(_ string: String) -> Bool {
        !string.isEmpty && string.count <= 120
            && string.unicodeScalars.allSatisfy { scalar in
                ("a"..."z").contains(scalar) || ("0"..."9").contains(scalar) || scalar == "_" || scalar == "-"
            }
    }

    /// The painting a kept file is of
    static func name(ofFile file: String) -> String? {
        let parts = file.components(separatedBy: separator)
        return parts.count == 2 ? parts[0] : nil
    }
}

// MARK: - PaintingLibrary

/// What the server changes about the app's paintings, as this launch
/// shows them
nonisolated struct PaintingLibrary: Sendable {

    /// The painting, where it is cut and what it is called, in one place
    struct Placed: Equatable {
        let name: String
        let focal: UnitPoint
        let caption: String
    }

    private let paintings: [String: ServerArtwork]
    private let assignments: [String: PaintingLibraryDocument.Assignment]
    /// The pictures drawn from the phone's kept files, by painting
    private let files: [String: URL]
    /// Every file either document asks the phone to keep
    let wanted: [PaintingFile]
    private let carries: @Sendable (String) -> Bool

    static let none = PaintingLibrary()

    /// As this launch read it, and the same until the app closes. The
    /// tests read the app's own paintings alone.
    static let current: PaintingLibrary = {
        guard !LibraryContent.hostsTests else { return none }
        return read()
    }()

    /// As the documents and files on the phone stand now
    static func read() -> PaintingLibrary {
        PaintingLibrary(
            library: LibraryContent.paintingStore.current(),
            mysteries: LibraryContent.mysteriesStore.current(),
            directory: PaintingAssetStore.defaultDirectory)
    }

    init(
        library: PaintingLibraryDocument? = nil,
        mysteries: RosaryMysteriesDocument? = nil,
        directory: URL? = nil,
        bundled: [String: String] = BundledPaintings.digests,
        carries: @escaping @Sendable (String) -> Bool = { UIImage(named: $0) != nil }
    ) {
        var paintings: [String: ServerArtwork] = [:]
        for painting in library?.paintings ?? [] { paintings[painting.name] = painting.artwork }
        // A mystery's own picture, given it on the console's Mysteries
        // page, is a painting under a name of its own
        for mystery in mysteries?.mysteries ?? [] {
            guard let artwork = mystery.artwork else { continue }
            paintings[Self.ownPainting(ofMystery: mystery.key)] = artwork
        }
        self.paintings = paintings
        assignments = Dictionary(
            (library?.assignments ?? []).map { ($0.subject, $0) }, uniquingKeysWith: { first, _ in first })
        self.carries = carries

        let kept = directory.map(PaintingAssetStore.files(in:)) ?? [:]
        var files: [String: URL] = [:]
        var wanted: [PaintingFile] = []
        for (name, artwork) in paintings {
            // The very file the app carries needs no second copy
            guard let file = PaintingFile(name: name, artwork: artwork), bundled[name] != file.digest else { continue }
            wanted.append(file)
            guard let directory, let mine = kept[name] else { continue }
            // The newest, or until it is here the one before it
            if let shown = mine.contains(file.localName) ? file.localName : mine.first {
                files[name] = directory.appendingPathComponent(shown)
            }
        }
        self.files = files
        self.wanted = wanted.sorted { $0.name < $1.name }
    }

    static func ownPainting(ofMystery key: String) -> String { "mystery_art_\(key)" }

    /// The file a painting is drawn from when it is not the app's own copy
    func file(for name: String) -> URL? { files[name] }

    /// Whether the app can draw it at all
    func canShow(_ name: String) -> Bool { files[name] != nil || carries(name) }

    /// The server's framing of a painting whose picture is not the app's
    /// copy: the app's own was chosen for the canvas it carries
    func focal(ofChanged name: String) -> UnitPoint? {
        files[name] == nil ? nil : paintings[name]?.focal
    }

    /// The painting the server hangs over the first of `subjects` it
    /// names, if the app can show it
    func painting(for subjects: String...) -> String? {
        subjects.lazy.compactMap { assignments[$0]?.painting }.first(where: canShow)
    }

    /// The painting over `subject`: the server's choice, its framing and
    /// its name, over the app's own
    func placed(_ subject: String, own: Placed) -> Placed {
        guard let choice = assignments[subject], canShow(choice.painting) else {
            return Placed(name: own.name, focal: focal(ofChanged: own.name) ?? own.focal, caption: own.caption)
        }
        let same = choice.painting == own.name
        let artwork = paintings[choice.painting]
        return Placed(
            name: choice.painting,
            focal: choice.focal ?? (same ? focal(ofChanged: own.name) ?? own.focal : artwork?.focal ?? .center),
            caption: choice.caption ?? (same ? own.caption : artwork?.attribution?.title ?? own.caption))
    }

    /// A mystery's painting: its own picture, else the library's choice
    /// for it, else the app's
    func painting(ofMystery key: String, own: String) -> String {
        let given = Self.ownPainting(ofMystery: key)
        if files[given] != nil { return given }
        return painting(for: "mystery:\(key)") ?? own
    }
}
