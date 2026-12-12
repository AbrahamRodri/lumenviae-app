//
//  PaintingAssetStore.swift
//  Lumen Viae
//
//  The server's paintings that differ from the app's own, kept on the
//  phone in Application Support/Paintings, out of its backup, as the
//  chants' files are (`ChantAssetStore`). They come down by themselves on
//  Wi-Fi, and on any network when the reader asks for everything
//  (Settings, Save for Offline). Until one is here, and for good with no
//  signal, the app shows the painting it carries.
//

import CryptoKit
import Foundation
import ImageIO
import UIKit

@MainActor
final class PaintingAssetStore {

    static let shared = PaintingAssetStore()

    nonisolated static let defaultDirectory: URL = {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appendingPathComponent("Paintings", isDirectory: true)
    }()

    enum Failure: Error, Equatable {
        case badStatus(Int)
        case checksumMismatch
        case notAPicture
    }

    let directory: URL
    private let wifiSession: URLSession
    private let anySession: URLSession
    private let wanted: @Sendable () -> [PaintingFile]
    private var run: Task<Void, Never>?
    /// Asked for while a run was under way: the documents may be newer
    private var runAgain = false

    /// The longest side a painting is kept at: the prayer's full-screen
    /// ground at three pixels a point never needs more
    nonisolated static let maxSide = 2048

    init(
        directory: URL = PaintingAssetStore.defaultDirectory,
        sessions: (wifi: URLSession, any: URLSession)? = nil,
        wanted: @escaping @Sendable () -> [PaintingFile] = { PaintingLibrary.read().wanted }
    ) {
        self.directory = directory
        self.wanted = wanted
        if let sessions {
            wifiSession = sessions.wifi
            anySession = sessions.any
        } else {
            let wifi = URLSessionConfiguration.app
            wifi.allowsExpensiveNetworkAccess = false
            wifi.allowsConstrainedNetworkAccess = false
            wifi.timeoutIntervalForRequest = 30
            wifiSession = URLSession(configuration: wifi)
            let any = URLSessionConfiguration.app
            any.timeoutIntervalForRequest = 30
            anySession = URLSession(configuration: any)
        }
    }

    /// The kept files of each painting, the newest first
    nonisolated static func files(in directory: URL) -> [String: [String]] {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        let dated = urls.filter { $0.pathExtension == "jpg" }.map { url in
            (url.lastPathComponent,
             (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast)
        }
        var files: [String: [String]] = [:]
        for (file, _) in dated.sorted(by: { $0.1 > $1.1 }) {
            guard let name = PaintingFile.name(ofFile: file) else { continue }
            files[name, default: []].append(file)
        }
        return files
    }

    // MARK: Fetching

    /// On Wi-Fi, every picture the newest documents ask for that is not
    /// here; and lets go of those nothing asks for any more. A run under
    /// way is left to finish, and another begun when it has.
    func syncInBackground() {
        guard run == nil else {
            runAgain = true
            return
        }
        run = Task(priority: .utility) { [weak self] in
            guard let self else { return }
            _ = await self.sync(on: self.wifiSession)
            self.run = nil
            if self.runAgain {
                self.runAgain = false
                self.syncInBackground()
            }
        }
    }

    /// The same on any network, the reader having asked for it. Says how
    /// many could not be had.
    func fetchAll(progress: ((Int, Int) -> Void)? = nil) async -> Int {
        while let run { await run.value }
        return await sync(on: anySession, progress: progress)
    }

    private func sync(on session: URLSession, progress: ((Int, Int) -> Void)? = nil) async -> Int {
        let directory = directory
        let wanted = wanted
        let missing = await Self.missing(wanted, in: directory)
        var failed = 0
        for (index, file) in missing.enumerated() {
            progress?(index, missing.count)
            do {
                try await Self.download(file, session: session, into: directory)
            } catch {
                failed += 1
                if ChantAssetStore.stopsTheRun(error) {
                    failed += missing.count - index - 1
                    break
                }
            }
        }
        return failed
    }

    @concurrent
    private nonisolated static func missing(
        _ wanted: @Sendable () -> [PaintingFile], in directory: URL
    ) async -> [PaintingFile] {
        let wanted = wanted()
        prune(keeping: wanted, in: directory)
        return wanted.filter {
            !FileManager.default.fileExists(atPath: directory.appendingPathComponent($0.localName).path)
        }
    }

    /// Lets go of every file no document asks for. An older picture stays
    /// until the newer is here, and whatever this launch is showing stays
    /// until the next.
    nonisolated static func prune(
        keeping wanted: [PaintingFile], in directory: URL, showing: PaintingLibrary = .current
    ) {
        let byName = Dictionary(wanted.map { ($0.name, $0.localName) }, uniquingKeysWith: { first, _ in first })
        for (name, files) in files(in: directory) {
            let shown = showing.file(for: name)?.lastPathComponent
            for file in files where file != byName[name] && file != shown {
                if let newest = byName[name], !files.contains(newest), file == files.first { continue }
                try? FileManager.default.removeItem(at: directory.appendingPathComponent(file))
            }
        }
    }

    @concurrent
    nonisolated static func download(_ file: PaintingFile, session: URLSession, into directory: URL) async throws {
        let (data, response) = try await session.data(from: file.url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw Failure.badStatus(http.statusCode)
        }
        try keep(data, as: file, in: directory)
    }

    /// Keeps the picture if it is the one its address names and can be
    /// drawn, no larger than the app ever draws it
    nonisolated static func keep(_ data: Data, as file: PaintingFile, in directory: URL) throws {
        let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard hash.hasPrefix(file.digest) else { throw Failure.checksumMismatch }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int, width > 0, height > 0
        else { throw Failure.notAPicture }
        var kept = data
        if max(width, height) > maxSide {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxSide,
            ]
            guard let small = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
                let jpeg = UIImage(cgImage: small).jpegData(compressionQuality: 0.85)
            else { throw Failure.notAPicture }
            kept = jpeg
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        LibraryContent.excludeFromBackup(directory)
        try kept.write(to: directory.appendingPathComponent(file.localName), options: .atomic)
    }
}
