//
//  KeptFolder.swift
//  Lumen Viae
//
//  The files of keeping in iCloud, all of it off the main actor: the
//  folder in the app's own iCloud Drive container (never shown in Files),
//  one file a phone, and the photos chosen for My Prayers.
//
//  A phone writes its own file and no other's, whole and coordinated, so
//  two phones never write one file and iCloud has no conflict to settle. A
//  file that is missing, cut short, from a newer version or still on its
//  way is passed over, and nothing on the phone is changed for it.
//

import CryptoKit
import Foundation

// MARK: - KeptFolder

/// Where the files are. The app's is iCloud's; a test's is a folder.
nonisolated protocol KeptFolder: Sendable {
    /// The folder, or nil with no iCloud account, or with iCloud Drive
    /// turned off for the app. May take a while: never on the main actor.
    func location() -> URL?

    /// The account signed in, as something to compare; nil with none
    var account: Data? { get }

    /// Whether the account signed in is this one, kept from before
    func isSignedIn(as known: Data) -> Bool

    /// Whether a file's newest words are on this phone
    func isHere(_ file: URL) -> Bool

    /// Asks for a file that is not
    func fetch(_ file: URL)
}

nonisolated struct ICloudKeptFolder: KeptFolder {
    static let container = "iCloud.com.lumenviae.app"

    func location() -> URL? {
        FileManager.default.url(forUbiquityContainerIdentifier: Self.container)?
            // Not in Documents, which is the part Files can show
            .appendingPathComponent("Keeping", isDirectory: true)
    }

    var account: Data? {
        FileManager.default.ubiquityIdentityToken.flatMap {
            try? NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: false)
        }
    }

    /// Compared as tokens, not as bytes: another iOS may archive one anew
    func isSignedIn(as known: Data) -> Bool {
        guard let token = FileManager.default.ubiquityIdentityToken as? NSObject,
            let reader = try? NSKeyedUnarchiver(forReadingFrom: known)
        else { return false }
        reader.requiresSecureCoding = false
        return token.isEqual(reader.decodeObject(forKey: NSKeyedArchiveRootObjectKey))
    }

    func isHere(_ file: URL) -> Bool {
        let status = try? file.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey])
            .ubiquitousItemDownloadingStatus
        // Nil for a file iCloud has not taken up yet: written here
        return status == nil ? FileManager.default.fileExists(atPath: file.path) : status == .current
    }

    func fetch(_ file: URL) {
        try? FileManager.default.startDownloadingUbiquitousItem(at: file)
    }
}

// MARK: - KeptFiles

/// What was found in the folder
nonisolated struct KeptFound: Sendable {
    var ledger: KeptLedger?
    /// Every phone's file that could be read, this one's own among them
    var files: [KeptFile] = []
    /// Files passed over: on their way, broken, or a newer version's
    var waiting = 0
    var broken = 0
    var newer = 0
}

nonisolated enum KeptFiles {

    static let photosFolder = "Photos"

    static func fileName(of device: UUID) -> String { device.uuidString + ".json" }

    /// Reads the ledger and every phone's file; nil with no iCloud
    @concurrent
    static func read(from folder: any KeptFolder, ledger: URL) async -> KeptFound? {
        guard let place = folder.location() else { return nil }
        var found = KeptFound(ledger: readLedger(at: ledger))
        for file in phoneFiles(in: place) {
            guard folder.isHere(file) else {
                folder.fetch(file)
                found.waiting += 1
                continue
            }
            guard let data = coordinatedRead(file) else {
                found.broken += 1
                continue
            }
            do throws(KeptFile.Unreadable) {
                found.files.append(try KeptFile(reading: data))
            } catch {
                if error == .newer { found.newer += 1 } else { found.broken += 1 }
            }
        }
        return found
    }

    /// Writes this phone's file if it has changed, and then the ledger.
    /// Says whether both are safely down.
    @concurrent
    static func write(_ ledger: KeptLedger, to folder: any KeptFolder, ledger url: URL) async -> Bool {
        guard let place = folder.location() else { return false }
        var ledger = ledger
        let own = place.appendingPathComponent(fileName(of: ledger.device))
        var isWritten = true
        if let data = try? KeptFile(device: ledger.device, records: Array(ledger.records.values)).data() {
            let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            if digest != ledger.written || !isListed(own) {
                isWritten = coordinatedWrite(data, to: own)
                if isWritten { ledger.written = digest }
            }
        }
        return saveLedger(ledger, at: url) && isWritten
    }

    /// Takes this phone's file out of iCloud, and the photos with it when
    /// no other phone's file is left to name them
    @concurrent
    static func remove(_ device: UUID, from folder: any KeptFolder) async {
        guard let place = folder.location() else { return }
        coordinatedRemove(place.appendingPathComponent(fileName(of: device)))
        if phoneFiles(in: place).isEmpty {
            coordinatedRemove(place.appendingPathComponent(photosFolder, isDirectory: true))
        }
    }

    // MARK: The ledger

    static func readLedger(at url: URL) -> KeptLedger? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(KeptLedger.self, from: $0) }
    }

    @discardableResult
    static func saveLedger(_ ledger: KeptLedger, at url: URL) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(ledger)
                .write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return true
        } catch {
            return false
        }
    }

    // MARK: Photos

    /// Brings the photos My Prayers hangs from iCloud, sends the ones
    /// iCloud lacks, and takes away those no prayer hangs any more. A photo
    /// has a name of its own and is never changed, so it is only ever
    /// copied whole. Returns the names that came.
    @concurrent
    static func exchangePhotos(
        named names: Set<String>, in photos: URL, with folder: any KeptFolder, removingOthers: Bool
    ) async -> Set<String> {
        guard let place = folder.location()?.appendingPathComponent(photosFolder, isDirectory: true) else { return [] }
        let files = FileManager.default
        var came: Set<String> = []
        var kept: Set<String> = []
        for name in names {
            guard let here = UserPhotoStore.url(for: name, in: photos) else { continue }
            let there = place.appendingPathComponent(here.lastPathComponent)
            kept.insert(here.lastPathComponent)
            let isHere = files.fileExists(atPath: here.path)
            if isHere, !isListed(there) {
                if let data = try? Data(contentsOf: here) { coordinatedWrite(data, to: there) }
            } else if !isHere, isListed(there) {
                guard folder.isHere(there) else {
                    folder.fetch(there)
                    continue
                }
                guard let data = coordinatedRead(there) else { continue }
                try? files.createDirectory(at: photos, withIntermediateDirectories: true)
                if (try? data.write(to: here, options: .atomic)) != nil { came.insert(name) }
            }
        }
        if removingOthers {
            for file in listed(in: place) where file.pathExtension == "jpg" && !kept.contains(file.lastPathComponent) {
                coordinatedRemove(file)
            }
        }
        return came
    }

    // MARK: Listing

    static func phoneFiles(in place: URL) -> [URL] {
        listed(in: place)
            .filter { $0.pathExtension == "json" && UUID(uuidString: $0.deletingPathExtension().lastPathComponent) != nil }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// The files by their own names. One still on its way stands on an
    /// older iOS under a stand-in's name, ".<name>.icloud".
    private static func listed(in place: URL) -> [URL] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: place.path)) ?? []
        return Set(names.map { name in
            name.hasPrefix(".") && name.hasSuffix(".icloud") ? String(name.dropFirst().dropLast(7)) : name
        }).map { place.appendingPathComponent($0) }
    }

    private static func isListed(_ file: URL) -> Bool {
        let stand = file.deletingLastPathComponent().appendingPathComponent(".\(file.lastPathComponent).icloud")
        return FileManager.default.fileExists(atPath: file.path) || FileManager.default.fileExists(atPath: stand.path)
    }

    // MARK: Coordinated

    private static func coordinatedRead(_ file: URL) -> Data? {
        var data: Data?
        NSFileCoordinator().coordinate(readingItemAt: file, options: [], error: nil) { url in
            data = try? Data(contentsOf: url)
        }
        return data
    }

    @discardableResult
    private static func coordinatedWrite(_ data: Data, to file: URL) -> Bool {
        var isWritten = false
        try? FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        NSFileCoordinator().coordinate(writingItemAt: file, options: .forReplacing, error: nil) { url in
            isWritten = (try? data.write(to: url, options: .atomic)) != nil
        }
        return isWritten
    }

    private static func coordinatedRemove(_ file: URL) {
        NSFileCoordinator().coordinate(writingItemAt: file, options: .forDeleting, error: nil) { url in
            try? FileManager.default.removeItem(at: url)
        }
    }
}
