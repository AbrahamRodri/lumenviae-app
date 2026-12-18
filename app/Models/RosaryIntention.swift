//
//  RosaryIntention.swift
//  Lumen Viae
//
//  Whom or what a Rosary is prayed for, in the reader's own words: one
//  line, optional, never asked for. It is written on the Rosary's own
//  page, goes with that Rosary to its last Amen and is kept with it in
//  the Prayer Record. It stays on the phone: it is in no report
//  (`PrayerReport`), no request and no log. The one way it leaves is an
//  invitation the reader sends with the intention switched on
//  (`RosaryInvitation`).
//

import Foundation

nonisolated enum RosaryIntention {

    /// The longest intention, in Unicode scalars: the count the website's
    /// page makes too (`Array.from(text).length`), so a link one of them
    /// accepts the other does
    static let limit = 200

    /// What the reader wrote, as it is kept: one line, cut to the limit,
    /// or nil when there is nothing in it
    static func kept(_ text: String?) -> String? {
        guard let line = text.map(oneLine), !line.isEmpty else { return nil }
        return cut(line)
    }

    /// What a link carried: the same, but nothing at all when it is longer
    /// than the app would ever have written
    static func received(_ text: String?) -> String? {
        guard let line = text.map(oneLine), !line.isEmpty, line.unicodeScalars.count <= limit else { return nil }
        return line
    }

    /// The text with no more than `limit` scalars, never cut inside a
    /// letter
    static func cut(_ text: String) -> String {
        guard text.unicodeScalars.count > limit else { return text }
        var count = 0
        let kept = text.prefix { letter in
            count += letter.unicodeScalars.count
            return count <= limit
        }
        return kept.trimmingCharacters(in: .whitespaces)
    }

    /// Breaks and runs of space become one space; control characters and
    /// unseen marks go, those that turn a line's direction among them. The
    /// joiners stay, which some scripts and emoji are written with.
    private static func oneLine(_ text: String) -> String {
        var scalars = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            if scalar.properties.isWhitespace {
                scalars.append(" ")
            } else if !isUnseen(scalar) {
                scalars.append(scalar)
            }
        }
        return String(scalars).split(separator: " ").joined(separator: " ")
    }

    private static func isUnseen(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .control: true
        case .format: scalar.value != 0x200C && scalar.value != 0x200D
        default: false
        }
    }
}

// MARK: - RecentIntentions

/// The intentions last prayed for, newest first, to be chosen again. In
/// this phone's UserDefaults alone.
@Observable
final class RecentIntentions {

    static let shared = RecentIntentions()

    /// As many as the sheet shows without a scroll of its own
    static let count = 5

    private static let storageKey = "rosary.recentIntentions"

    private let defaults: UserDefaults
    private(set) var list: [String]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        list = defaults.stringArray(forKey: Self.storageKey) ?? []
    }

    /// Put at the head as a Rosary for it begins; one already there moves
    func note(_ intention: String?) {
        guard let intention = RosaryIntention.kept(intention) else { return }
        keep([intention] + list.filter { !Self.isSame($0, intention) })
    }

    func remove(_ intention: String) {
        keep(list.filter { $0 != intention })
    }

    private func keep(_ intentions: [String]) {
        list = Array(intentions.prefix(Self.count))
        defaults.set(list, forKey: Self.storageKey)
    }

    private static func isSame(_ one: String, _ other: String) -> Bool {
        one.compare(other, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }
}
