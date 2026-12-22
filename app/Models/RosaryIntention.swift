//
//  RosaryIntention.swift
//  Lumen Viae
//
//  Whom or what a Rosary is prayed for, in the reader's own words: a
//  line, or a line for each, optional, never asked for. It is chosen from
//  My Intentions (`IntentionStore`) on the Rosary's own page, goes with that Rosary to its last Amen and is kept with it in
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

    // MARK: Several together

    /// A Rosary prayed for more than one thing carries them a line each,
    /// each as the list keeps it: a novena begun before the list was may
    /// hold them as they were typed
    static func lines(_ intention: String) -> [String] {
        intention.split(whereSeparator: \.isNewline).compactMap { kept(String($0)) }
    }

    static func joined(_ intentions: [String]) -> String? {
        intentions.isEmpty ? nil : intentions.joined(separator: "\n")
    }

    /// The lines with one corrected, never the same words twice; nil when
    /// it is not among them
    static func reworded(_ intention: String?, _ old: String, to new: String) -> String? {
        var words = intention.map(lines) ?? []
        guard let place = words.firstIndex(of: old) else { return nil }
        words[place] = new
        var seen: Set<String> = []
        return joined(words.filter { seen.insert($0).inserted })
    }

    /// The same on one line, for a row, a reminder or a link
    static func onOneLine(_ intention: String) -> String {
        lines(intention).joined(separator: ", ")
    }

    /// What a link carries: as many of them, whole, as its limit holds
    static func forLink(_ intention: String?) -> String? {
        guard let intention else { return nil }
        var words = lines(intention)
        while words.count > 1, words.joined(separator: ", ").unicodeScalars.count > limit { words.removeLast() }
        return kept(words.joined(separator: ", "))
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
