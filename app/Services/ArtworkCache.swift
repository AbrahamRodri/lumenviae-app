//
//  ArtworkCache.swift
//  Lumen Viae
//
//  Set paintings from the API, decoded once and kept for the session.
//
//  The URLs are unsigned, carry a hash of the file, and come back with
//  `Cache-Control: public, max-age=31536000, immutable` — a painting is the
//  same bytes forever and a replaced one has a different URL. So the fetch
//  goes through a session with a roomy disk URLCache, which makes a
//  painting one download per install, and "is my copy stale" is never a
//  question the app has to ask the network. A copy saved by
//  OfflineContentService is read before anything else: it is the same
//  file, already on disk, and it is what makes the page work on a plane.
//

import SwiftUI
import UIKit

final class ArtworkCache {

    static let shared = ArtworkCache()

    // MARK: - State

    /// Decoded paintings by URL. Read synchronously from view bodies so a
    /// revisited page shows its plate on the first frame rather than
    /// after a task. Held to about 120 MB decoded, the least used let go
    /// first and all of it under memory pressure: a painting is up to
    /// 2400 px, some 23 MB, and kept without a limit every set opened in
    /// a session stayed in memory. One let go is read again from the
    /// disk cache or the offline copy.
    private let images: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 120 * 1024 * 1024
        return cache
    }()

    /// When a URL last could not be had. A plate drawn again within
    /// `failureMemory` of it starts on the category's painting rather
    /// than passing through the empty card on its way back there
    /// (offline, a shelf scrolled back and forth). It is never a reason
    /// not to ask again.
    private var failedAt: [String: Date] = [:]
    private static let failureMemory: TimeInterval = 30

    /// The one load in flight per URL, shared by every view asking for it
    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    /// Fetches through a cache that honours the server's year-long
    /// immutable answer. Separate from the API session: its timeouts are
    /// for a JSON round trip, not for a few hundred KB of artwork.
    private let session: URLSession = {
        let config = URLSessionConfiguration.app
        config.urlCache = URLCache(
            memoryCapacity: 16 * 1024 * 1024,
            diskCapacity: 128 * 1024 * 1024,
            diskPath: "artwork"
        )
        config.requestCachePolicy = .returnCacheDataElseLoad
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 90
        return URLSession(configuration: config)
    }()

    // MARK: - Reads

    /// Whether a load of this URL failed a moment ago
    func failedRecently(_ url: String) -> Bool {
        guard let when = failedAt[url] else { return false }
        return Date().timeIntervalSince(when) < Self.failureMemory
    }

    /// The painting if it is already decoded this session
    func cached(_ url: String) -> UIImage? {
        images.object(forKey: url as NSString)
    }

    /// The painting, from memory, the offline copy, or the network — nil
    /// only when none of those can produce it. Decoding happens off the
    /// main actor; the result is memoized under the URL. Failures are not
    /// memoized: the next page to ask tries again, which is how a set
    /// opened offline gets its plate once the connection is back.
    ///
    /// `url` is the copy wanted (`SetArtwork.url(forPixelWidth:)`): a
    /// smaller one where the API lists it. A set saved for offline keeps
    /// the original on disk, and that is read first whatever is wanted,
    /// since it costs no download. It is then kept under the wanted URL,
    /// which is harmless: every URL in `SetArtwork.urls` draws the same
    /// painting.
    func image(for artwork: SetArtwork, setId: Int, url: String? = nil) async -> UIImage? {
        let url = url ?? artwork.url
        if let hit = cached(url) { return hit }

        if let running = inFlight[url] {
            return await running.value
        }

        let local = OfflineContentService.shared.localArtworkURL(setId: setId, remote: artwork.url)
        let session = session

        let task = Task<UIImage?, Never> {
            await Self.load(remote: url, local: local, session: session)
        }
        inFlight[url] = task
        defer { inFlight[url] = nil }

        let image = await task.value
        if let image {
            images.setObject(image, forKey: url as NSString, cost: Self.decodedBytes(of: image))
            failedAt[url] = nil
        } else {
            failedAt[url] = Date()
        }
        return image
    }

    /// What a decoded painting holds in memory: four bytes a pixel
    private static func decodedBytes(of image: UIImage) -> Int {
        Int(image.size.width * image.scale * image.size.height * image.scale) * 4
    }

    // MARK: - Off-Main Loading

    /// Reads and decodes the bytes on the cooperative pool — `@concurrent`
    /// because a plain `nonisolated async` function would inherit the
    /// main-actor caller's isolation and decode a 2400px JPEG on the UI
    /// thread.
    @concurrent
    private nonisolated static func load(remote: String, local: URL?, session: URLSession) async -> UIImage? {
        if let local, let data = try? Data(contentsOf: local), let image = decode(data) {
            return image
        }

        guard let url = URL(string: remote) else { return nil }
        guard let (data, response) = try? await session.data(from: url) else { return nil }
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            return nil
        }
        return decode(data)
    }

    /// Decodes and force-decompresses, so the first draw on the main
    /// thread is a blit rather than a JPEG decode.
    private nonisolated static func decode(_ data: Data) -> UIImage? {
        guard let image = UIImage(data: data) else { return nil }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { _ in image.draw(at: .zero) }
    }
}
