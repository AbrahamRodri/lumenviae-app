//
//  SearchRecents.swift
//  Lumen Viae
//
//  The words the reader searched lately, so the search opens on them
//  rather than on an empty page. Kept when a search led somewhere (a
//  result opened, or the keyboard's Search pressed), newest first, at
//  most `limit`, a search typed again moving to the top rather than
//  standing twice. On the device only, like everything else the reader
//  does here.
//

import Foundation

nonisolated enum SearchRecents {

    static let limit = 6

    static let storageKey = "search.recents"

    /// `words` put first in `recents`: trimmed, a repeat (folded) taken
    /// out, the oldest dropped past the limit. Empty words change nothing.
    static func adding(_ words: String, to recents: [String]) -> [String] {
        let trimmed = words.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return recents }
        let folded = SearchText.fold(trimmed)
        let rest = recents.filter { SearchText.fold($0) != folded }
        return Array(([trimmed] + rest).prefix(limit))
    }

    static func load(from defaults: UserDefaults = .standard) -> [String] {
        defaults.stringArray(forKey: storageKey) ?? []
    }

    static func save(_ recents: [String], to defaults: UserDefaults = .standard) {
        defaults.set(recents, forKey: storageKey)
    }
}
